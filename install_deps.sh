#!/bin/bash
# Kept for compatibility: installs dependencies only (no colcon build).
# The full one-command installer is ./install.sh
exec "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/install.sh" --no-build "$@"
