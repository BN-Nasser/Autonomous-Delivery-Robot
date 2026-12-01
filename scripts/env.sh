# shellcheck shell=bash
# Sourced by ./app, ./chat, the Docker entrypoint and the ~/.bashrc block (do not run directly).
# Puts the project's conda environment (made by install.sh) first on PATH and
# keeps ~/.local packages out of it. Nothing here touches your conda config.
_DB_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export PYTHONNOUSERSITE=1
DB_ENV_DIR=""
# shellcheck disable=SC1091
[ -f "$_DB_ROOT/.conda-env" ] && . "$_DB_ROOT/.conda-env"
if [ -n "$DB_ENV_DIR" ] && [ -x "$DB_ENV_DIR/bin/python" ]; then
  export CONDA_PREFIX="$DB_ENV_DIR" CONDA_DEFAULT_ENV="delivery-bot"
  export PATH="$DB_ENV_DIR/bin:$PATH"
else
  echo "No conda environment for this project. Run ./install.sh first." >&2
  return 1
fi
# CUDA runtime for the GPU build of the chatbot (only when the toolkit is installed).
if [ -d /usr/local/cuda/bin ]; then
  export PATH="/usr/local/cuda/bin:$PATH"
  export LD_LIBRARY_PATH="/usr/local/cuda/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi
