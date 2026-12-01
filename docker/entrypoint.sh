#!/usr/bin/env bash
# Sources ROS + the built workspace, then runs the given command (./app, ./chat, ...).
set -e
set +u
source /opt/ros/humble/setup.bash
[ -f /ws/install/setup.bash ] && source /ws/install/setup.bash
set -u
exec "$@"
