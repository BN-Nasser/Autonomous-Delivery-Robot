#!/usr/bin/env python3
"""Fetch ONNX Runtime from NuGet and lay it out like the old GitHub release tarball.

The GitHub release files for microsoft/onnxruntime are no longer downloadable, so
the same version is taken from the NuGet package, which carries the C++ headers
and the Linux libraries.

Usage: fetch_onnxruntime.py VERSION x64|aarch64 gpu|cpu OUT_DIR
Result: OUT_DIR/include and OUT_DIR/lib
"""
import shutil
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path

version, arch, flavor, out = sys.argv[1:5]
rid = {"x64": "linux-x64", "aarch64": "linux-arm64"}[arch]
pkg = "microsoft.ml.onnxruntime.gpu.linux" if flavor == "gpu" else "microsoft.ml.onnxruntime"
url = f"https://api.nuget.org/v3-flatcontainer/{pkg}/{version}/{pkg}.{version}.nupkg"

out = Path(out)
tmp = Path(tempfile.mkdtemp())
try:
    pkg_file = tmp / "ort.nupkg"
    with urllib.request.urlopen(url, timeout=120) as r, open(pkg_file, "wb") as f:
        shutil.copyfileobj(r, f)
    with zipfile.ZipFile(pkg_file) as z:
        z.extractall(tmp / "x")
    inc = next((p for p in (tmp / "x/build/native/include", tmp / "x/buildTransitive/native/include")
                if (p / "onnxruntime_cxx_api.h").exists()), None)
    lib = tmp / "x/runtimes" / rid / "native"
    if inc is None or not lib.is_dir():
        sys.exit(f"unexpected package layout in {url}")
    if out.exists():
        shutil.rmtree(out)
    shutil.copytree(inc, out / "include")
    shutil.copytree(lib, out / "lib")
    # The NuGet library is named libonnxruntime.so but its SONAME is versioned
    # (libonnxruntime.so.1), so add the names the dynamic loader asks for.
    for name in ("libonnxruntime.so.1", f"libonnxruntime.so.{version}"):
        link = out / "lib" / name
        if not link.exists():
            link.symlink_to("libonnxruntime.so")
finally:
    shutil.rmtree(tmp, ignore_errors=True)
print(f"ONNX Runtime {version} ({arch}, {flavor}) ready in {out}")
