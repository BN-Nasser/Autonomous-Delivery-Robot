#!/usr/bin/env python3
"""Check an install.sh log: every step ran exactly once and in the intended order."""
import re
import sys

# (heading prefix, required). Optional steps only show up when something was missing.
ORDER = [
    ("Checking the system", True),
    ("Installing ROS 2 Humble", False),
    ("System packages", True),
    ("ROS dependencies", True),
    ("Python packages", True),
    ("Installing Miniconda", False),
    ("Installing the CUDA Toolkit", False),
    ("GPU support", True),
    ("ONNX Runtime C++ headers", True),
    ("Chatbot models", False),
    ("Skipping model download", False),
    ("Workspace link", True),
    ("Building the ROS workspace", True),
    ("Shell setup", True),
    ("Self-check", True),
    ("Done", True),
]
text = open(sys.argv[1], encoding="utf-8", errors="replace").read()
heads = [m.group(1) for m in re.finditer(r"^==> (.*)$", text, re.M)]
pos = -1
ok = True
for name, required in ORDER:
    hits = [i for i, h in enumerate(heads) if h.startswith(name)]
    if not hits and not required:
        continue
    if len(hits) != 1:
        print(f"FAIL: step '{name}' appears {len(hits)} times (expected 1)")
        ok = False
        continue
    if hits[0] < pos:
        print(f"FAIL: step '{name}' is out of order")
        ok = False
    pos = max(pos, hits[0])
    print(f"ok: {name}")
sys.exit(0 if ok else 1)
