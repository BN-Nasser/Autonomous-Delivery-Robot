# shellcheck shell=bash
# Sourced by ./app, ./chat and the Docker entrypoint (do not run directly).
# Puts the project's private Python environment (.venv, made by install.sh) first,
# and keeps ~/.local packages out of it.
_DB_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export PYTHONNOUSERSITE=1
if [ -f "$_DB_ROOT/.venv/bin/activate" ]; then
  # shellcheck disable=SC1091
  . "$_DB_ROOT/.venv/bin/activate"
else
  echo "No Python environment at $_DB_ROOT/.venv. Run ./install.sh first." >&2
  return 1
fi
