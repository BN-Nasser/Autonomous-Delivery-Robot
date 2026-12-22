# Autonomous Delivery Robot — Raspberry Pi drivers

<div align="center">

[![ROS 2 Humble](https://img.shields.io/badge/ROS_2-Humble-22314E?style=for-the-badge&logo=ros&logoColor=white)](https://docs.ros.org/en/humble/)
[![Raspberry Pi](https://img.shields.io/badge/Raspberry_Pi-arm64-C51A4A?style=for-the-badge&logo=raspberrypi&logoColor=white)](https://www.raspberrypi.com/)
[![Docker Hub](https://img.shields.io/badge/Docker_Hub-bnnasser%2Fdelivery--bot--robot-2496ED?style=for-the-badge&logo=docker&logoColor=white)](https://hub.docker.com/r/bnnasser/delivery-bot-robot)

**The on-robot driver image for an autonomous indoor delivery robot — motors, lidar, camera and IMU on a Raspberry Pi, speaking ROS 2 Humble to the laptop stack.**

[Source code](https://github.com/BN-Nasser/Autonomous-Delivery-Robot) ·
[Full documentation](https://github.com/BN-Nasser/Autonomous-Delivery-Robot#readme) ·
[Main stack image](https://hub.docker.com/r/bnnasser/delivery-bot)

</div>

## Quick start

Run this image on the Raspberry Pi through the project launcher, and run the laptop stack from [`bnnasser/delivery-bot`](https://hub.docker.com/r/bnnasser/delivery-bot) on your computer. Clone the repository on both machines:

```bash
git clone https://github.com/BN-Nasser/Autonomous-Delivery-Robot.git
cd Autonomous-Delivery-Robot
```

On the Raspberry Pi:

```bash
./docker-real --pi
```

On the laptop:

```bash
./docker-real --gui   # bridge, dashboard, chatbot, Nav2 and RViz
./docker-real down    # stop the laptop stack
```

No Docker on the machine yet? `./install.sh` asks you to choose **Docker or Conda first**; on the Docker path it installs Docker Engine and the Compose plugin for you when they are missing (Ubuntu/Debian, official Docker apt repository, asks before `sudo`), pulls the published images from Docker Hub, and starts the stack in the same run.

The Pi and the laptop must be on the same network and subnet. ROS 2 discovery uses UDP multicast, so the router and the laptop firewall must allow UDP multicast and UDP ports 7400–7500.

## Pull the image directly

```bash
docker pull bnnasser/delivery-bot-robot:latest
docker pull bnnasser/delivery-bot-robot:1.0.0
```

Pulling alone does not start the drivers — use `./docker-real --pi` from the repository so the container gets the device access and networking the hardware needs.

## Tags

| Tag | What it is | Architectures |
| --- | --- | --- |
| `1.0.0` | Current fixed release of the robot drivers | `linux/amd64`, `linux/arm64` |
| `latest` | Newest successful release | `linux/amd64`, `linux/arm64` |
| `robot` | Alias that moves with `latest` | `linux/amd64`, `linux/arm64` |
| `<commit-sha>` | Exact build from one source commit | `linux/amd64`, `linux/arm64` |

The `linux/arm64` build is the one that runs on the Raspberry Pi; the `linux/amd64` build lets you smoke-test the same drivers on a laptop. Version tags are fixed once published; `latest` and `robot` move to the newest successful release. Pin a release with:

```bash
DELIVERYBOT_VERSION=1.0.0 ./docker-real --pi
```

## What is inside

- **ROS 2 Humble** robot bringup (`andino_bringup`) for the delivery robot base.
- **Hardware interfaces** for the motor board, lidar, camera and IMU, with `robot_state_publisher`, IMU filtering and EKF localization.
- **Health-checked container**: the Compose service reports healthy only when the robot nodes are actually up.
- Built for both `linux/arm64` (Raspberry Pi) and `linux/amd64` (laptop smoke tests) from one multi-architecture manifest.

## Honest limits

CI verifies both architectures build, the launch file loads, the container becomes healthy with no hardware attached, and the published image is pulled back from Docker Hub with both architectures verified in the manifest. CI cannot verify a physical Raspberry Pi, the motor board, lidar, camera, serial wiring, or your real network — those still need a check on the robot itself.

## Source and license

- Source: https://github.com/BN-Nasser/Autonomous-Delivery-Robot
- Main stack image: https://hub.docker.com/r/bnnasser/delivery-bot
- License: MIT (see the repository `LICENSE` file)
