#!/usr/bin/env python3
"""Sync the Docker Hub short description and Overview for both images.

The canonical Overview text lives in docs/dockerhub/*.md. This script logs
in to the Docker Hub API with DOCKERHUB_USERNAME / DOCKERHUB_TOKEN (a Docker
Hub access token), PATCHes description + full_description for each
repository, then reads the public repository back and verifies the Overview
is really there.

A published image without a premium Overview is not a complete release, so
this runs after every successful push. If the Hub API rejects the token
(for example a token whose scope cannot edit repository metadata), the
script prints a loud ::warning:: and exits 0 so the image publish itself is
not failed by a metadata problem; the warning means the Overview still has
to be set by hand and the release is not complete until it shows.

Usage:
    DOCKERHUB_USERNAME=... DOCKERHUB_TOKEN=... \
        python3 scripts/sync-dockerhub-overview.py [--dry-run]
"""

import argparse
import json
import os
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
API = os.environ.get("DOCKERHUB_API_BASE", "https://hub.docker.com/v2").rstrip("/")

REPOSITORIES = [
    {
        "repository": "bnnasser/delivery-bot",
        "short": "ROS 2 Humble delivery-robot stack: simulation, Nav2, RViz, "
                 "Gazebo Fortress, dashboard and chat.",
        "overview": ROOT / "docs" / "dockerhub" / "delivery-bot.md",
        "marker": "# Autonomous Delivery Robot — main stack",
    },
    {
        "repository": "bnnasser/delivery-bot-robot",
        "short": "Raspberry Pi drivers for the ROS 2 delivery robot: motors, "
                 "lidar, camera and IMU (amd64/arm64).",
        "overview": ROOT / "docs" / "dockerhub" / "delivery-bot-robot.md",
        "marker": "# Autonomous Delivery Robot — Raspberry Pi drivers",
    },
]


def request(method, url, payload=None, jwt=None):
    data = json.dumps(payload).encode() if payload is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Content-Type", "application/json")
    if jwt:
        req.add_header("Authorization", f"JWT {jwt}")
    with urllib.request.urlopen(req, timeout=60) as response:
        body = response.read().decode()
        return response.status, json.loads(body) if body else {}


def warn(message):
    print(f"::warning title=Docker Hub Overview::{message}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dry-run", action="store_true",
                        help="validate the Overview files and print the "
                             "payloads without calling the Hub API")
    args = parser.parse_args()

    payloads = []
    for repo in REPOSITORIES:
        text = repo["overview"].read_text(encoding="utf-8")
        if repo["marker"] not in text:
            print(f"error: {repo['overview']} is missing its heading "
                  f"{repo['marker']!r}", file=sys.stderr)
            return 1
        if len(repo["short"]) > 100:
            print(f"error: short description for {repo['repository']} is "
                  f"{len(repo['short'])} chars, Docker Hub allows 100",
                  file=sys.stderr)
            return 1
        payloads.append((repo, {"description": repo["short"],
                                "full_description": text}))
        print(f"{repo['repository']}: short description "
              f"{len(repo['short'])} chars, Overview {len(text)} chars")

    if args.dry_run:
        for repo, payload in payloads:
            print(f"[dry-run] PATCH {API}/repositories/"
                  f"{repo['repository']}/ description="
                  f"{payload['description']!r} full_description="
                  f"<{len(payload['full_description'])} chars>")
        print("[dry-run] no Hub API call was made")
        return 0

    username = os.environ.get("DOCKERHUB_USERNAME", "")
    token = os.environ.get("DOCKERHUB_TOKEN", "")
    if not username or not token:
        warn("DOCKERHUB_USERNAME/DOCKERHUB_TOKEN are not set; the Docker "
             "Hub Overview was NOT synced and the release is not complete "
             "until both pages show their Overview.")
        return 0

    try:
        _, login = request("POST", f"{API}/users/login/",
                           {"username": username, "password": token})
        jwt = login["token"]
    except Exception as exc:  # noqa: BLE001 - report, never fail the publish
        warn(f"Docker Hub API login failed ({exc}); the Overview was NOT "
             "synced. Set it by hand and check the token scope.")
        return 0

    for repo, payload in payloads:
        url = f"{API}/repositories/{repo['repository']}/"
        try:
            status, _ = request("PATCH", url, payload, jwt=jwt)
            print(f"{repo['repository']}: Overview PATCH returned {status}")
        except urllib.error.HTTPError as exc:
            detail = exc.read().decode(errors="replace")[:300]
            warn(f"Docker Hub rejected the Overview update for "
                 f"{repo['repository']} (HTTP {exc.code}: {detail}). "
                 "Editing repository metadata needs a token scope that "
                 "allows it; set the Overview by hand until then.")
            continue
        except Exception as exc:  # noqa: BLE001
            warn(f"Docker Hub Overview update for {repo['repository']} "
                 f"failed ({exc}); set it by hand.")
            continue
        # Prove the Overview is really on the public page, not just accepted.
        try:
            _, public = request("GET", url)
            shown = public.get("full_description") or ""
            if repo["marker"] in shown and \
                    public.get("description") == repo["short"]:
                print(f"{repo['repository']}: Overview verified on the "
                      "public Docker Hub page")
            else:
                warn(f"{repo['repository']}: PATCH was accepted but the "
                     "public page does not show the expected Overview yet.")
        except Exception as exc:  # noqa: BLE001
            warn(f"could not verify the public Overview for "
                 f"{repo['repository']} ({exc}).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
