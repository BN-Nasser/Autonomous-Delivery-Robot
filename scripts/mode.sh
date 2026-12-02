#!/usr/bin/env bash
# Runs one of the two modes without Docker. Used by ./sim and ./real.
#   sim   app + chat + Gazebo with the andino_gz package (its launch also opens RViz)
#   real  app + chat + RViz on this laptop; the Raspberry Pi runs only andino_bringup
# --stack-only starts the robot side of the mode without app and chat: sim = Gazebo + Nav2 + RViz
# (andino_gz), real = RViz + Nav2. --gui-only starts just the windows (Gazebo/RViz) on this laptop and leaves app and chat to the
# Docker stack (docker compose up -d). Ctrl+C stops everything this script started.
set -e
MODE="${1:-}"
GUI_ONLY=0; STACK_ONLY=0
case "${2:-}" in --gui-only) GUI_ONLY=1 ;; --stack-only) STACK_ONLY=1 ;; "") ;; *) echo "unknown option ${2}"; exit 2 ;; esac
case "$MODE" in sim|real) ;; *) echo "usage: scripts/mode.sh sim|real [--gui-only|--stack-only]"; exit 2 ;; esac
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
set +u
# shellcheck disable=SC1091
source /opt/ros/humble/setup.bash || { echo "ROS 2 Humble not found. Run ./install.sh first."; exit 1; }
# shellcheck disable=SC1091
source "$ROOT/scripts/env.sh" || exit 1
# shellcheck disable=SC1091
[ -f install/setup.bash ] && source install/setup.bash || { echo "Workspace not built. Run ./install.sh first."; exit 1; }
set -u
: "${ROS_DOMAIN_ID:=0}"; : "${ROS_LOCALHOST_ONLY:=0}"
export ROS_DOMAIN_ID ROS_LOCALHOST_ONLY

# Each part runs in its own process group so Ctrl+C can reach all of its children.
PIDS=()
start() { # name command...
  local name="$1"; shift
  mkdir -p "$HOME/.ros"
  echo "  -> $name (log: ~/.ros/mode-$name.log)"
  setsid python3 -c 'import os,signal,sys; signal.signal(signal.SIGINT, signal.SIG_DFL); os.execvp(sys.argv[1], sys.argv[1:])' "$@" > "$HOME/.ros/mode-$name.log" 2>&1 &
  PIDS+=($!)
}
stop_all() {
  trap - INT TERM EXIT
  echo; echo "Stopping ($MODE mode)..."
  for p in "${PIDS[@]}"; do kill -INT -- "-$p" 2>/dev/null || true; done
  for _ in $(seq 1 20); do
    alive=0; for p in "${PIDS[@]}"; do kill -0 -- "-$p" 2>/dev/null && alive=1; done
    [ "$alive" = 0 ] && break; sleep 1
  done
  for p in "${PIDS[@]}"; do kill -TERM -- "-$p" 2>/dev/null || true; done
  pkill -f "streamlit.*${DASHBOARD_PORT:-8502}" 2>/dev/null || true
  echo "Stopped."
}
trap stop_all INT TERM EXIT

echo "Mode: $MODE   ROS_DOMAIN_ID=$ROS_DOMAIN_ID"
if [ "$MODE" = sim ]; then
  echo "Simulation: Gazebo + RViz (andino_gz), app and chat. Nothing runs on the Pi."
  start gazebo ros2 launch andino_gz andino_gz.launch.py nav2:=True world_name:=office.sdf map:=office
else
  echo "Real robot: RViz, app and chat here. The Pi must run: ros2 launch andino_bringup andino_robot.launch.py"
  if [ -n "${PI_HOST:-}" ]; then
    # Optional: start the Pi's drivers over SSH (needs key login and the workspace in ~/ws on the Pi).
    echo "  -> starting the drivers on ${PI_HOST} over SSH"
    start pi-drivers ssh -tt "$PI_HOST" "source /opt/ros/humble/setup.bash && source ~/ws/install/setup.bash && ROS_DOMAIN_ID=$ROS_DOMAIN_ID ros2 launch andino_bringup andino_robot.launch.py"
  fi
  start rviz ros2 launch andino_bringup rviz.launch.py
  # Navigation for the real robot (needs the Pi's drivers for /scan, /odom, tf). Not started with --gui-only.
  if [ "$GUI_ONLY" = 0 ]; then
    start nav ros2 launch andino_navigation bringup.launch.py map:=HTI.yaml
  fi
fi
if [ "$GUI_ONLY" = 0 ] && [ "$STACK_ONLY" = 0 ]; then
  START_DASHBOARD=true start app ./app
  start chat ./chat
else
  echo "  (app, dashboard and chat are not started here: ./app and ./chat, or docker compose up -d)"
fi
echo
echo "Running. Phone: ws://<this-laptop-ip>:${ROSBRIDGE_PORT:-9090}   Dashboard: http://localhost:${DASHBOARD_PORT:-8502}"
echo "Press Ctrl+C to stop everything."
# Exit when any part ends on its own, so a crashed part is not left unnoticed.
# Navigation may stop by itself while the Pi is not there yet; that is not a reason to stop the rest.
NAV_PID=""
while true; do
  wait -n "${PIDS[@]}" 2>/dev/null || true
  dead=0
  for p in "${PIDS[@]}"; do kill -0 -- "-$p" 2>/dev/null || kill -0 "$p" 2>/dev/null || { dead=1; break; }; done
  [ "$dead" = 1 ] && break
  sleep 2
done
echo "A part exited. Last lines of each log are in ~/.ros/mode-*.log"
