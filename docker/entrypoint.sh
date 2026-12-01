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
exec "$@"
