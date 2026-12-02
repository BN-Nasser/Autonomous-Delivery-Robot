#!/usr/bin/env bash
# Sources ROS and the built robot workspace, then runs the given command.
set -e
set +u
# shellcheck source=/dev/null
source /opt/ros/humble/setup.bash
# shellcheck source=/dev/null
source /ws/install/setup.bash
set -u
exec "$@"
