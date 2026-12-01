#!/usr/bin/env bash
# One-command installer for the Autonomous Delivery Robot.
# Ubuntu 22.04 + ROS 2 Humble. Safe to re-run: finished steps are skipped.
#
#   ./install.sh                 deps + models + colcon build
#   ./install.sh --no-build      deps + models only
#   ./install.sh --skip-models   do not download the chatbot models now
#   ./install.sh --with-xtts     also install the optional Coqui XTTS voice
#   ./install.sh --check         only verify an existing install
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"
STAMP_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/delivery-bot"
mkdir -p "$STAMP_DIR"

DO_BUILD=1 DO_MODELS=1 WITH_XTTS=0 CHECK_ONLY=0
for arg in "$@"; do
  case "$arg" in
    --no-build) DO_BUILD=0 ;;
    --skip-models) DO_MODELS=0 ;;
    --with-xtts) WITH_XTTS=1 ;;
    --check) CHECK_ONLY=1 ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

say()  { printf '\n==> %s\n' "$*"; }
ok()   { printf '  [ok] %s\n' "$*"; }
warn() { printf '  [warn] %s\n' "$*" >&2; }
die()  { printf '  [error] %s\n' "$*" >&2; exit 1; }
trap 'die "failed at line $LINENO (see the output above)"' ERR

if [ "$(id -u)" -eq 0 ]; then SUDO=""; else SUDO="sudo"; fi

stamp_ok()  { [ -f "$STAMP_DIR/$1" ] && [ "$(cat "$STAMP_DIR/$1")" = "$2" ]; }
stamp_set() { printf '%s' "$2" > "$STAMP_DIR/$1"; }
hash_of()   { cat "$@" | sha256sum | cut -d' ' -f1; }

# ---------------------------------------------------------------- checks
check_system() {
  say "Checking the system"
  [ "$(uname -s)" = "Linux" ] || die "Linux is required"
  if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    if [ "${ID:-}" != "ubuntu" ] || [ "${VERSION_ID:-}" != "22.04" ]; then
      warn "tested on Ubuntu 22.04; found ${PRETTY_NAME:-unknown}"
    else
      ok "Ubuntu 22.04"
    fi
  fi
  [ -f /opt/ros/humble/setup.bash ] || die "ROS 2 Humble not found at /opt/ros/humble. Install it first: https://docs.ros.org/en/humble/Installation/Ubuntu-Install-Debs.html"
  ok "ROS 2 Humble"
}

self_check() {
  say "Self-check"
  local bad=0
  python3 - <<'PY' || bad=1
import importlib, sys
mods = ["cv2", "pygame", "pyzbar", "qrcode", "onnxruntime", "websockets", "PIL",
        "fpdf", "plotly", "streamlit", "pandas", "matplotlib", "langchain",
        "langgraph", "edge_tts", "yaml", "flask_socketio", "waitress"]
missing = []
for m in mods:
    try:
        importlib.import_module(m)
    except Exception as e:
        missing.append(f"{m} ({type(e).__name__})")
if missing:
    print("  [error] Python modules failed to import:", ", ".join(missing))
    sys.exit(1)
print("  [ok] Python modules import")
PY
  if python3 -m pip check >/dev/null 2>&1; then
    ok "pip check: no conflicts"
  else
    warn "pip check reports conflicts:"; python3 -m pip check || true
  fi
  if [ -f install/setup.bash ]; then ok "workspace built (install/setup.bash)"; else warn "workspace not built yet"; fi
  [ "$bad" -eq 0 ] || die "self-check failed"
}

if [ "$CHECK_ONLY" -eq 1 ]; then check_system; self_check; exit 0; fi

check_system

# ---------------------------------------------------------------- apt (once)
say "System packages (apt, one pass)"
APT_PKGS="wget curl git build-essential cmake python3-pip python3-venv python3-rosdep python3-colcon-common-extensions libcurl4-openssl-dev libzbar0 libportaudio2 portaudio19-dev libsdl2-mixer-2.0-0"
APT_HASH="$(printf '%s' "$APT_PKGS" | sha256sum | cut -d' ' -f1)"
if stamp_ok apt "$APT_HASH"; then
  ok "already installed"
else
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
  $SUDO rosdep init
fi
ROSDEP_HASH="$(find src -name package.xml -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -d' ' -f1)"
if stamp_ok rosdep "$ROSDEP_HASH"; then
  ok "already satisfied for the current packages"
else
  rosdep update
  # -r: keep going past keys that only exist for optional/vendored packages
  rosdep install --from-paths src --ignore-src -r -y
  stamp_set rosdep "$ROSDEP_HASH"
fi

# ---------------------------------------------------------------- python (once)
say "Python packages (one resolver pass)"
REQ_FILES=(requirements.txt)
[ "$WITH_XTTS" -eq 1 ] && REQ_FILES+=(requirements-xtts.txt)
PY_HASH="$(hash_of "${REQ_FILES[@]}")"
if stamp_ok pip "$PY_HASH"; then
  ok "already installed for the current requirements"
else
  pip_args=(-r requirements.txt)
  [ "$WITH_XTTS" -eq 1 ] && pip_args+=(-r requirements-xtts.txt)
  python3 -m pip install "${pip_args[@]}"
  stamp_set pip "$PY_HASH"
fi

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
  python3 scripts/prefetch_models.py
else
  say "Skipping model download (first ./chat start will fetch them)"
fi

# ---------------------------------------------------------------- build
if [ "$DO_BUILD" -eq 1 ]; then
  say "Building the ROS workspace (colcon)"
  colcon build --symlink-install
  ok "built"
fi

self_check
say "Done. Next: ./app (mobile bridge + dashboard) and ./chat (chatbot). See README."
