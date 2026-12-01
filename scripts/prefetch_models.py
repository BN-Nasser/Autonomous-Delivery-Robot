#!/usr/bin/env python3
"""Download the chatbot models once, into the standard Hugging Face cache.

The chatbot launch file (src/App/chatbot/chatbot_ros/launch) names these exact
repos and files. Keep this list in sync with it.
Usage: prefetch_models.py [--list]
"""
import os
import sys

# The C++ downloaders in llama_ros, whisper_ros and piper_ros always use this
# folder and ignore HF_HOME, so the prefetch must write to exactly the same place.
CACHE_DIR = os.path.expanduser("~/.cache/huggingface/hub")

MODELS = [
    ("Qwen/Qwen2.5-Coder-3B-Instruct-GGUF", "qwen2.5-coder-3b-instruct-q4_k_m.gguf"),
    ("ggerganov/whisper.cpp", "ggml-small.bin"),
    ("rhasspy/piper-voices", "en/en_US/lessac/medium/en_US-lessac-medium.onnx"),
    ("rhasspy/piper-voices", "en/en_US/lessac/medium/en_US-lessac-medium.onnx.json"),
]


def main() -> int:
    if "--list" in sys.argv:
        for repo, name in MODELS:
            print(f"{repo} {name}")
        return 0
    try:
        from huggingface_hub import hf_hub_download
    except ImportError:
        print("huggingface_hub is missing: run ./install.sh first", file=sys.stderr)
        return 2
    failed = 0
    for repo, name in MODELS:
        try:
            # Already-cached files are reused, so re-runs download nothing.
            try:
                path = hf_hub_download(repo_id=repo, filename=name, cache_dir=CACHE_DIR, local_files_only=True)
                print(f"skip {repo}/{name} (already downloaded) -> {path}")
            except Exception:
                path = hf_hub_download(repo_id=repo, filename=name, cache_dir=CACHE_DIR)
                print(f"ok   {repo}/{name} -> {path}")
        except Exception as exc:  # network, auth, rename
            failed += 1
            print(f"FAIL {repo}/{name}: {exc}", file=sys.stderr)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
