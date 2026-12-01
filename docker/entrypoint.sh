#!/usr/bin/env bash
# Sources ROS + the built workspace, then runs the given command (./app, ./chat, ...).
set -e
set +u
# shellcheck source=/dev/null
source /opt/ros/humble/setup.bash
# shellcheck source=/dev/null
[ -f /ws/install/setup.bash ] && source /ws/install/setup.bash
set -u
exec "$@"
