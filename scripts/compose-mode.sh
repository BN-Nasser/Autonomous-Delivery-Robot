#!/usr/bin/env bash
# Docker entry points for the two modes. Used by ./docker-real and ./docker-sim.
#   ./docker-sim             simulation stack in Docker (bridge, dashboard, chat)
#   ./docker-sim --gui       + Gazebo Fortress and RViz in Docker, drawn on your screen (X11)
#   ./docker-sim --headless  stack only, no windows (servers, CI, SSH)
#   ./docker-real            real-robot laptop stack in Docker (bridge, dashboard, chat, Nav2)
#   ./docker-real --gui      + RViz in Docker, drawn on your screen (X11)
#   ./docker-real --pi       Raspberry Pi: only the robot drivers (andino_bringup) in Docker
#   ./docker-real down | ./docker-sim down    stop everything of that mode
#
# Images are pulled from Docker Hub (bnnasser/delivery-bot and
# bnnasser/delivery-bot-robot), so no local build is needed. Developers who
# changed the code build locally instead with DELIVERYBOT_BUILD=1, which uses
# the combined docker-compose.yml and its profiles.
# DRY_RUN=1 prints the docker commands instead of running them.
set -e
MODE="${1:-}"; ACTION="${2:-up}"
case "$MODE" in real|sim) ;; *) echo "usage: scripts/compose-mode.sh real|sim [--gui|--headless|--pi|down]"; exit 2 ;; esac
cd "$(dirname "${BASH_SOURCE[0]}")/.."
run() { if [ -n "${DRY_RUN:-}" ]; then echo "docker $*"; else docker "$@"; fi; }
pull() { # a failed pull (offline) is fine when the image is already here
  if [ -n "${DRY_RUN:-}" ]; then echo "docker $*"; else docker "$@" || echo "  [warn] pull failed (offline?); using the local image if present" >&2; fi
}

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
