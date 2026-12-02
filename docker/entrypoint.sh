#!/usr/bin/env bash
# Sources ROS, the private Python environment and the built workspace, then runs the given command.
set -e
set +u
# shellcheck source=/dev/null
source /opt/ros/humble/setup.bash
# shellcheck source=/dev/null
source /ws/scripts/env.sh
# shellcheck source=/dev/null
[ -f /ws/install/setup.bash ] && source /ws/install/setup.bash
set -u
# The order log lives in the "orders" volume so the bridge and the dashboard share one file.
if [ -f /seed/delivery_log.csv ] && [ -d /data ] && [ ! -e /data/delivery_log.csv ]; then
  cp /seed/delivery_log.csv /data/delivery_log.csv
fi
exec "$@"
