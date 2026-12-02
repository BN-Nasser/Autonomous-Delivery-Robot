#!/usr/bin/env bash
# Docker entry points for the two modes. Used by ./docker-real and ./docker-sim.
#   ./docker-real            laptop: app, dashboard, chat and Nav2 (HTI map) in Docker. RViz on the laptop: ./real --gui-only
#   ./docker-real --gui      same, with RViz also in Docker (no ROS install needed, draws through X11)
#   ./docker-real --pi       Raspberry Pi: only the robot drivers (andino_bringup) in Docker
#   ./docker-sim             laptop: app, dashboard, chat in Docker. Gazebo + RViz on the laptop: ./sim --gui-only
#   ./docker-sim --gui       same, with Gazebo + RViz also in Docker (andino_gz, X11)
#   ./docker-real down | ./docker-sim down    stop everything of that mode
# DRY_RUN=1 prints the docker command instead of running it.
set -e
MODE="${1:-}"; ACTION="${2:-up}"
case "$MODE" in real|sim) ;; *) echo "usage: scripts/compose-mode.sh real|sim [--gui|--pi|down]"; exit 2 ;; esac
cd "$(dirname "${BASH_SOURCE[0]}")/.."
run() { if [ -n "${DRY_RUN:-}" ]; then echo "docker compose $*"; else docker compose "$@"; fi; }
case "$ACTION" in
  up)
    if [ "$MODE" = real ]; then run --profile nav up -d --build; else run up -d --build; fi
    if [ "$MODE" = real ]; then
      echo "Stack is up. On the laptop: ./real --gui-only   (RViz). On the Pi: ./docker-real --pi  (or ros2 launch andino_bringup andino_robot.launch.py)"
    else
      echo "Stack is up. On the laptop: ./sim --gui-only   (Gazebo + RViz from andino_gz)"
    fi ;;
  --gui)
    run --profile "$MODE" up -d --build
    echo "Stack and the windows run in Docker (X11). If no window opens: xhost +local:root" ;;
  --pi)
    [ "$MODE" = real ] || { echo "--pi only exists for ./docker-real (simulation does not use the Pi)"; exit 2; }
    run --profile pi up -d --build robot ;;
  down)
    run --profile real --profile nav --profile sim --profile pi down ;;
  *) echo "unknown option: $ACTION"; exit 2 ;;
esac
