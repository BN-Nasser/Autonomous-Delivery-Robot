#!/usr/bin/env bash
# Docker entry points for the two modes. Used by ./docker-real and ./docker-sim,
# and by ./install.sh on its Docker path.
#   ./docker-sim             simulation stack in Docker (bridge, dashboard, chat)
#   ./docker-sim --gui       + Gazebo Fortress and RViz in Docker, drawn on your screen (X11)
#   ./docker-sim --headless  stack only, no windows (servers, CI, SSH)
#   ./docker-real            real-robot laptop stack in Docker (bridge, dashboard, chat, Nav2)
#   ./docker-real --gui      + RViz in Docker, drawn on your screen (X11)
#   ./docker-real --pi       Raspberry Pi: only the robot drivers (andino_bringup) in Docker
#   ./docker-real down | ./docker-sim down    stop everything of that mode
#
# No Docker yet? On Ubuntu/Debian this installs Docker Engine and the Compose
# plugin for you from Docker's official apt repository (asks before sudo),
# starts the service, adds you to the docker group, then pulls the published
# images from Docker Hub (bnnasser/delivery-bot and
# bnnasser/delivery-bot-robot) and starts the stack in the same run - no
# log-out-and-retry needed. Developers who changed the code build locally
# instead with DELIVERYBOT_BUILD=1, which uses the combined
# docker-compose.yml and its profiles.
# DRY_RUN=1 prints what would happen (including a Docker install) instead of
# running it. DELIVERYBOT_YES=1 skips the install/sudo questions.
set -e
MODE="${1:-}"; ACTION="${2:-up}"
case "$MODE" in real|sim) ;; *) echo "usage: scripts/compose-mode.sh real|sim [--gui|--headless|--pi|down]"; exit 2 ;; esac
cd "$(dirname "${BASH_SOURCE[0]}")/.."

say()  { printf '\n==> %s\n' "$*"; }
ok()   { printf '  [ok] %s\n' "$*"; }
warn() { printf '  [warn] %s\n' "$*" >&2; }
die()  { printf '  [error] %s\n' "$*" >&2; exit 1; }

if [ "$(id -u)" -eq 0 ]; then SUDO=""; else SUDO="sudo"; fi
DOCKER=(docker)
run() { if [ -n "${DRY_RUN:-}" ]; then echo "docker $*"; else "${DOCKER[@]}" "$@"; fi; }
pull() { # a failed pull (offline) is fine when the image is already here
  if [ -n "${DRY_RUN:-}" ]; then echo "docker $*"; else "${DOCKER[@]}" "$@" || echo "  [warn] pull failed (offline?); using the local image if present" >&2; fi
}

# Ask once before the first sudo step on an interactive terminal, so sudo is
# never a surprise. Non-interactive runs never wait for input.
SUDO_CONFIRMED=0
confirm_sudo() {
  [ -n "$SUDO" ] || return 0
  [ "$SUDO_CONFIRMED" -eq 1 ] && return 0
  SUDO_CONFIRMED=1
  if [ -t 0 ] && [ "${DELIVERYBOT_YES:-0}" != "1" ]; then
    printf '  This step uses sudo to install/start system packages. Continue? [y/N] '
    local answer; read -r answer
    case "$answer" in y|Y|yes|YES) ;; *) die "stopped before sudo. Nothing was installed by this step." ;; esac
  fi
}

have_docker()    { command -v docker >/dev/null 2>&1; }
have_compose()   { have_docker && docker compose version >/dev/null 2>&1; }
daemon_reachable() { docker info >/dev/null 2>&1; }

start_docker_service() {
  if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
    $SUDO systemctl enable --now docker >/dev/null 2>&1 || $SUDO systemctl start docker || true
  elif command -v service >/dev/null 2>&1; then
    $SUDO service docker start || true
  fi
}

# Wait for the daemon, trying plain docker first, then sudo docker (the
# docker group only applies after the next log-in, so this session may need
# sudo even right after a fresh install).
wait_for_daemon() {
  local i
  for i in $(seq 1 30); do
    if daemon_reachable; then DOCKER=(docker); return 0; fi
    if [ -n "$SUDO" ] && $SUDO docker info >/dev/null 2>&1; then DOCKER=(sudo docker); return 0; fi
    sleep 1
  done
  return 1
}

add_user_to_docker_group() {
  [ -n "$SUDO" ] || return 0
  if ! id -nG "${USER:-$(id -un)}" 2>/dev/null | tr ' ' '\n' | grep -qx docker; then
    $SUDO usermod -aG docker "${USER:-$(id -un)}" || true
    warn "added ${USER:-$(id -un)} to the docker group: it applies from your next log-in; this run continues without waiting for that"
  fi
}

verify_docker() {
  ok "Docker: $(docker --version)"
  ok "Compose: $(docker compose version)"
  ok "daemon reachable: $("${DOCKER[@]}" info --format '{{.ServerVersion}}' 2>/dev/null || echo yes)"
}

# Install Docker Engine + Compose plugin from Docker's official apt
# repository (Ubuntu/Debian, amd64/arm64 and any other dpkg architecture
# Docker publishes). Other systems get the official instructions instead.
install_docker() {
  local distro="" codename="" arch=""
  if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    distro="$(. /etc/os-release; printf '%s' "${ID:-}")"
    # shellcheck disable=SC1091
    codename="$(. /etc/os-release; printf '%s' "${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}")"
  fi
  case "$distro" in
    ubuntu|debian) ;;
    *) die "Docker is not installed, and automatic install only covers Ubuntu/Debian (found: ${distro:-unknown}). Install Docker Engine and the Compose plugin by the official steps for your system: https://docs.docker.com/engine/install/ - then run this command again." ;;
  esac
  [ -n "$codename" ] || die "could not detect the $distro release codename. Install Docker by the official steps: https://docs.docker.com/engine/install/$distro/ - then run this command again."
  arch="$(dpkg --print-architecture 2>/dev/null || uname -m)"

  if [ -t 0 ] && [ "${DELIVERYBOT_YES:-0}" != "1" ]; then
    printf '  Docker with the Compose plugin was not found. Install Docker now from the official Docker apt repository (uses sudo)? [y/N] '
    local answer; read -r answer
    case "$answer" in y|Y|yes|YES) SUDO_CONFIRMED=1 ;; *) die "install Docker first (https://docs.docker.com/engine/install/$distro/), then run this command again." ;; esac
  elif [ "${DELIVERYBOT_YES:-0}" != "1" ]; then
    die "Docker with the Compose plugin was not found, and this is not an interactive terminal, so nothing was installed. Run ./install.sh in a terminal to install Docker, or re-run with DELIVERYBOT_YES=1 to install it without questions."
  fi
  confirm_sudo

  say "Installing Docker Engine and the Compose plugin (official Docker apt repository, $distro $codename $arch)"
  # Packages that conflict with Docker's own (official install guide).
  $SUDO apt-get remove -y docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc >/dev/null 2>&1 || true
  $SUDO apt-get update
  $SUDO apt-get install -y ca-certificates curl
  $SUDO install -m 0755 -d /etc/apt/keyrings
  curl -fsSL "https://download.docker.com/linux/$distro/gpg" | $SUDO tee /etc/apt/keyrings/docker.asc >/dev/null
  $SUDO chmod a+r /etc/apt/keyrings/docker.asc
  echo "deb [arch=$arch signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/$distro $codename stable" \
    | $SUDO tee /etc/apt/sources.list.d/docker.list >/dev/null
  $SUDO apt-get update
  $SUDO apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

  start_docker_service
  add_user_to_docker_group
  if ! wait_for_daemon; then
    start_docker_service
    wait_for_daemon || die "Docker was installed but its daemon did not come up. Check: sudo systemctl status docker - then run this command again."
  fi
  ok "Docker installed and running"
  verify_docker
}

# Make sure Docker + Compose + a reachable daemon are ready, installing or
# starting whatever is missing, so the pull below just works.
ensure_docker() {
  if [ -n "${DRY_RUN:-}" ]; then
    if have_compose; then
      ok "[dry-run] Docker found: $(docker --version); Compose: $(docker compose version) (daemon would be checked/started)"
    else
      warn "[dry-run] Docker with the Compose plugin not found: would install Docker Engine + Compose plugin from the official Docker apt repository (sudo, Ubuntu/Debian), start the docker service, add ${USER:-$(id -un)} to the docker group, verify docker/compose/daemon, then:"
    fi
    return 0
  fi
  if have_compose; then
    if daemon_reachable; then verify_docker; return 0; fi
    warn "Docker is installed but its daemon is not reachable (stopped, or no permission yet). Fixing:"
    confirm_sudo
    start_docker_service
    if wait_for_daemon; then
      [ "${DOCKER[0]}" = "sudo" ] && add_user_to_docker_group
      verify_docker
      return 0
    fi
    die "Docker is installed but the daemon is still not reachable. Check: sudo systemctl status docker - then run this command again."
  fi
  install_docker
}

if [ "$ACTION" = "down" ] && ! have_docker; then
  echo "Docker is not installed, so there is nothing to stop."
  exit 0
fi
ensure_docker

if [ "${DELIVERYBOT_BUILD:-0}" = "1" ]; then
  # Developer path: build from source with the combined compose file.
  case "$ACTION" in
    up)         if [ "$MODE" = real ]; then run compose --profile nav up -d --build; else run compose up -d --build; fi ;;
    --gui)      run compose --profile "$MODE" up -d --build ;;
    --headless) if [ "$MODE" = real ]; then run compose --profile nav up -d --build; else run compose up -d --build; fi ;;
    --pi)       [ "$MODE" = real ] || { echo "--pi only exists for ./docker-real (simulation does not use the Pi)"; exit 2; }
                run compose --profile pi up -d --build robot ;;
    down)       run compose --profile real --profile nav --profile sim --profile pi down ;;
    *) echo "unknown option: $ACTION"; exit 2 ;;
  esac
  exit 0
fi

if [ "$MODE" = sim ]; then FILE=docker-compose.simulation.yml; else FILE=docker-compose.robot.yml; fi
case "$ACTION" in
  up|--headless)
    pull compose -f "$FILE" pull
    run compose -f "$FILE" up -d
    if [ "$MODE" = real ]; then
      echo "Stack is up. RViz: ./docker-real --gui (or ./real --gui-only on a native install). On the Pi: ./docker-real --pi"
    else
      echo "Stack is up. Gazebo + RViz: ./docker-sim --gui (or ./sim --gui-only on a native install)."
    fi
    echo "Dashboard: http://localhost:8502   Phone bridge: ws://<this-machine-ip>:9090" ;;
  --gui)
    pull compose -f "$FILE" pull
    run compose -f "$FILE" --profile gui up -d
    echo "Stack and the windows run in Docker (X11). If no window opens: xhost +local:root"
    echo "Dashboard: http://localhost:8502   Phone bridge: ws://<this-machine-ip>:9090" ;;
  --pi)
    [ "$MODE" = real ] || { echo "--pi only exists for ./docker-real (simulation does not use the Pi)"; exit 2; }
    pull compose -f "$FILE" pull robot
    run compose -f "$FILE" --profile pi up -d robot
    echo "Robot drivers are up on the Pi. On the laptop: ./docker-real --gui" ;;
  down)
    if [ "$MODE" = sim ]; then run compose -f "$FILE" --profile gui --profile setup down
    else run compose -f "$FILE" --profile gui --profile pi --profile setup down; fi ;;
  *) echo "unknown option: $ACTION"; exit 2 ;;
esac
