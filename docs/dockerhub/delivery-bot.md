# Autonomous Delivery Robot — main stack

<div align="center">

[![ROS 2 Humble](https://img.shields.io/badge/ROS_2-Humble-22314E?style=for-the-badge&logo=ros&logoColor=white)](https://docs.ros.org/en/humble/)
[![Gazebo Fortress](https://img.shields.io/badge/Gazebo-Fortress_(Ignition_6)-FF6F00?style=for-the-badge&logo=gazebo&logoColor=white)](https://gazebosim.org/)
[![RViz2](https://img.shields.io/badge/RViz2-22314E?style=for-the-badge&logo=ros&logoColor=white)](https://github.com/ros2/rviz)
[![Docker Hub](https://img.shields.io/badge/Docker_Hub-bnnasser%2Fdelivery--bot-2496ED?style=for-the-badge&logo=docker&logoColor=white)](https://hub.docker.com/r/bnnasser/delivery-bot)

**The simulation and real-robot laptop stack for an autonomous indoor delivery robot — ROS 2 Humble, Nav2, Gazebo Fortress, RViz2, dashboard, phone bridge and chatbot in one tested image.**

[Source code](https://github.com/BN-Nasser/Autonomous-Delivery-Robot) ·
[Full documentation](https://github.com/BN-Nasser/Autonomous-Delivery-Robot#readme) ·
[Robot drivers image](https://hub.docker.com/r/bnnasser/delivery-bot-robot)

</div>

## Quick start

The recommended way to run this image is through the project installer and its per-mode Compose files. Clone the repository, then start with one command:

```bash
git clone https://github.com/BN-Nasser/Autonomous-Delivery-Robot.git
cd Autonomous-Delivery-Robot
./install.sh
```

`./install.sh` asks you to choose **Docker or Conda first**. On the Docker path it installs Docker Engine and the Compose plugin for you when they are missing (Ubuntu/Debian, official Docker apt repository, asks before `sudo`), pulls the published images from Docker Hub, and starts the stack in the same run. Conda is not downloaded on the Docker path.

Already have Docker and the repository? Go straight to a mode:

```bash
./docker-sim --gui       # Simulation: Gazebo Fortress + Nav2 + RViz
./docker-sim --headless  # Simulation stack without windows
./docker-real --gui      # Real robot: laptop stack + RViz (no Gazebo)
./docker-sim down        # Stop simulation
./docker-real down       # Stop the real-robot stack
```

On a Linux desktop, run `xhost +local:root` once before using `--gui` so the Gazebo/RViz windows can draw on your screen.

## Pull the image directly

```bash
docker pull bnnasser/delivery-bot:latest
docker pull bnnasser/delivery-bot:1.0.0
docker pull bnnasser/delivery-bot:gpu-1.0.0
```

Pulling alone does not start the stack — use the Compose files and launchers from the repository above so the bridge, dashboard, chatbot and navigation services start together with the right networking and volumes.

## Tags

| Tag | What it is | Architecture |
| --- | --- | --- |
| `1.0.0` | Current fixed release of the main stack | `linux/amd64` |
| `latest` | Newest successful release | `linux/amd64` |
| `simulation` | Alias that moves with `latest` | `linux/amd64` |
| `gpu-1.0.0` | Same stack with the chatbot built for CUDA | `linux/amd64` |
| `gpu` | Newest GPU release | `linux/amd64` |
| `<commit-sha>` / `gpu-<commit-sha>` | Exact build from one source commit | `linux/amd64` |

Version tags are fixed once published; `latest`, `simulation` and `gpu` move to the newest successful release. Pin a release from the repository launchers with:

```bash
DELIVERYBOT_VERSION=1.0.0 ./docker-sim --gui
DELIVERYBOT_VERSION=1.0.0 ./docker-real --gui
# GPU Compose override: DELIVERYBOT_GPU_TAG=gpu-1.0.0
```

## What is inside

- **ROS 2 Humble** workspace for the delivery robot, built and smoke-tested in CI before every push.
- **Simulation**: Gazebo Fortress (Ignition Gazebo 6) office world with Nav2 and RViz2 through the `andino_gz` package.
- **Real-robot laptop stack**: Nav2 and RViz2 with the project map, talking to the Raspberry Pi drivers in [`bnnasser/delivery-bot-robot`](https://hub.docker.com/r/bnnasser/delivery-bot-robot).
- **Dashboard** at `http://localhost:8502`.
- **Phone bridge** (rosbridge) on port `9090`, used by the Android app.
- **Chatbot** service; the `gpu` tags build it for CUDA and need an NVIDIA host with a working driver.

## Ports

| Port | Service |
| --- | --- |
| `8502` | Dashboard |
| `9090` | Phone bridge (rosbridge WebSocket) |
| `8080` | Video stream |
| `8503` | Second dashboard window |
| `8070` | Map HTTP service |

## Honest limits

CI verifies the image builds, the simulation stack comes up headless, Gazebo Fortress and RViz start on a virtual screen, and the published image is pulled back from Docker Hub and smoke-tested again. CI cannot verify your real network, a physical Raspberry Pi, motors, lidar, camera, or a real display — those still need a check on your own hardware.

## Source and license

- Source: https://github.com/BN-Nasser/Autonomous-Delivery-Robot
- Robot drivers image: https://hub.docker.com/r/bnnasser/delivery-bot-robot
- License: MIT (see the repository `LICENSE` file)
