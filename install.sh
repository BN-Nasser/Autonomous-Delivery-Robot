#!/usr/bin/env bash
# One-command installer for the Autonomous Delivery Robot.
# Safe to re-run: finished steps are skipped. YOU choose first:
#   Docker: simulation or real robot, on any system (including Ubuntu 22.04).
#     Conda is NOT downloaded and Humble is NOT installed on your system; the
#     published Docker images are pulled instead.
#   Conda (native): only then is your Ubuntu version checked. Ubuntu 22.04 (the
#     Humble release) gets the native install - ROS 2 Humble if missing,
#     Miniconda if conda is missing, the delivery-bot conda environment, all
#     libraries, models and the colcon build. Any other version is directed
#     to Docker instead, without downloading Conda.
#
#   ./install.sh                 ask: Docker or Conda? (non-interactive/CI:
#                                native on Ubuntu 22.04, Docker simulation elsewhere)
#   ./install.sh --docker-sim    Docker simulation (Gazebo Fortress + RViz with --gui / a screen)
#   ./install.sh --docker-real   Docker real-robot stack (RViz with --gui / a screen)
#   ./install.sh --native        force the native path (Ubuntu 22.04; see --force-os)
#   ./install.sh --no-build      deps + models only
#   ./install.sh --skip-models   do not download the chatbot models now
#   ./install.sh --with-xtts     also install the optional Coqui XTTS voice
#                                (its own pinned conda env, delivery-bot-xtts:
#                                TTS needs older numpy/pandas than the main stack)
#   ./install.sh --check         only verify an existing install (installs nothing)
#   ./install.sh --build-only    only run colcon build (needs a finished install)
#   ./install.sh --no-bashrc     do not touch ~/.bashrc
#   ./install.sh --remove-bashrc remove the block this script added to ~/.bashrc
#   ./install.sh --force-os      skip the Ubuntu 22.04 check (unsupported)
#
# GPU: with an NVIDIA GPU the chatbot is built with CUDA (the CUDA Toolkit is
# installed if missing). Without one it is built for CPU. Override with
# DELIVERYBOT_CUDA=ON or DELIVERYBOT_CUDA=OFF ./install.sh
#
# Python packages go into a private conda environment named "delivery-bot"
# (Python 3.10, the same minor version as ROS Humble). Miniconda is installed if
# conda is missing. Nothing is installed into the system or user site-packages.
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"
STAMP_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/delivery-bot"
mkdir -p "$STAMP_DIR"

DO_BUILD=1 DO_MODELS=1 WITH_XTTS=0 CHECK_ONLY=0 BUILD_ONLY=0 DO_BASHRC=1 REMOVE_BASHRC=0 FORCE_OS=0 MODE=auto
for arg in "$@"; do
  case "$arg" in
    --no-build) DO_BUILD=0 ;;
    --skip-models) DO_MODELS=0 ;;
    --with-xtts) WITH_XTTS=1 ;;
    --check) CHECK_ONLY=1 ;;
    --build-only) BUILD_ONLY=1 ;;
    --no-bashrc) DO_BASHRC=0 ;;
    --remove-bashrc) REMOVE_BASHRC=1 ;;
    --force-os) FORCE_OS=1; MODE=native ;;
    --docker-sim) MODE=docker-sim ;;
    --docker-real) MODE=docker-real ;;
    --native) MODE=native ;;
    -h|--help) sed -n '2,31p' "$0"; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

say()  { printf '\n==> %s\n' "$*"; }
ok()   { printf '  [ok] %s\n' "$*"; }
warn() { printf '  [warn] %s\n' "$*" >&2; }
die()  { printf '  [error] %s\n' "$*" >&2; exit 1; }
trap 'die "failed at line $LINENO (see the output above)"' ERR

if [ "$(id -u)" -eq 0 ]; then SUDO=""; else SUDO="sudo"; fi

# Ask once before the first sudo step on an interactive terminal, so sudo is
# never a surprise. Non-interactive runs (CI, Docker builds) are not prompted;
# set DELIVERYBOT_YES=1 to skip the question on a terminal too.
SUDO_CONFIRMED=0
confirm_sudo() {
  [ -n "$SUDO" ] || return 0
  [ "$SUDO_CONFIRMED" -eq 1 ] && return 0
  SUDO_CONFIRMED=1
  if [ -t 0 ] && [ "${DELIVERYBOT_YES:-0}" != "1" ]; then
    printf '  This step uses sudo to install system packages. Continue? [y/N] '
    local answer; read -r answer
    case "$answer" in y|Y|yes|YES) ;; *) die "stopped before sudo. Nothing was installed by this step." ;; esac
  fi
}

os_is_ubuntu_2204() {
  [ "$(uname -s)" = "Linux" ] || return 1
  [ -r /etc/os-release ] || return 1
  # shellcheck disable=SC1091
  ( . /etc/os-release; [ "${ID:-}" = "ubuntu" ] && [ "${VERSION_ID:-}" = "22.04" ] )
}
os_pretty() {
  if [ -r /etc/os-release ]; then ( . /etc/os-release; printf '%s' "${PRETTY_NAME:-unknown Linux}" );
  else printf '%s' "$(uname -s)"; fi
}

# Docker path: chosen by the user, or used when the Conda/native choice
# lands on a system that is not Ubuntu 22.04. Conda is never downloaded here
# and nothing is installed into the system Python. If Docker itself (or the
# Compose plugin, or a reachable daemon) is missing, scripts/compose-mode.sh
# installs/starts it first - official Docker apt repository on
# Ubuntu/Debian, asks before sudo - then pulls the published images
# (bnnasser/delivery-bot) and starts the stack in the same run.
docker_path() {
  local mode="$1" action=up
  say "Docker path ($mode)"
  ok "system: $(os_pretty)"
  ok "Conda will not be downloaded and ROS 2 Humble will not be installed on this system."
  ok "Docker is installed for you if it is missing, then the published images are pulled from Docker Hub (bnnasser/delivery-bot)."
  if [ -n "${DISPLAY:-}" ]; then action=--gui; ok "a screen was detected (DISPLAY=$DISPLAY): Gazebo/RViz windows will open"; fi
  "$ROOT/scripts/compose-mode.sh" "$mode" "$action"
  if [ -n "${DRY_RUN:-}" ]; then
    say "Dry run only: nothing was installed, downloaded or started."
    return 0
  fi
  say "Done. Dashboard: http://localhost:8502  Phone bridge: ws://<this-machine-ip>:9090"
  if [ "$mode" = sim ]; then
    say "Stop it with: ./docker-sim down   (start again any time with: ./docker-sim --gui)"
  else
    say "Stop it with: ./docker-real down   (on the Raspberry Pi: ./docker-real --pi)"
  fi
}

ENV_NAME="${DELIVERYBOT_ENV:-delivery-bot}"
ENV_FILE="$ROOT/.conda-env"   # remembers where conda and the env live (read by scripts/env.sh)
CONDA_BASE="" ENV_DIR="" VPY=""

find_conda() {
  local d
  CONDA_BASE=""
  if command -v conda >/dev/null 2>&1; then
    CONDA_BASE="$(conda info --base 2>/dev/null || true)"
  fi
  if [ -z "$CONDA_BASE" ]; then
    for d in "$HOME/miniconda3" "$HOME/anaconda3" "$HOME/miniforge3" /opt/conda /opt/miniconda3; do
      if [ -x "$d/bin/conda" ]; then CONDA_BASE="$d"; break; fi
    done
  fi
  [ -n "$CONDA_BASE" ]
}
use_env_dir() {
  ENV_DIR="$CONDA_BASE/envs/$ENV_NAME"
  VPY="$ENV_DIR/bin/python"
}
load_env_file() {
  # shellcheck disable=SC1090
  [ -f "$ENV_FILE" ] && . "$ENV_FILE"
  [ -n "${DB_ENV_DIR:-}" ] || return 1
  ENV_DIR="$DB_ENV_DIR"; VPY="$ENV_DIR/bin/python"
}
install_miniconda() {
  say "Installing Miniconda (conda was not found)"
  local arch tmp sha
  # Pinned installer with its published SHA-256 (repo.anaconda.com/miniconda),
  # verified before anything is executed.
  case "$(uname -m)" in
    x86_64)  arch=x86_64;  sha=364869f004c6259268b09a667ed476080bf4f44e9c4ab06a293146df8990d43f ;;
    aarch64) arch=aarch64; sha=5d022f16ecb01d33ac8c85a87a0a8dccfb025dc90b20dbd56c4b9ae8f9727578 ;;
    *) die "unsupported architecture $(uname -m) for Miniconda" ;;
  esac
  tmp="$(mktemp -d)"
  curl -fsSL --retry 5 --retry-all-errors --retry-delay 5 "https://repo.anaconda.com/miniconda/Miniconda3-py310_24.9.2-0-Linux-$arch.sh" -o "$tmp/miniconda.sh" \
    || die "could not download Miniconda. Install conda yourself (https://docs.conda.io/en/latest/miniconda.html) and run ./install.sh again."
  printf '%s  %s\n' "$sha" "$tmp/miniconda.sh" | sha256sum -c - >/dev/null \
    || die "Miniconda download failed its SHA-256 check; refusing to run it. Run ./install.sh again."
  ok "Miniconda installer SHA-256 verified"
  bash "$tmp/miniconda.sh" -b -p "$HOME/miniconda3"
  rm -rf "$tmp"
  CONDA_BASE="$HOME/miniconda3"
}
# Never read packages from ~/.local: that is where old, conflicting installs hide.
export PYTHONNOUSERSITE=1

BLOCK_BEGIN="# >>> delivery-bot >>>"
BLOCK_END="# <<< delivery-bot <<<"
remove_bashrc_block() {
  local f="$HOME/.bashrc"
  [ -f "$f" ] || return 0
  sed -i "/^$BLOCK_BEGIN\$/,/^$BLOCK_END\$/d" "$f"
}
add_bashrc_block() {
  local f="$HOME/.bashrc"
  touch "$f"
  remove_bashrc_block
  {
    printf '\n%s\n' "$BLOCK_BEGIN"
    cat <<BLOCK
# Added by install.sh from $ROOT. Remove it with: ./install.sh --remove-bashrc
[ -f /opt/ros/humble/setup.bash ] && . /opt/ros/humble/setup.bash
export PYTHONNOUSERSITE=1
[ -f "$ROOT/scripts/env.sh" ] && . "$ROOT/scripts/env.sh"
[ -f "$ROOT/install/setup.bash" ] && . "$ROOT/install/setup.bash"
BLOCK
    printf '%s\n' "$BLOCK_END"
  } >> "$f"
}

if [ "$REMOVE_BASHRC" -eq 1 ]; then
  remove_bashrc_block
  say "Removed the delivery-bot block from ~/.bashrc"
  exit 0
fi

stamp_ok()  { [ -f "$STAMP_DIR/$1" ] && [ "$(cat "$STAMP_DIR/$1")" = "$2" ]; }
stamp_set() { printf '%s' "$2" > "$STAMP_DIR/$1"; }
hash_of()   { cat "$@" | sha256sum | cut -d' ' -f1; }

# ---------------------------------------------------------------- GPU / CUDA
has_nvidia_gpu() {
  if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi -L 2>/dev/null | grep -q '^GPU'; then return 0; fi
  if command -v lspci >/dev/null 2>&1 && lspci 2>/dev/null | grep -qi 'nvidia'; then return 0; fi
  return 1
}
have_nvcc() { command -v nvcc >/dev/null 2>&1 || [ -x /usr/local/cuda/bin/nvcc ]; }

install_cuda_toolkit() {
  confirm_sudo
  say "Installing the CUDA Toolkit (NVIDIA GPU found, nvcc missing)"
  local arch rel ver pkg tmp
  case "$(uname -m)" in x86_64) arch=x86_64 ;; aarch64) arch=sbsa ;; *) die "unsupported architecture for the CUDA Toolkit" ;; esac
  tmp="$(mktemp -d)"
  curl -fsSL "https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/$arch/cuda-keyring_1.1-1_all.deb" -o "$tmp/keyring.deb" \
    || die "could not download the NVIDIA apt keyring. Install the CUDA Toolkit yourself, or run with DELIVERYBOT_CUDA=OFF."
  $SUDO dpkg -i "$tmp/keyring.deb"
  rm -rf "$tmp"
  $SUDO apt-get update
  # Prefer the toolkit that matches the driver's CUDA version, else a known recent 12.x.
  ver=""
  if command -v nvidia-smi >/dev/null 2>&1; then
    ver="$(nvidia-smi 2>/dev/null | sed -n 's/.*CUDA Version: \([0-9]*\)\.\([0-9]*\).*/\1-\2/p' | head -n1)"
  fi
  for rel in $ver 12-6 12-4; do
    pkg="cuda-toolkit-$rel"
    if apt-cache show "$pkg" >/dev/null 2>&1; then
      ok "installing $pkg (the toolkit only, your driver is not touched)"
      $SUDO apt-get install -y --no-install-recommends "$pkg"
      return 0
    fi
  done
  die "no suitable cuda-toolkit package found. Install it yourself, or run with DELIVERYBOT_CUDA=OFF."
}

setup_cuda() {
  say "GPU support"
  case "${DELIVERYBOT_CUDA:-auto}" in
    ON|on|1)  CUDA_MODE=ON;  ok "CUDA build forced on (DELIVERYBOT_CUDA=ON)" ;;
    OFF|off|0) CUDA_MODE=OFF; ok "CPU build forced (DELIVERYBOT_CUDA=OFF)" ;;
    *)
      if has_nvidia_gpu; then CUDA_MODE=ON; ok "NVIDIA GPU found: building the chatbot with CUDA"
      else CUDA_MODE=OFF; ok "no NVIDIA GPU found: building the chatbot for CPU"; fi ;;
  esac
  if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi -L >/dev/null 2>&1; then
    ok "NVIDIA driver already installed ($(nvidia-smi --query-gpu=driver_version --format=csv,noheader | head -n1)), not touching it"
  fi
  if [ "$CUDA_MODE" = ON ]; then
    if have_nvcc; then
      NVCC="$(command -v nvcc || echo /usr/local/cuda/bin/nvcc)"
      ok "CUDA Toolkit already installed ($("$NVCC" --version | sed -n 's/.*release \([0-9.]*\).*/\1/p')), skipping the toolkit install"
    else
      install_cuda_toolkit
    fi
  fi
  if [ "$CUDA_MODE" = ON ] && ! have_nvcc; then die "CUDA was requested but nvcc is still missing"; fi
  grep -v '^DB_CUDA=' "$ENV_FILE" > "$ENV_FILE.tmp" || true
  printf 'DB_CUDA=%s\n' "$CUDA_MODE" >> "$ENV_FILE.tmp"
  mv "$ENV_FILE.tmp" "$ENV_FILE"
}

# ---------------------------------------------------------------- checks
check_system() {
  say "Checking the system"
  [ "$(uname -s)" = "Linux" ] || die "Linux is required"
  if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    if [ "${ID:-}" != "ubuntu" ] || [ "${VERSION_ID:-}" != "22.04" ]; then
      if [ "$FORCE_OS" -eq 1 ]; then
        warn "unsupported system (${PRETTY_NAME:-unknown}), continuing because of --force-os"
      else
        die "this needs Ubuntu 22.04 with ROS 2 Humble (found ${PRETTY_NAME:-unknown}). On any other system use Docker, see the README."
      fi
    else
      ok "Ubuntu 22.04"
    fi
  fi
  if [ -f /opt/ros/humble/setup.bash ]; then
    ok "ROS 2 Humble already installed"
  else
    install_ros
    [ -f /opt/ros/humble/setup.bash ] || die "ROS 2 Humble install did not produce /opt/ros/humble/setup.bash"
    ok "ROS 2 Humble installed"
  fi
}

# ROS 2 Humble from the official apt repository (same steps as docs.ros.org).
install_ros() {
  confirm_sudo
  say "Installing ROS 2 Humble (not found at /opt/ros/humble)"
  export DEBIAN_FRONTEND=noninteractive
  $SUDO apt-get update
  $SUDO apt-get install -y --no-install-recommends ca-certificates curl gnupg lsb-release software-properties-common
  $SUDO add-apt-repository -y universe
  $SUDO curl -fsSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key -o /usr/share/keyrings/ros-archive-keyring.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu $(. /etc/os-release && echo "$UBUNTU_CODENAME") main" \
    | $SUDO tee /etc/apt/sources.list.d/ros2.list >/dev/null
  $SUDO apt-get update
  $SUDO apt-get install -y ros-humble-desktop ros-dev-tools
}

self_check() {
  say "Self-check"
  if ! load_env_file || [ ! -x "$VPY" ]; then die "no conda environment found. Run ./install.sh first."; fi
  set +u
  # shellcheck disable=SC1091
  source /opt/ros/humble/setup.bash
  set -u
  export PATH="$ENV_DIR/bin:$PATH"
  VENV_DIR="$ENV_DIR" "$VPY" - <<'PY' || die "self-check failed"
import importlib, os, sys
venv = os.environ["VENV_DIR"]
mods = ["cv2", "pygame", "pyzbar", "qrcode", "onnxruntime", "websockets", "PIL",
        "fpdf", "plotly", "streamlit", "pandas", "matplotlib", "langchain",
        "langgraph", "edge_tts", "yaml", "flask_socketio", "waitress", "numpy", "pydantic"]
bad = []
for m in mods:
    try:
        mod = importlib.import_module(m)
    except Exception as e:
        bad.append(f"{m}: import failed ({type(e).__name__}: {e})")
        continue
    path = getattr(mod, "__file__", "") or ""
    if m in ("numpy", "pydantic", "cv2", "PIL", "langchain", "pandas") and not path.startswith(venv):
        bad.append(f"{m}: loaded from {path}, not from the private environment")
try:
    import rclpy
    rclpy.init()
    rclpy.shutdown()
except Exception as e:
    bad.append(f"rclpy: {type(e).__name__}: {e}")
if bad:
    print("  [error] problems found:")
    for line in bad:
        print("   -", line)
    sys.exit(1)
print("  [ok] Python modules import from the conda environment, rclpy works with it")
PY
  if [ -f install/setup.bash ]; then ok "workspace built (install/setup.bash)"; else warn "workspace not built yet"; fi
  cuda_report
}

# Says whether the chatbot libraries were built with CUDA and could see a GPU.
cuda_report() {
  local mode="OFF" libs missing=0 f
  # shellcheck disable=SC1090
  [ -f "$ENV_FILE" ] && . "$ENV_FILE"
  mode="${DB_CUDA:-OFF}"
  if [ "$mode" != ON ]; then ok "chatbot mode: CPU (no CUDA build)"; return 0; fi
  # --no-build (and the first stage of the Docker build) has no install/ yet:
  # that is expected, not a failure. The CUDA libraries are checked once the
  # workspace has actually been built.
  if [ ! -d install ]; then
    warn "CUDA mode is on but the workspace is not built yet, so the CUDA libraries cannot be checked yet"
    return 0
  fi
  libs="$(find install -name 'libllama_ggml_cuda*' -o -name 'libwhisper_ggml_cuda*' -o -name 'libggml-cuda*' 2>/dev/null || true)"
  if [ -z "$libs" ]; then
    warn "CUDA mode is on but no CUDA libraries were built into install/"
    return 0
  fi
  for f in $libs; do
    # libcuda.so.1 / libnvidia-* belong to the NVIDIA driver, which this script never installs.
    # The other libraries sit next to this one or in the CUDA folder, so look there too.
    unresolved="$(LD_LIBRARY_PATH="$(dirname "$f"):$(dirname "$f")/..:/usr/local/cuda/lib64:${LD_LIBRARY_PATH:-}" ldd "$f" 2>/dev/null | grep 'not found' | grep -vE 'libcuda\.so|libnvidia' | awk '{print $1}' | tr '\n' ' ' || true)"
    if [ -n "$unresolved" ]; then warn "$f cannot find: $unresolved"; missing=1; fi
  done
  ldconfig -p 2>/dev/null | grep -q 'libcuda\.so\.1' || warn "the NVIDIA driver library (libcuda.so.1) is not on this machine; the CUDA libraries will find it once a driver is installed"
  [ "$missing" -eq 0 ] && ok "chatbot mode: GPU. CUDA libraries built: $(printf '%s\n' "$libs" | xargs -n1 basename | sort -u | tr '\n' ' ')"
  if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi -L >/dev/null 2>&1; then
    ok "device the chatbot will use: $(nvidia-smi -L | head -n1)"
  else
    warn "no NVIDIA device visible right now, so GPU use at runtime is not verified"
  fi
}

build_workspace() {
  say "Building the ROS workspace (colcon, inside the private environment)"
  load_env_file || die "no conda environment found. Run ./install.sh first."
  set +u
  # shellcheck disable=SC1091
  source /opt/ros/humble/setup.bash
  set -u
  # Python from the conda env comes first, so nodes get its interpreter and packages.
  export PATH="$ENV_DIR/bin:$PATH" CONDA_PREFIX="$ENV_DIR"
  # shellcheck disable=SC1090
  . "$ENV_FILE"
  cuda_args=(-DDELIVERYBOT_CUDA="${DB_CUDA:-OFF}")
  [ -n "${DELIVERYBOT_CUDA_ARCHS:-}" ] && cuda_args+=(-DCMAKE_CUDA_ARCHITECTURES="$DELIVERYBOT_CUDA_ARCHS")
  [ -d /usr/local/cuda/bin ] && export PATH="/usr/local/cuda/bin:$PATH"
  if [ "${DB_CUDA:-OFF}" = "ON" ] && ! ldconfig -p 2>/dev/null | grep -q 'libcuda\.so\.1'; then
    # The CUDA libraries are built, but this machine has no NVIDIA driver library to link
    # against (for example a build server). Link anyway; the driver supplies it at run time.
    warn "libcuda.so.1 (NVIDIA driver) not found on this machine: linking without it"
    cuda_args+=("-DCMAKE_EXE_LINKER_FLAGS=-Wl,--allow-shlib-undefined")
  fi
  say "chatbot build mode: CUDA=${DB_CUDA:-OFF}"
  colcon build --symlink-install --cmake-args "${cuda_args[@]}"
  ok "built"
}

# --check verifies only: it installs nothing, downloads nothing, uses no sudo.
# It also reports whether Docker is ready, without installing it.
docker_status() {
  if ! command -v docker >/dev/null 2>&1; then
    warn "Docker is not installed (the Docker path would install it for you)"
    return 1
  fi
  ok "Docker found: $(docker --version)"
  if docker compose version >/dev/null 2>&1; then ok "Compose plugin: $(docker compose version)"
  else warn "Compose plugin is missing (the Docker path would install it)"; return 1; fi
  if docker info >/dev/null 2>&1; then ok "Docker daemon reachable"
  else warn "Docker daemon is not reachable (stopped, or no permission yet; the Docker path would start/fix it)"; return 1; fi
}
check_readonly() {
  say "Checking the system (read-only, nothing will be installed)"
  [ "$(uname -s)" = "Linux" ] || die "Linux is required"
  case "$MODE" in
    docker-sim|docker-real)
      docker_status || die "Docker is not ready yet. Run ./install.sh --$MODE to install/start Docker and the stack."
      ok "Docker path is ready"
      return 0 ;;
  esac
  docker_status || true
  if os_is_ubuntu_2204; then ok "Ubuntu 22.04"
  elif [ "$FORCE_OS" -eq 1 ]; then warn "unsupported system ($(os_pretty)), continuing because of --force-os"
  else die "native install needs Ubuntu 22.04 with ROS 2 Humble (found $(os_pretty)). On this system use Docker: ./install.sh --docker-sim"; fi
  [ -f /opt/ros/humble/setup.bash ] || die "ROS 2 Humble is not installed (/opt/ros/humble missing). Run ./install.sh to install it."
  ok "ROS 2 Humble already installed"
}
if [ "$CHECK_ONLY" -eq 1 ]; then
  check_readonly
  case "$MODE" in docker-sim|docker-real) ;; *) self_check ;; esac
  exit 0
fi
if [ "$BUILD_ONLY" -eq 1 ]; then
  check_system
  build_workspace
  exit 0
fi

# Pick the path. The user chooses FIRST, before any system check: Docker or
# Conda? Docker works on every system, including Ubuntu 22.04. Only the Conda
# choice looks at the Ubuntu version: 22.04 installs natively, anything else
# is directed to Docker without downloading Conda. Flags skip the question,
# and non-interactive runs (CI, Docker builds) never wait for input: they keep
# the automatic routing (native on 22.04, Docker simulation elsewhere).
choose_docker_kind() {
  printf '  Docker for what? [1] Simulation (Gazebo Fortress + RViz)  [2] Real robot  [1]: '
  local kind; read -r kind
  case "$kind" in 2) docker_path real ;; *) docker_path sim ;; esac
}
case "$MODE" in
  docker-sim)  docker_path sim;  exit 0 ;;
  docker-real) docker_path real; exit 0 ;;
  native) ;;
  auto)
    if [ -t 0 ] && [ "$#" -eq 0 ]; then
      say "How do you want to run the Autonomous Delivery Robot?"
      printf '  [1] Docker  - nothing installed on your system, works on any Ubuntu\n'
      printf '  [2] Conda   - native install on this computer (Ubuntu 22.04 only)\n'
      printf '  Choose [1]: '
      read -r choice
      case "$choice" in
        2)
          if os_is_ubuntu_2204; then
            say "Ubuntu 22.04 detected: native install (ROS 2 Humble + Conda environment)"
          else
            say "$(os_pretty) detected: the Conda/native install needs Ubuntu 22.04, the release ROS 2 Humble is built for."
            ok "Conda will not be downloaded. Taking you to Docker instead:"
            choose_docker_kind
            exit 0
          fi
          ;;
        *)
          choose_docker_kind
          exit 0
          ;;
      esac
    elif os_is_ubuntu_2204; then
      say "Ubuntu 22.04 detected: native install (ROS 2 Humble + Conda environment)"
    else
      say "$(os_pretty) detected: this is not the Ubuntu 22.04 release ROS 2 Humble needs, so Docker it is (no Conda download)."
      docker_path sim
      exit 0
    fi
    ;;
esac

if [ -n "${DRY_RUN:-}" ]; then
  say "Dry run only: native install would now set up ROS 2 Humble + the Conda environment. Nothing was downloaded or installed."
  exit 0
fi

check_system

# ---------------------------------------------------------------- apt (once)
say "System packages (apt, one pass)"
APT_PKGS="wget curl git build-essential cmake python3-pip python3-venv python3-rosdep python3-colcon-common-extensions libcurl4-openssl-dev pciutils libzbar0 libportaudio2 portaudio19-dev libsdl2-mixer-2.0-0"
APT_HASH="$(printf '%s' "$APT_PKGS" | sha256sum | cut -d' ' -f1)"
if stamp_ok apt "$APT_HASH"; then
  ok "already installed"
else
  confirm_sudo
  $SUDO apt-get update
  # shellcheck disable=SC2086
  $SUDO apt-get install -y --no-install-recommends $APT_PKGS
  stamp_set apt "$APT_HASH"
fi

# ---------------------------------------------------------------- rosdep (once)
say "ROS dependencies (rosdep)"
set +u
# shellcheck disable=SC1091
source /opt/ros/humble/setup.bash
set -u
if [ ! -f /etc/ros/rosdep/sources.list.d/20-default.list ]; then
  confirm_sudo
  if [ -e /etc/ros/rosdep ]; then
    # rosdep init does a plain mkdir and dies if the path already exists
    # (e.g. a shared volume mounted there); write the default source instead.
    $SUDO mkdir -p /etc/ros/rosdep/sources.list.d
    echo "yaml https://raw.githubusercontent.com/ros/rosdistro/master/rosdep/osx-homebrew.yaml osx" | $SUDO tee /etc/ros/rosdep/sources.list.d/20-default.list >/dev/null
    echo "yaml https://raw.githubusercontent.com/ros/rosdistro/master/rosdep/base.yaml" | $SUDO tee -a /etc/ros/rosdep/sources.list.d/20-default.list >/dev/null
    echo "yaml https://raw.githubusercontent.com/ros/rosdistro/master/rosdep/python.yaml" | $SUDO tee -a /etc/ros/rosdep/sources.list.d/20-default.list >/dev/null
    echo "yaml https://raw.githubusercontent.com/ros/rosdistro/master/rosdep/ruby.yaml" | $SUDO tee -a /etc/ros/rosdep/sources.list.d/20-default.list >/dev/null
    echo "gbpdistro https://raw.githubusercontent.com/ros/rosdistro/master/releases/fuerte.yaml fuerte" | $SUDO tee -a /etc/ros/rosdep/sources.list.d/20-default.list >/dev/null
  else
    $SUDO rosdep init
  fi
fi
ROSDEP_HASH="$(find src -name package.xml -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -d' ' -f1)"
if stamp_ok rosdep "$ROSDEP_HASH"; then
  ok "already satisfied for the current packages"
else
  # rosdistro occasionally returns HTTP 503 (Backend.max_conn reached);
  # retry a few times instead of failing the whole install on a blip.
  for attempt in 1 2 3 4 5; do
    if rosdep update; then break; fi
    if [ "$attempt" -eq 5 ]; then echo "rosdep update failed after 5 attempts" >&2; exit 1; fi
    echo "rosdep update failed (attempt $attempt/5), retrying in 20s..."
    sleep 20
  done
  # -r: keep going past keys that only exist for optional/vendored packages
  rosdep install --from-paths src --ignore-src -r -y
  stamp_set rosdep "$ROSDEP_HASH"
fi

# ---------------------------------------------------------------- python (once, conda env)
say "Python packages (conda environment '$ENV_NAME', Python 3.10)"
if ! find_conda; then install_miniconda; else ok "conda found at $CONDA_BASE"; fi
use_env_dir
CONDA="$CONDA_BASE/bin/conda"
if [ -x "$VPY" ]; then
  ok "conda environment '$ENV_NAME' already exists, reusing it"
else
  # conda-forge only (no Anaconda terms prompt); python 3.10 matches ROS Humble.
  # environment.yml is the same definition, kept in the repo so the environment
  # can also be recreated by hand: conda env create -f environment.yml
  if [ -f "$ROOT/environment.yml" ] && [ "$ENV_NAME" = "delivery-bot" ]; then
    "$CONDA" env create -y -f "$ROOT/environment.yml"
  else
    "$CONDA" create -y -n "$ENV_NAME" --override-channels -c conda-forge python=3.10.22 pip=26.2.1
  fi
fi
printf 'DB_CONDA_BASE=%q\nDB_ENV_DIR=%q\n' "$CONDA_BASE" "$ENV_DIR" > "$ENV_FILE"
REQ_FILES=(requirements.txt)
PY_HASH="$(hash_of "${REQ_FILES[@]}")"
if stamp_ok pip "$PY_HASH" && [ -f "$ENV_DIR/.deps-ok" ]; then
  ok "already installed for the current requirements"
else
  # ROS Humble expects setuptools 58.x for ament_python packages. The ROS build
  # tools are installed here too, so colcon and the nodes use the same Python.
  # Everything is pinned in the one requirements.txt: every package of this
  # install, direct and transitive, with its exact version, including the
  # ROS build tools, so pip cannot pick a different version of anything.
  "$VPY" -m pip install --upgrade "pip==26.2.1" "setuptools==58.2.0" "wheel==0.48.0"
  "$VPY" -m pip install -r requirements.txt
  touch "$ENV_DIR/.deps-ok"
  stamp_set pip "$PY_HASH"
fi

# Optional Coqui XTTS voice: its own environment, never the main one.
# On Python 3.10, TTS==0.22.0 requires numpy==1.22.0 and pandas<2.0, while
# the main stack is pinned to numpy==1.26.4 and pandas==2.3.3, so installing
# both into one environment always conflicts. The separate delivery-bot-xtts
# environment is pinned the same way in the one requirements-xtts.txt,
# and coqui_tts_node runs xtts_service.py with it.
if [ "$WITH_XTTS" -eq 1 ]; then
  say "Optional Coqui XTTS voice (separate pinned environment 'delivery-bot-xtts')"
  XTTS_ENV_DIR="$CONDA_BASE/envs/delivery-bot-xtts"
  XTTS_PY="$XTTS_ENV_DIR/bin/python"
  XTTS_HASH="$(hash_of requirements-xtts.txt)"
  if stamp_ok xtts "$XTTS_HASH" && [ -x "$XTTS_PY" ]; then
    ok "already installed for the current requirements-xtts"
  else
    if [ ! -x "$XTTS_PY" ]; then
      "$CONDA" create -y -n delivery-bot-xtts --override-channels -c conda-forge python=3.10.22 pip=26.2.1
    fi
    "$XTTS_PY" -m pip install --upgrade "pip==26.2.1" "setuptools==69.5.1" "wheel==0.48.0"
    "$XTTS_PY" -m pip install -r requirements-xtts.txt
    stamp_set xtts "$XTTS_HASH"
  fi
  grep -v '^DB_XTTS_PYTHON=' "$ENV_FILE" > "$ENV_FILE.tmp" || true
  printf 'DB_XTTS_PYTHON=%q\n' "$XTTS_PY" >> "$ENV_FILE.tmp"
  mv "$ENV_FILE.tmp" "$ENV_FILE"
  ok "XTTS Python: $XTTS_PY"
fi

setup_cuda

# ---------------------------------------------------------------- ONNX Runtime (headers for Piper)
say "ONNX Runtime C++ headers (needed to build Piper)"
if [ -f /usr/local/include/onnxruntime_cxx_api.h ] || [ -f /usr/include/onnxruntime_cxx_api.h ]; then
  ok "already present"
else
  ONNX_VERSION="1.14.1"
  if [ -n "${ONNXRUNTIME_ROOT:-}" ]; then
    # Your own copy: a folder holding include/ and lib/.
    [ -f "$ONNXRUNTIME_ROOT/include/onnxruntime_cxx_api.h" ] || die "ONNXRUNTIME_ROOT=$ONNXRUNTIME_ROOT has no include/onnxruntime_cxx_api.h"
    ORT_INC="$ONNXRUNTIME_ROOT/include"
    ORT_LIB="$ONNXRUNTIME_ROOT/lib"
  else
    # The GitHub release tarballs are gone, so take the same version from NuGet.
    case "$(uname -m)" in
      x86_64)  ORT_RID="linux-x64" ;;
      aarch64) ORT_RID="linux-arm64" ;;
      *) die "unsupported architecture $(uname -m): install onnxruntime C++ yourself and set ONNXRUNTIME_ROOT=/path (with include/ and lib/)" ;;
    esac
    TMPD="$(mktemp -d)"
    ORT_URL="https://api.nuget.org/v3-flatcontainer/microsoft.ml.onnxruntime/${ONNX_VERSION}/microsoft.ml.onnxruntime.${ONNX_VERSION}.nupkg"
    curl -fsSL "$ORT_URL" -o "$TMPD/ort.nupkg" \
      || die "could not download $ORT_URL. Get onnxruntime ${ONNX_VERSION} yourself and re-run with ONNXRUNTIME_ROOT=/path (with include/ and lib/)"
    python3 - "$TMPD/ort.nupkg" "$TMPD/ort" "$ORT_RID" <<'PY'
import sys, zipfile
pkg, out, rid = sys.argv[1:4]
with zipfile.ZipFile(pkg) as z:
    z.extractall(out)
PY
    ORT_INC="$TMPD/ort/build/native/include"
    ORT_LIB="$TMPD/ort/runtimes/$ORT_RID/native"
    [ -f "$ORT_INC/onnxruntime_cxx_api.h" ] || die "downloaded package has no onnxruntime headers"
  fi
  confirm_sudo
  $SUDO mkdir -p /usr/local/include /usr/local/lib
  $SUDO cp -r "$ORT_INC/"* /usr/local/include/
  $SUDO cp -r "$ORT_LIB/"* /usr/local/lib/
  $SUDO ldconfig
  [ -n "${TMPD:-}" ] && rm -rf "$TMPD"
  ok "installed ONNX Runtime headers and libs"
fi

# ---------------------------------------------------------------- models (once)
if [ "$DO_MODELS" -eq 1 ]; then
  say "Chatbot models (downloaded once into the Hugging Face cache)"
  "$VPY" scripts/prefetch_models.py
else
  say "Skipping model download (first ./chat start will fetch them)"
fi

# ---------------------------------------------------------------- ~/ws link
# The project's launch files and nodes look for its files under ~/ws (for example
# ~/ws/src/App/order_logger/dashboard). A link keeps that working wherever you cloned it.
say "Workspace link (~/ws)"
if [ -e "$HOME/ws" ] || [ -L "$HOME/ws" ]; then
  if [ "$(cd "$HOME/ws" 2>/dev/null && pwd -P)" = "$ROOT" ]; then
    ok "$HOME/ws already points to $ROOT"
  else
    warn "$HOME/ws already exists and is not this folder; leaving it alone. The project reads some files from ~/ws/src/App, so either clone into ~/ws or move it away."
  fi
else
  ln -s "$ROOT" "$HOME/ws"
  ok "created the link ~/ws -> $ROOT (remove it with: rm ~/ws)"
fi

# ---------------------------------------------------------------- build
if [ "$DO_BUILD" -eq 1 ]; then
  build_workspace
fi

# ---------------------------------------------------------------- ~/.bashrc
if [ "$DO_BASHRC" -eq 1 ]; then
  say "Shell setup (~/.bashrc)"
  add_bashrc_block
  ok "added a marked block to ~/.bashrc (ROS, the private environment, this workspace). Open a new terminal to use it."
fi

self_check
say "Done. Next: ./sim (simulation: Gazebo Fortress + RViz + app + chat) or ./real (real robot)."
say "Pieces on their own: ./app (mobile bridge + dashboard) and ./chat (chatbot). See README."
