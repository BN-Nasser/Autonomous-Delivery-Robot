#!/usr/bin/env bash
# Checks that ./app and ./chat would start the same nodes the launch files name.
# 1) every package/executable named in the launch files exists in the built workspace
# 2) with ./app running, the core nodes show up in `ros2 node list`
set +u
# shellcheck disable=SC1091
source /opt/ros/humble/setup.bash
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/scripts/env.sh"
# shellcheck disable=SC1091
source "$ROOT/install/setup.bash"
bad=0
for lf in src/deliverybot_bringup/launch/app.launch.py src/App/chatbot/chatbot_ros/launch/chatbot.launch.py; do
  pkgs=$(python3 - "$ROOT/$lf" <<'PY'
import re, sys
t = open(sys.argv[1]).read()
for m in re.finditer(r"package\s*=\s*['\"]([\w]+)['\"]\s*,\s*executable\s*=\s*['\"]([\w.]+)['\"]", t):
    print(m.group(1), m.group(2))
PY
)
  while read -r pkg exe; do
    [ -z "$pkg" ] && continue
    # Optional in the launch file (start_map_http defaults to false) and not part of this repo.
    [ "$pkg" = "map_http_bridge" ] && { echo "skip $pkg/$exe (optional, off by default)"; continue; }
    if ros2 pkg executables "$pkg" 2>/dev/null | grep -q " $exe\$"; then echo "ok   $pkg/$exe"
    else echo "MISSING $pkg/$exe (named in $lf)"; bad=1; fi
  done <<< "$pkgs"
done
if [ "${1:-}" = "--running" ]; then
  # Nodes register a little after the launch starts: wait up to a minute for all of them.
  for _ in $(seq 1 12); do
    nodes=$(ros2 node list 2>/dev/null)
    miss=0
    for n in rosbridge_websocket web_video_server app_goal_gateway order_logger_node; do
      echo "$nodes" | grep -q "/$n\$" || miss=1
    done
    [ "$miss" = 0 ] && break
    sleep 5
  done
  echo "$nodes"
  for n in rosbridge_websocket web_video_server app_goal_gateway order_logger_node; do
    echo "$nodes" | grep -q "/$n\$" && echo "running $n" || { echo "NOT RUNNING $n"; bad=1; }
  done
fi
exit $bad
