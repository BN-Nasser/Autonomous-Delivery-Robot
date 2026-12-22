# Installer notes

Nothing about how the robot works was changed. The installer, Docker files, CI and
README are new. Besides those, these existing files were touched, and why:

| File | Change | Behavior difference |
| --- | --- | --- |
| `app` | Loads the private conda environment; the dashboard now starts before `ros2 launch` (it used to start after it, which only happens when the launch exits); no more `pip install` at startup; `sudo` is optional when freeing port 9090; `START_DASHBOARD=false` skips the dashboard (used by the Docker `bridge` service, default is on) | Same nodes and ports. The dashboard is up while the stack runs. |
| `chat` | Loads the private conda environment; the chatbot launch now gets Ctrl+C (background jobs in a script ignore it, which left the chatbot and the model running after you stopped `./chat`); `SKIP_CHAT_BRIDGE=1` skips `chat_bridge` when another container already runs it (default off) | Stopping `./chat` really stops the chatbot |
| `~/ws` | `install.sh` links `~/ws` to your clone if `~/ws` does not exist (the project reads files from `~/ws/src/App/...`) | Works wherever you cloned it |
| `Dockerfile` | In the image, `delivery_log.csv` is a link to the `/data` volume so the order logger (in `bridge`) and the dashboard (in `dashboard`) share one file | Same file, same content, just shared between containers |
| `install_deps.sh` | Now just calls `install.sh` | Old script no longer installs things by itself |
| `requirements.txt` | Pinned to the versions llama_ros needs; `torch` and `TTS` moved to `requirements-xtts.txt` (`./install.sh --with-xtts`) | Coqui XTTS voice is optional now, Piper is the default voice |
| `llama_cpp_vendor/CMakeLists.txt` | CUDA was forced on; now on when the CUDA Toolkit is found (or `-DDELIVERYBOT_CUDA=ON`), off otherwise | Same on a GPU machine, builds on a CPU machine |
| `whisper_cpp_vendor/CMakeLists.txt` | Follows `DELIVERYBOT_CUDA` | Same as above |
| `whisper_onnxruntime_vendor/CMakeLists.txt`, `piper_vendor/CMakeLists.txt` (+ `fetch_onnxruntime.py`, `patch_piper.cmake`) | ONNX Runtime comes from NuGet; the old GitHub release link returns 404 | Same library version family, builds again |

No launch files, node code or parameters were edited. `scripts/check_nodes.sh` (run in CI)
checks that every package and executable named in `app.launch.py` and `chatbot.launch.py`
exists after the build, and that the core nodes appear in `ros2 node list` while `./app` runs.
