# Autonomous Delivery Robot System

<div align="center">
  <img src="https://img.shields.io/badge/ROS2-Humble-22314E?style=for-the-badge&logo=ros&logoColor=white" />
  <img src="https://img.shields.io/badge/Gazebo-Fortress_(Ignition_6)-FF6F00?style=for-the-badge&logo=gazebo&logoColor=white" />
  <img src="https://img.shields.io/badge/RViz2-22314E?style=for-the-badge&logo=ros&logoColor=white" />
  <img src="https://img.shields.io/badge/Android-Native-3DDC84?style=for-the-badge&logo=android&logoColor=white" />
  <img src="https://img.shields.io/badge/AI-YOLOv8-00FFFF?style=for-the-badge&logo=yolo&logoColor=black" />
  <img src="https://img.shields.io/badge/Python-3.10-3776AB?style=for-the-badge&logo=python&logoColor=white" />
  <img src="https://img.shields.io/badge/License-MIT-yellow?style=for-the-badge" />
  <a href="https://drive.google.com/drive/folders/1C4TrJgiFnbu7Z-GOPsxLilURMZpIFJ6u?usp=sharing">
    <img src="https://img.shields.io/badge/SolidWorks-CAD_Files-DA291C?style=for-the-badge&logo=dassaultsystemes&logoColor=white" alt="SolidWorks CAD Files" />
  </a>
</div>

<br />

> **A state-of-the-art indoor delivery solution integrating autonomous mobile robotics, advanced AI perception, and a seamless mobile user experience.**

<p align="center">
  <a href="https://lnkd.in/p/ejVc_kCz">
    <img src="docs/demo.gif" alt="Autonomous Delivery Robot - mechanical design preview" width="640">
  </a>
  <br>
  <sub>Mechanical design preview (SolidWorks). Click the animation to watch the full demo on LinkedIn.</sub>
</p>

## Start in one command

<div align="center">
  <a href="https://hub.docker.com/r/bnnasser/delivery-bot"><img src="https://img.shields.io/badge/Docker_Hub-bnnasser%2Fdelivery--bot-2496ED?style=for-the-badge&logo=docker&logoColor=white" alt="Docker Hub" /></a>
  <a href="https://github.com/BN-Nasser/Autonomous-Delivery-Robot/actions/workflows/install-check.yml"><img src="https://github.com/BN-Nasser/Autonomous-Delivery-Robot/actions/workflows/install-check.yml/badge.svg" alt="Install checks" /></a>
  <a href="https://github.com/BN-Nasser/Autonomous-Delivery-Robot/actions/workflows/docker-publish.yml"><img src="https://github.com/BN-Nasser/Autonomous-Delivery-Robot/actions/workflows/docker-publish.yml/badge.svg" alt="Docker images" /></a>
</div>

Clone the project and run one command. **You choose first**: Docker or Conda?
Docker works on any system, including Ubuntu 22.04. Only if you pick Conda
does the installer check your Ubuntu version.

Follow these steps in order. Nothing else is needed to start.

**Step 1 — Download the project**

```bash
git clone https://github.com/BN-Nasser/Autonomous-Delivery-Robot.git ws
```

**Step 2 — Enter the project folder**

```bash
cd ws
```

**Step 3 — Run the installer**

```bash
./install.sh
```

**Step 4 — Choose how to install**

The installer asks you first: **[1] Docker** or **[2] Conda**.

- **Docker** works on any Ubuntu. If Docker is missing, the installer installs it for you, then downloads the ready images. Conda is not downloaded.
- **Conda** needs Ubuntu 22.04. It installs ROS 2 Humble, Miniconda if missing, and every library. On another Ubuntu version it sends you to Docker instead, without downloading Conda.

**Step 5 — Start simulation** *(Gazebo Fortress + RViz)*

```bash
./docker-sim --gui
```

With Conda instead of Docker:

```bash
./sim
```

**Step 6 — Or start the real robot** *(laptop: Nav2 + RViz)*

```bash
./docker-real --gui
```

With Conda instead of Docker:

```bash
./real
```

**Step 7 — On the Raspberry Pi only**

```bash
./docker-real --pi
```

This starts the robot drivers: motors, lidar, camera and IMU.

**Step 8 — Stop**

```bash
./docker-sim down
./docker-real down
```

Use the first line after simulation, the second after the real robot.

### Optional commands

No questions — go straight to one path:

```bash
./install.sh --docker-sim
./install.sh --docker-real
./install.sh --native
```

Simulation without windows:

```bash
./docker-sim --headless
```

Pin release **1.0.0** instead of the newest:

```bash
DELIVERYBOT_VERSION=1.0.0 ./docker-sim --gui
DELIVERYBOT_VERSION=1.0.0 ./docker-real --gui
DELIVERYBOT_VERSION=1.0.0 ./docker-real --pi
```

GPU image: `DELIVERYBOT_GPU_TAG=1.0.0-gpu`.

| You choose | What happens | Then run |
| :--- | :--- | :--- |
| **Docker** (any Ubuntu, including 22.04) | You pick simulation or real robot next. **Conda is not downloaded** and Humble is not installed on your system. **No Docker yet? The installer installs Docker Engine and the Compose plugin for you** (official Docker apt repository on Ubuntu/Debian, asks before sudo), starts it, then pulls the published images from Docker Hub and starts the stack in the same run | `./docker-sim --gui` for Gazebo + RViz, `./docker-sim down` to stop. Real robot: laptop `./docker-real --gui`, Pi `./docker-real --pi` |
| **Conda on Ubuntu 22.04** (the ROS 2 Humble release) | Native install: Humble if missing, Miniconda if conda is missing, the `delivery-bot` conda environment with every library, models, and the workspace build | `./sim` for simulation, `./real` for the real robot |
| **Conda on any other Ubuntu / Linux** | The installer tells you the native install needs Ubuntu 22.04 and takes you to Docker instead, **without downloading Conda** | Same as the Docker row above |

Prefer no questions? `./install.sh --docker-sim`, `./install.sh --docker-real`,
or `./install.sh --native` go straight to that path.

```mermaid
flowchart TD
    A["./install.sh"] --> B{"You choose first:<br/>Docker or Conda?"}
    B -->|"Docker (any Ubuntu)"| D["Simulation or real robot?<br/>Install Docker if missing,<br/>pull bnnasser/delivery-bot<br/>(no Conda download)"]
    B -->|"Conda"| C{"Ubuntu 22.04?"}
    C -->|"yes"| N["Native: ROS 2 Humble + Conda<br/>environment delivery-bot + all libraries"]
    C -->|"no"| D
    N --> E["./sim — Gazebo Fortress + RViz"]
    N --> F["./real — RViz + Nav2"]
    D --> G["./docker-sim --gui — Gazebo Fortress + RViz"]
    D --> H["./docker-real --gui — RViz + Nav2<br/>Pi: ./docker-real --pi"]
```

Published images on Docker Hub (built and smoke-tested by GitHub Actions
before every push). The current release is **1.0.0** (the single source of
truth is the [`VERSION`](VERSION) file). Every release gets its own fixed
version tag (`1.0.0`), plus the moving `1.0`, `1` and `latest` tags —
the same scheme as the Docker official images. `latest` always points at
the newest successful release; older version tags stay available unchanged.

| Image | For | Architectures |
| :--- | :--- | :--- |
| [`bnnasser/delivery-bot:1.0.0`](https://hub.docker.com/r/bnnasser/delivery-bot) (also `:1.0`, `:1`, `:latest`) | Simulation and the real-robot laptop stack: bridge, dashboard, chatbot, Nav2, RViz, Gazebo Fortress | linux/amd64 |
| [`bnnasser/delivery-bot:1.0.0-gpu`](https://hub.docker.com/r/bnnasser/delivery-bot) (also `:gpu`) | Same stack with the chatbot built for CUDA (NVIDIA host) | linux/amd64 |
| [`bnnasser/delivery-bot-robot:1.0.0`](https://hub.docker.com/r/bnnasser/delivery-bot-robot) (also `:1.0`, `:1`, `:latest`) | Raspberry Pi robot drivers: motors, lidar, camera, IMU | linux/amd64, linux/arm64 |

Compose uses `latest` by default. To pin a release instead:

```bash
DELIVERYBOT_VERSION=1.0.0 ./docker-sim --gui
DELIVERYBOT_VERSION=1.0.0 ./docker-real --gui
DELIVERYBOT_VERSION=1.0.0 ./docker-real --pi
# GPU Compose override: DELIVERYBOT_GPU_TAG=1.0.0-gpu
```

To publish a new release, bump `VERSION` to a higher semantic version
(for example `1.0.1`) and push to `main`. The publish workflow reads
`VERSION`, refuses a lower version or reusing an already-published version
for different content, smoke-tests every image, then pushes the new version
tags and moves `1.0`, `1`, `latest` (and `gpu`) to them.

**Success checklist**

- [ ] `./install.sh` finished and printed what to run next
- [ ] Dashboard opens at `http://localhost:8502`
- [ ] Phone bridge answers at `ws://<your-machine-ip>:9090`
- [ ] Simulation: Gazebo Fortress and RViz windows open (`./sim` or `./docker-sim --gui`)
- [ ] Real robot: RViz shows the robot and the HTI map (`./real` or `./docker-real --gui`)

---

## Table of Contents

- [Start in one command](#start-in-one-command)
- [Overview](#overview)
- [SolidWorks CAD Files](#solidworks-cad-files)
- [Key Features](#key-features)
- [System Architecture](#system-architecture)
- [AI Chatbot Assistant (Rafiq)](#ai-chatbot-assistant-rafiq)
- [Live Dashboard](#live-dashboard)
- [Getting Started](#getting-started)
- [Usage Guide](#usage-guide)
- [Repository Structure](#repository-structure)
- [Technical Details](#technical-details)
- [Troubleshooting](#troubleshooting)
- [Future Improvements](#future-improvements)
- [Contributors](#contributors)
- [Acknowledgments](#acknowledgments)
- [License](#license)

---

## Overview

The **Autonomous Delivery Robot System** is a sophisticated mechatronics project designed to automate indoor logistics (labs, offices, cafeterias). Built upon the **Andino** robot platform and powered by **ROS 2 Humble**, this system features a fully autonomous navigation stack, a dedicated **Android mobile application** for control and ordering, and an intelligent **AI interaction layer** that uses Computer Vision to verify recipients and confirm successful deliveries via natural hand gestures.

Watch the full project demo on [LinkedIn](https://lnkd.in/p/ejVc_kCz).

---

## SolidWorks CAD Files

<div align="center">
  <a href="https://drive.google.com/drive/folders/1C4TrJgiFnbu7Z-GOPsxLilURMZpIFJ6u?usp=sharing">
    <img src="https://img.shields.io/badge/SolidWorks-CAD_Files_(Google_Drive)-DA291C?style=for-the-badge&logo=dassaultsystemes&logoColor=white" alt="SolidWorks CAD Files - Google Drive" />
  </a>
  <br />
  <sub>The complete mechanical design of the robot in native SolidWorks format. No sign-in needed: anyone with the link can view and download it.</sub>
</div>

The full **SolidWorks version of the robot** - the mechanical design previewed in the animation above - is hosted on Google Drive as a single ZIP archive (~52 MB):

*   **Native SolidWorks models**: the complete mechanical design of the robot, ready to open, inspect, and edit in SolidWorks.
*   **Design reference**: study the physical structure that the ROS 2 software stack and the `andino_description` model were built around.
*   **Build your own**: adapt the models for 3D printing, laser cutting, or machining a replica of the robot.

**[Open the SolidWorks CAD files on Google Drive](https://drive.google.com/drive/folders/1C4TrJgiFnbu7Z-GOPsxLilURMZpIFJ6u?usp=sharing)**

---

## Key Features

### Smart Mobile App Integration
A native Android application serves as the command center for the robot:
*   **Order Creation**: Intuitive UI to select destinations (Lobby, Lab, Library, Cafeteria).
*   **Manual Control**: Virtual joystick for teleoperation with adjustable speed.
*   **Live Dashboard**: Real-time status updates, order history, and connection health.
*   **Live Streaming**: View the robot's camera feed directly on the phone.
*   **AI Chatbot**: Built-in assistant to answer questions about the robot's capabilities.

### Intelligent Perception & Interaction
The robot goes beyond simple navigation with advanced AI modules:
*   **Gesture Recognition (YOLO)**: Fine-tuned YOLO model detects a **"Thumbs Up" (Like)** gesture to confirm order receipt, triggering the robot's automatic return to home.
*   **Secure Verification (QR)**: The specific recipient is verified by scanning a dynamic **QR Code** generated by the mobile app upon arrival.
*   **Obstacle Avoidance**: Fuses data from **Lidar** and **Ultrasonic sensors** to navigate safely around static and dynamic obstacles.

### Autonomous Operations
*   **Nav2 Navigation**: Uses SLAM for mapping and the ROS 2 Navigation Stack for path planning and localization.
*   **Auto-Return**: Automatically returns to the home position after delivery confirmation (autonomous self-docking is planned, see Future Improvements).

---

## System Architecture

The project is divided into three main layers:

### 1. Robot Layer (ROS 2)
*   **`andino_gz`**: High-fidelity simulation in Gazebo.
*   **`andino_description`**: This package acts as the robot's **"Digital Anatomy"**. It explains the physical structure to the software so the robot understands its own body.
    *   **The Parts (Links)**: It lists every physical piece, like the chassis (body), left wheel, right wheel, and camera.
    *   **The Movement (Joints)**: It defines how these parts connect and move. For example, it specifies that the "Wheels" can spin around an axle, but the "Camera" is stuck firmly to the chassis.
    *   **The Logic (Transforms)**: This allows the robot to know math like: *"If my camera sees a door 1 meter away, and my camera is 10cm in front of my wheels, then my wheels are 1.1 meters away from the door."* Without this, autonomous navigation is impossible.
*   **`andino_navigation` / `andino_slam`**: Nav2 parameters, behavior trees, SLAM, and maps.
*   **`andino_bringup` / `andino_base` / `andino_control` / `andino_firmware`**: robot drivers, base control, and hardware interfaces.
*   **`deliverybot_bringup`**: Launch files to start the entire stack.

#### Andino Package Architecture

<p align="center">
  <img src="docs/assets/andino-architecture.svg" alt="Andino robot stack architecture diagram" width="760">
</p>

### 2. AI & Application Layer (`src/App/`)
*   **`yolo_like_detector`**: Python node running the specific gesture recognition model.
*   **`qr_verification`**: Handles camera input for QR decoding and validation.
*   **`map_info`**: Manages map metadata for the application.

### 3. User Interface Layer (Android)
*   **`DeliveryBotApp`**: Communicates with ROS 2 via `rosbridge_suite` (WebSocket).
*   **Features**: WebSocket client (`ws://<ROBOT_IP>:9090`), MJPEG stream viewer, and chat interface.

---

## AI Chatbot Assistant (Rafiq)

The robot features a sophisticated **AI-powered conversational assistant** named **Rafiq (رفيق)** that provides natural language interaction in both **Arabic and English**. This is not a simple scripted chatbot—it's a fully integrated AI system with voice capabilities and real-world robot control.

### Core AI Components

| Component | Technology | Description |
| :--- | :--- | :--- |
| **LLM Brain** | `llama_ros` + [llama.cpp](https://github.com/ggerganov/llama.cpp) | Runs quantized GGUF language models locally for intelligent responses |
| **Speech-to-Text** | `whisper_ros` + [whisper.cpp](https://github.com/ggerganov/whisper.cpp) | Offline speech recognition with Silero VAD (Voice Activity Detection) |
| **Text-to-Speech** | `piper_ros` + [Piper](https://github.com/rhasspy/piper) | High-quality offline voice synthesis |
| **State Machine** | `yasmin` | Controls chatbot conversation flow and multi-step interactions |
| **Chat Bridge** | `chat_bridge.py` | Central ROS 2 node connecting mobile app ↔ AI ↔ Robot commands |

### Architecture Diagram

<p align="center">
  <img src="docs/assets/chatbot-architecture.svg" alt="Rafiq chatbot system architecture diagram" width="760">
</p>

### Key Capabilities

*   **<img src="docs/assets/icons/globe.svg" alt="globe icon" width="18" height="18" valign="middle" /> Bilingual Support**: Responds in Arabic with English translation (format: `عربي ||| English`).
*   **<img src="docs/assets/icons/map-pin.svg" alt="map pin icon" width="18" height="18" valign="middle" /> Navigation Commands**: Understands "Go to Kitchen" → `[COMMAND: Kitchen]` → Robot moves.
*   **<img src="docs/assets/icons/gamepad.svg" alt="gamepad icon" width="18" height="18" valign="middle" /> Motion Control**: Commands like "Move forward" → `[ACTION: FORWARD]` with LIDAR safety checks.
*   **<img src="docs/assets/icons/chart-bar.svg" alt="bar chart icon" width="18" height="18" valign="middle" /> Analytics Queries**: "How many deliveries today?" → Reads CSV logs and provides statistics.
*   **<img src="docs/assets/icons/eye.svg" alt="eye icon" width="18" height="18" valign="middle" /> Vision Awareness**: Integrates YOLO detections to answer "What do you see?".
*   **<img src="docs/assets/icons/camera.svg" alt="camera icon" width="18" height="18" valign="middle" /> Camera Snapshots**: Can send live camera images to the mobile app on request.
*   **<img src="docs/assets/icons/smile.svg" alt="smile icon" width="18" height="18" valign="middle" /> Personality**: Built-in jokes, playful responses, and a friendly robot persona.

### ROS 2 Topics

| Topic | Type | Direction | Description |
| :--- | :--- | :--- | :--- |
| `/app/chat/request` | `std_msgs/String` | Subscribe | User messages from mobile app |
| `/app/chat/response` | `std_msgs/String` | Publish | AI responses (JSON: text + voice) |
| `/llama/generate_response` | Action | Client | Sends prompts to LLM |
| `/say` | Action | Client | Text-to-Speech output |
| `/app/goal_name` | `std_msgs/String` | Publish | Navigation commands |
| `/cmd_vel` | `geometry_msgs/Twist` | Publish | Direct motion control |

### Model Setup

The chatbot launch file selects these models and repositories:

- **LLM:** `Qwen/Qwen2.5-Coder-3B-Instruct-GGUF`, file `qwen2.5-coder-3b-instruct-q4_k_m.gguf`.
- **Whisper:** `ggerganov/whisper.cpp`, file `ggml-small.bin`, configured for Arabic transcription.
- **Piper voice:** `rhasspy/piper-voices`, voice `en/en_US/lessac/medium/en_US-lessac-medium.onnx` with matching `en/en_US/lessac/medium/en_US-lessac-medium.onnx.json` configuration.

The launch files use Hugging Face repository names and filenames; they download or resolve the model files through the ROS packages rather than defining a repository-local model directory. The `chat_bridge.py` bridge does not specify model paths.

---

## Live Dashboard

A real-time **analytics dashboard** built with **Streamlit** that automatically synchronizes with the robot and provides comprehensive monitoring of all delivery operations.

### Dashboard Features

*   **<img src="docs/assets/icons/sync.svg" alt="sync icon" width="18" height="18" valign="middle" /> Auto-Sync**: Dashboard automatically refreshes every 5 seconds to stay synchronized with live robot data.
*   **<img src="docs/assets/icons/package.svg" alt="package icon" width="18" height="18" valign="middle" /> KPI Metrics**: Total orders, success rate, top destination, average trip duration.
*   **<img src="docs/assets/icons/chart-line.svg" alt="line chart icon" width="18" height="18" valign="middle" /> Interactive Charts**: Orders over time, status distribution (pie chart), hourly volume analysis.
*   **<img src="docs/assets/icons/list.svg" alt="list icon" width="18" height="18" valign="middle" /> Activity Log**: Recent deliveries with status highlighting.
*   **<img src="docs/assets/icons/calendar.svg" alt="calendar icon" width="18" height="18" valign="middle" /> Custom Date Range**: Filter data by Today, Last Week, Last Month, Last Year, or **any custom date range**.
*   **<img src="docs/assets/icons/download.svg" alt="download icon" width="18" height="18" valign="middle" /> Export Options**: 
    - **CSV Download**: Export filtered data for any selected time period.
    - **PDF Reports**: Generate professional PDF reports with charts for any custom date range.

### Technology Stack

| Package | Version | Purpose |
| :--- | :--- | :--- |
| `streamlit` | 1.65.0 | Web dashboard framework |
| `pandas` | 2.3.3 | Data manipulation and analysis |
| `plotly` | 7.2.0 | Interactive charts and graphs |
| `matplotlib` | 3.10.7 | Static chart generation for PDF |
| `fpdf` | 1.7.2 | PDF report generation |
| `jinja2` | 3.1.6 | Template rendering |

### Dashboard Layout

The dashboard displays:
- **Header**: Robot logo and title "Autonomous Delivery Dashboard"
- **Sidebar**: Time period filters (Today, Last Week, Last Month, Custom Range)
- **Main Panel**: 4 KPI cards → Time series chart → Pie chart → Busy hours analysis → Data table

---

## Getting Started

There are two ways to run the robot software on your laptop. Pick one.

| | Docker | Without Docker |
| :--- | :--- | :--- |
| Works on | Linux (host networking); Docker is installed for you on Ubuntu/Debian | Ubuntu 22.04 only |
| You need | Nothing on Ubuntu/Debian (the installer adds Docker); Docker + Compose on other Linux | Nothing else, the installer adds ROS 2 Humble and Conda |
| Good for | Everything, including Gazebo and RViz through X11 (`--gui`) | Everything, with Gazebo and RViz drawn directly on your screen |

The Android app connects to `ws://<your-laptop-ip>:9090` and the dashboard is at `http://<your-laptop-ip>:8502`.

### Install with Docker

Everything runs inside one image, so nothing on your machine can clash with it. Compose uses host networking so ROS 2 discovery and the phone connection just work, which means this path is for Linux hosts. On macOS or Windows, use an Ubuntu 22.04 machine or VM.

You do not need Docker first: if Docker, the Compose plugin, or a running
daemon is missing, the installer sets it up for you on Ubuntu/Debian from
Docker's official apt repository (it asks before using sudo), starts the
service, adds you to the `docker` group, verifies everything, and continues
to pull and start the stack in the same run - no log-out-and-retry needed
(the group applies from your next log-in; the first run uses `sudo docker`).
On other Linux distributions it stops with the official install steps for
your system (<https://docs.docker.com/engine/install/>).

```bash
git clone https://github.com/BN-Nasser/Autonomous-Delivery-Robot.git ws
cd ws
./install.sh --docker-sim
```

Plain `./install.sh` asks you to choose Docker or Conda first, then
simulation or real robot; `--docker-sim` above skips the questions. The images are pulled from Docker Hub
(`bnnasser/delivery-bot`), so nothing is built on your machine and Conda is
not downloaded. Everything starts as three services: `bridge` (the phone
connection and the robot-side nodes), `dashboard` (the order dashboard on
port 8502) and `chat` (the chatbot). They share one network and one order
log, so nothing else needs setting up. The chatbot models download once
(about 2.7 GB, kept in a Docker volume) on first start, or ahead of time
with `docker compose -f docker-compose.simulation.yml --profile setup run --rm models`.
Watch the output with `docker compose -f docker-compose.simulation.yml logs -f`.
Stop everything with:

```bash
cd ws
./docker-sim down
```

There is one Compose file per mode, both pulling the published images:
`docker-compose.simulation.yml` (simulation) and `docker-compose.robot.yml`
(real robot + Raspberry Pi). The combined `docker-compose.yml` is the
developer build path: `DELIVERYBOT_BUILD=1 ./docker-sim` builds from source
instead of pulling.

RViz and Gazebo need a screen. They are not part of the default start, but they are there as optional services on a Linux desktop:

```bash
xhost +local:root
./docker-sim --gui     # Gazebo Fortress office world, Nav2 and RViz
./docker-real --gui    # RViz with the robot view (real robot mode)
```

If the picture is garbled or the window does not open, add `LIBGL_ALWAYS_SOFTWARE=1` to a `.env` file in the repository root, next to the Compose files. On a machine without a screen (a server, an SSH session) these two services cannot show anything.

### Real robot or simulation: four commands

Two modes, each with a Docker command and a native command. The app (phone bridge), the dashboard and the chatbot run in both modes.

| | Real robot | Simulation |
|---|---|---|
| **Docker** (nodes, app, chat in containers) | `./docker-real` | `./docker-sim` |
| **Native** (everything on the laptop, no Docker) | `./real` | `./sim` |
| Raspberry Pi | `./docker-real --pi` or `ros2 launch andino_bringup andino_robot.launch.py` | not used |
| RViz / Gazebo | RViz only, never Gazebo | Gazebo + RViz (`andino_gz`) |

**Native, piece by piece.** Every native command loads the same conda environment `delivery-bot` (through `scripts/env.sh`), so you never activate anything by hand. Run the pieces in separate terminals, or use `./real` / `./sim` to start them all in one terminal.

| Piece | Real robot | Simulation |
|---|---|---|
| Robot side on the laptop | `./real --stack-only` (RViz + Nav2 with the HTI map) | `./sim --stack-only` (Gazebo + Nav2 + RViz, `andino_gz`) |
| App (phone bridge + dashboard) | `./app` | `./app` |
| Chatbot | `./chat` | `./chat` |
| All of it, one terminal, one Ctrl+C | `./real` | `./sim` |

`./real --gui-only` starts just RViz (no Nav2). Docker `./docker-real` also runs Nav2 in a container; `./docker-real --gui` adds RViz.

**Recommended: Docker for the nodes, RViz and Gazebo on your laptop.** The windows draw best directly on your laptop (full GPU, no X11 forwarding, no `xhost`). So run the Docker command, then open only the windows on the host:

```bash
./docker-real            # then, in a second terminal:  ./real --gui-only    (RViz)
./docker-sim             # then, in a second terminal:  ./sim --gui-only     (Gazebo + RViz)
```

This needs `./install.sh` once (it installs ROS 2 and Gazebo for the windows). The containers and your laptop find each other over DDS (UDP only, host networking). If you do not want ROS on the laptop, add `--gui`: `./docker-real --gui` or `./docker-sim --gui` also run the windows in Docker and draw on your screen through X11 (`xhost +local:root`).

`./docker-real down` and `./docker-sim down` stop everything of a mode. The scripts pull the published images and use the per-mode Compose files (`docker-compose.simulation.yml`, `docker-compose.robot.yml`); with `DELIVERYBOT_BUILD=1` they build from source through the combined `docker-compose.yml` profiles instead.

### Real robot or simulation without Docker

The same two modes, one command each, after `./install.sh`. App (phone bridge, dashboard) and chatbot run in both.

| | Real robot | Simulation |
|---|---|---|
| Raspberry Pi | `ros2 launch andino_bringup andino_robot.launch.py` (only this) | not used |
| Laptop command | `./real` | `./sim` |
| Starts on the laptop | RViz, `./app`, `./chat` | Gazebo + RViz from `andino_gz` (Nav2, office world), `./app`, `./chat` |
| Gazebo | not started | started |

`./real` can start the Pi's drivers for you over SSH: `PI_HOST=pi@<pi-ip> ./real` (needs SSH key login and the workspace built in `~/ws` on the Pi). Without `PI_HOST`, start the drivers on the Pi yourself first. `./real --gui-only` and `./sim --gui-only` start only the windows and leave app and chat to Docker. Press Ctrl+C once to stop everything the command started. Logs: `~/.ros/mode-*.log`. Everything under "Real robot" in the Docker section below about network and firewall applies here as well.

### Real robot or simulation with Docker

There are two modes. The app (phone bridge, QR, like detector, order logger), the dashboard and the chatbot run in both.

| | Real robot | Simulation |
|---|---|---|
| Raspberry Pi | `andino_bringup` only (motors, lidar, camera, IMU) | not used |
| Laptop | stack + RViz | stack + `andino_gz` with Gazebo and its own RViz |
| Gazebo | not started | started |
| Laptop command | `./docker-real --gui` | `./docker-sim --gui` |

**Real robot.**
1. Put the Pi and the laptop on the same network (same router, same subnet). Wi-Fi with client isolation turned on will block them from seeing each other.
2. Use the same `ROS_DOMAIN_ID` on both. The default is 0. To change it on the laptop, put `ROS_DOMAIN_ID=7` in a `.env` file in the repository root, next to the Compose files, and set the same value on the Pi.
3. On the Pi, start the drivers. Either natively (`cd ws && ros2 launch andino_bringup andino_robot.launch.py`), or from this repository with Docker (the published `bnnasser/delivery-bot-robot` image, linux/arm64 on the Pi, is pulled from Docker Hub - nothing is built on the Pi):
   ```bash
   ./docker-real --pi
   ```
4. On the laptop: `xhost +local:root` once, then `./docker-real --gui`. This starts the bridge, the dashboard, the chatbot, Nav2 and RViz. No Gazebo.
5. Every container here talks DDS over UDP only (`docker/fastdds-udp.xml`, set through `FASTRTPS_DEFAULT_PROFILES_FILE`), the same way a Pi on another machine does. Containers on the laptop, RViz and the Pi therefore all see each other. ROS 2 finds the Pi by multicast, so the router and the laptop firewall must allow UDP multicast and UDP ports 7400 to 7500. On Ubuntu with ufw: `sudo ufw allow from 192.168.0.0/16` (use your own subnet).

If the laptop does not see the Pi: run `ros2 node list` on the Pi and then in a container with `docker compose exec bridge /usr/local/bin/entrypoint.sh ros2 node list`; compare `ROS_DOMAIN_ID` on both; check the firewall; try a wired connection.

**Simulation.** On the laptop: `xhost +local:root` once, then `./docker-sim --gui`. This starts the stack and `andino_gz` (Gazebo Fortress, Nav2 and RViz in one launch, office world). Nothing runs on the Pi. Without a screen, `./docker-sim --headless` starts the stack only.

Stop everything of a mode with `./docker-real down` or `./docker-sim down`.

The Docker tests on GitHub check that a second container on the same host (default settings) finds the stack's nodes and exchanges messages with it, that the Pi container's nodes are visible to the laptop stack, and that RViz and Gazebo start from these services on a virtual screen. They cannot check a real network, the Pi, the motors, the camera or a real screen.

**Using an NVIDIA GPU with Docker.** The default image runs the chatbot on the CPU. For a GPU you need the NVIDIA driver and the [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html) on the host. Then use the GPU file in place of the plain commands:

```bash
docker compose -f docker-compose.simulation.yml -f docker-compose.gpu.yml --profile gui up -d
```

That pulls `bnnasser/delivery-bot:gpu`. Add `--build` to build the GPU image
from source instead.

### Versions and ports

- **Every Python package is pinned, in two files only.** `requirements.txt` is the whole main stack in one file: the direct packages, the ROS build tools, and every transitive package they pull in, each with its exact `==` version, so pip cannot pick another version. To update: change a direct version, then run the `uv pip compile` command written at the top of `requirements.txt` and keep the versions it returns. The optional `--with-xtts` voice is the second file, `requirements-xtts.txt`, pinned the same way but installed into its own conda environment (`delivery-bot-xtts`): on Python 3.10 the TTS package requires older numpy/pandas than the main stack, so one file and one environment would always conflict. `environment.yml` pins the interpreter exactly too (Python 3.10.22, pip 26.2.1). PyQt5 (the Yasmin editor GUI only) is x86_64-only, because it publishes no Linux arm64 wheel; on arm64 everything else installs and only that editor GUI is unavailable.
- **Ports.** Defaults: 9090 (phone bridge, `ROSBRIDGE_PORT`), 8080 (video, `WEB_VIDEO_PORT`), 8502 (dashboard, `DASHBOARD_PORT`), 8503 (second dashboard window opened by `app.launch.py`, `LAUNCH_DASHBOARD_PORT`), 8070 (map, `MAP_HTTP_PORT`). `./app` takes the ports it needs: if another program already holds the rosbridge port (9090) or the video port (8080), `./app` stops it, prints its pid and command, and then uses the port. To keep that program running, start `./app` on other ports, for example `ROSBRIDGE_PORT=9091 ./app`.

### Install without Docker

This path needs **Ubuntu 22.04**. The project is built on ROS 2 Humble, and Humble only supports Ubuntu 22.04. `./install.sh` asks Docker or Conda first; if you pick Conda on any other system it does not download Conda and does not try to install Humble: it takes you to the Docker path above instead. Force the native path with `./install.sh --native` (unsupported systems also need `--force-os`).

```bash
git clone https://github.com/BN-Nasser/Autonomous-Delivery-Robot.git ws
cd ws
./install.sh
```

That is the whole setup. In order, the script:

1. Asks Docker or Conda first; for Conda, checks that you are on Ubuntu 22.04.
2. Installs ROS 2 Humble from the official ROS apt repository, unless `/opt/ros/humble` is already there (then it moves on).
3. Installs the system packages and ROS dependencies (`rosdep`).
4. Installs Miniconda if you do not have conda (an existing conda is reused), then creates a conda environment called `delivery-bot` with Python 3.10, the same version ROS 2 Humble uses. Every Python package goes into that environment. Nothing goes into your system Python or `~/.local`, and anything already installed there is ignored, so old or conflicting versions cannot break the project. Your own conda settings are not changed.
5. Looks for an NVIDIA GPU. If there is one, it installs the CUDA Toolkit when missing and builds the chatbot with CUDA, so it runs on the GPU. With no NVIDIA GPU it builds for the CPU. It prints which mode it picked.
6. Installs the ONNX Runtime headers the chatbot's voice needs.
7. Downloads the chatbot models (Qwen2.5-Coder-3B ~2.1 GB, Whisper small ~0.5 GB, Piper voice ~63 MB) into the Hugging Face cache.
8. Builds the workspace with `colcon`.
9. Adds a short block to `~/.bashrc` (see below) and runs a self-check.

You will be asked for your `sudo` password. Run it again any time: finished steps are skipped, and a changed `requirements.txt` is picked up.

When it finishes, open a new terminal and start the robot software:

```bash
cd ws
./app
```

In a second terminal, for the chatbot:

```bash
cd ws
./chat
```

`./app` and `./chat` always use the `delivery-bot` environment, so you never need to activate anything by hand.

**What goes into `~/.bashrc`.** The installer adds one block between the markers `# >>> delivery-bot >>>` and `# <<< delivery-bot <<<`. It sources ROS 2 Humble, puts the `delivery-bot` environment on your PATH and sources this workspace's `install/setup.bash`, so commands like `ros2 launch andino_gz ...` work in any new terminal. Running the installer again never duplicates the block. To take it out:

```bash
cd ws
./install.sh --remove-bashrc
```

| Option | What it does |
| :--- | :--- |
| `--docker-sim` | Docker simulation (pulls the published images, no Conda) |
| `--docker-real` | Docker real-robot stack (pulls the published images, no Conda) |
| `--native` | Force the native Ubuntu 22.04 install |
| `--no-build` | Install dependencies and models, skip `colcon build` |
| `--skip-models` | Skip the model download (the first `./chat` start will fetch them) |
| `--with-xtts` | Also install the optional Coqui XTTS voice (pulls torch) |
| `--check` | Only verify an existing install (installs nothing) |
| `--build-only` | Only run `colcon build` |
| `--no-bashrc` | Leave `~/.bashrc` alone |
| `--remove-bashrc` | Remove the block the installer added |

**What actually uses the GPU.** The CUDA Toolkit is needed only to compile two parts of the chatbot, and only on a machine with an NVIDIA GPU:

| Part | Uses CUDA? |
| :--- | :--- |
| `llama_cpp_vendor` (the language model, set to offload 33 layers) | Yes, when built with CUDA |
| `whisper_cpp_vendor` (speech to text) | Yes, when built with CUDA |
| Piper voice, `yolo_like_detector` (ONNX Runtime CPU package), dashboard, mobile bridge, navigation | No, CPU only |
| Coqui XTTS voice (optional, `--with-xtts`) | Brings its own torch, no system toolkit needed |

Nothing else in the project needs the toolkit. With no NVIDIA GPU, everything runs on the CPU and no toolkit is installed. If the driver or toolkit is already there, the installer prints that and skips it, and it never installs or changes the NVIDIA driver. At the end it reports which mode the chatbot was built in and which device it will use.

To force the GPU mode either way, set `DELIVERYBOT_CUDA`, for example `DELIVERYBOT_CUDA=OFF ./install.sh` to build for CPU on a machine that has a GPU. The CUDA Toolkit install adds only the toolkit and never touches your NVIDIA driver, which you need to have installed yourself.

### Running the dashboard alone

`./app` already starts the dashboard. To run only the dashboard:

```bash
cd ws
source scripts/env.sh
streamlit run src/App/order_logger/dashboard/dashboard.py
```

It reads `src/App/order_logger/dashboard/delivery_log.csv`, which the order logger fills while the robot works.

### Building the Android App

The Android project is in `mobile/DeliveryBotApp`. It uses Gradle, Android Gradle Plugin `8.5.2`, and Kotlin Android Plugin `1.9.24`. The app targets Android SDK `34`, has a minimum SDK of `24`, and sets the Java/Kotlin compatibility level to `17`.

Open `mobile/DeliveryBotApp` in Android Studio or build the app with:

```bash
cd mobile/DeliveryBotApp
./gradlew assembleDebug
```

The verified Gradle configuration produces a debug APK for application ID `com.example.deliverybot` and enables AndroidX and Jetifier.

---

## Usage Guide

<details>
<summary>Simulation Mode (Gazebo & Office World)</summary>

Run the following commands in separate terminals to start the full simulation stack.

**Terminal 1: Launch Simulation & Navigation**
Starts Gazebo with the office world, RViz, and the Nav2 stack.
```bash
cd ws
ros2 launch andino_gz andino_gz.launch.py nav2:=True world_name:=office.sdf map:=office
```

**Terminal 2: Map Locations Visualization**
Displays saved locations on the map and enables adding new points via RViz ("Publish Point").
```bash
cd ws
ros2 run map_info goal_name --ros-args -p enable_click_input:=true
```

**Terminal 3: Locations Manager CLI**
A menu to delete saved locations or send the robot to a specific named point directly from the terminal.
```bash
cd ws
ros2 run map_info go_menu
```

**Terminal 4: Mobile App Bridge**
Starts the application backend server to allow the Android app to connect to the robot.
```bash
cd ws
./app
```

**Terminal 5: AI Chatbot Assistant**
Launches the Rafiq AI chatbot with LLM and voice capabilities.
```bash
cd ws
./chat
```

</details>

---

<details>
<summary>Real Robot Operation</summary>

Follow these steps to run the software on the physical Andino robot.

**Terminal 1 (SSH into Raspberry Pi): Robot Drivers**
Initializes the robot's hardware interfaces and core drivers.
```bash
cd ws
ros2 launch andino_bringup andino_robot.launch.py
```

**Terminal 2 (Laptop): Visualization**
Launches RViz on your remote computer to see what the robot sees.
```bash
cd ws
ros2 launch andino_bringup rviz.launch.py
```

**Terminal 3 (Laptop): Manual Control**
Enables teleoperation to drive the robot using the keyboard.
```bash
cd ws
ros2 launch andino_bringup teleop_keyboard.launch.py
```

**Terminal 4 (Laptop): Navigation Stack**
Starts the autonomous navigation system using the pre-built `HTI` map.
```bash
cd ws
ros2 launch andino_navigation bringup.launch.py map:=HTI.yaml
```

**Terminal 5 (Laptop): Map Locations Visualization**
Displays saved locations and enables adding new points via RViz.
```bash
cd ws
ros2 run map_info goal_name --ros-args -p enable_click_input:=true
```

**Terminal 6 (Laptop): Locations Manager CLI**
Menu to manage locations or send the robot to a specific point.
```bash
cd ws
ros2 run map_info go_menu
```

**Terminal 7 (Laptop): Mobile App Bridge**
Starts the backend server for the mobile app connection.
```bash
cd ws
./app
```

**Terminal 8 (Laptop): AI Chatbot Assistant**
Launches the Rafiq AI chatbot with LLM and voice capabilities.
```bash
cd ws
./chat
```

</details>

---

## Repository Structure

```text
.
├── VERSION                  # Current release version (single source of truth)
├── install.sh               # One-command installer: choose Docker or Conda first
├── install_deps.sh          # Dependencies only (calls install.sh --no-build)
├── sim / real               # Native simulation / real-robot launchers
├── docker-sim / docker-real # Docker simulation / real-robot launchers
├── app / chat               # App bridge + dashboard / Rafiq chatbot launchers
├── docker-compose.simulation.yml  # Simulation stack (published images)
├── docker-compose.robot.yml       # Real-robot + Raspberry Pi stack
├── docker-compose.gpu.yml         # NVIDIA GPU override
├── docker-compose.yml             # Developer build-from-source path
├── Dockerfile / Dockerfile.robot  # Main stack / Raspberry Pi images
├── requirements.txt         # Main stack: 222 packages, exact == versions
├── requirements-xtts.txt    # Optional XTTS voice: 158 packages, own env
├── environment.yml          # Conda environment (Python 3.10.22, pip 26.2.1)
├── scripts/                 # env.sh, mode/compose launchers, model prefetch
├── src/                     # ROS 2 packages (andino, andino_gz, App, ...)
├── map/                     # Saved navigation maps (HTI, office)
├── mobile/                  # Android app project and prebuilt APK
├── test/                    # Hardware, sensor, and integration test scripts
├── mission_proof/           # Mission evidence and dated proof assets
└── docs/                    # Website, diagrams, demo animation, installer notes
```

---

## Technical Details

| Component | Technology | Description |
| :--- | :--- | :--- |
| **SLAM** | `slam_toolbox` | Real-time mapping and localization |
| **Path Planning** | `Nav2` (A*) | Dynamic pathfinding with costmaps |
| **Vision** | `YOLOv8` + `OpenCV` | Object detection and image processing |
| **Communication** | `rosbridge_suite` | JSON-based WebSocket bridge for app control |
| **Video Stream** | `web_video_server` | Low-latency MJPEG streaming over HTTP |
| **Simulation** | `Gazebo` + `Rviz2` | Physics simulation and visualization |


---

## Troubleshooting

- **Check an existing install without changing anything:** `./install.sh --check`
  (add `--docker-sim` to check only the Docker side).
- **See what the containers are doing:** `docker compose -f docker-compose.simulation.yml logs -f`
  (or `docker-compose.robot.yml` in real-robot mode). Stop a mode with
  `./docker-sim down` / `./docker-real down`.
- **A port is already taken:** `./app` frees 9090/8080 itself and prints what it
  stopped; to keep that program, start on other ports, for example
  `ROSBRIDGE_PORT=9091 ./app`. All ports are listed under
  [Versions and ports](#versions-and-ports).
- **Gazebo/RViz window does not open or looks garbled:** run `xhost +local:root`
  once, and if needed put `LIBGL_ALWAYS_SOFTWARE=1` in a `.env` file in the
  repository root. On a machine without a screen use `./docker-sim --headless`.
- **The laptop does not see the Raspberry Pi:** same network and subnet, same
  `ROS_DOMAIN_ID`, and a firewall/router that allows UDP multicast and ports
  7400-7500. Compare `ros2 node list` on the Pi and in a container
  (`docker compose exec bridge /usr/local/bin/entrypoint.sh ros2 node list`).
- **Pin or roll back a release:** `DELIVERYBOT_VERSION=1.0.0 ./docker-sim --gui`
  (GPU: `DELIVERYBOT_GPU_TAG=1.0.0-gpu`). Without it, Compose uses `latest`.

---

## Future Improvements

We are constantly working to enhance the capabilities of the Autonomous Delivery Robot. The following features are planned for future updates to improve performance, adaptability, and user experience.

### Hardware Upgrades
*   **Ultrasonic 360° Coverage**: Expanding the sensor array to eliminate blind spots and ensure complete safety in complex environments.
*   **GPS Module Integration**: Enabling outdoor navigation capabilities to allow the robot to operate between buildings or in open campus areas.
*   **Real-time Battery Monitoring (BMS)**: Implementing a hardware-based Battery Management System to provide accurate voltage and current readings, replacing the current simulated model for better power management.
*   **Automatic Charging (Self-Docking)**: Implementing a system for the robot to autonomously locate and connect to its charging station when battery levels are low, ensuring continuous operation without manual intervention.

### System Extensions
*   **Multi-Floor Navigation**: Integrating with elevator IoT systems to allow the robot to traverse different floors autonomously.
*   **Wake-Word Detection**: hands-free activation for the Rafiq voice assistant (speech recognition and synthesis are already supported offline).
*   **Cloud Dashboard**: A web-based remote monitoring platform to view robot status, camera feeds, and analytics from anywhere over the internet.

---

## Contributors

**Development Team - HTI Mechatronics**
<table align="center" width="100%">

  <!-- ================= SOFTWARE TEAM ================= -->
  <tr>
    <th colspan="2" align="center">
      <h2> Software Team</h2>
    </th>
  </tr>

  <tr>
    <td width="70%"><b>Mohammed Nasser Abdelhady</b></td>
    <td width="30%" align="center">
      <a href="https://www.linkedin.com/in/mohamed-nasser-7857702b2/">
        <img src="https://img.shields.io/badge/LinkedIn-Profile-0A66C2?style=for-the-badge&logo=linkedin&logoColor=white"/>
      </a>
    </td>
  </tr>

  <tr>
    <td><b>Abdulrahman Muhammad Muhammad</b></td>
    <td align="center">
      <a href="https://www.linkedin.com/in/abdalrahmanabouelnaga">
        <img src="https://img.shields.io/badge/LinkedIn-Profile-0A66C2?style=for-the-badge&logo=linkedin&logoColor=white"/>
      </a>
    </td>
  </tr>

  <tr>
    <td><b>Jack Isaac Boshra</b></td>
    <td align="center">
      <a href="https://www.linkedin.com/in/jackoviic">
        <img src="https://img.shields.io/badge/LinkedIn-Profile-0A66C2?style=for-the-badge&logo=linkedin&logoColor=white"/>
      </a>
    </td>
  </tr>

  <tr>
    <td><b>Reem Sayed Saad</b></td>
    <td align="center">
      <a href="https://www.linkedin.com/in/reem-sayed-07402b264">
        <img src="https://img.shields.io/badge/LinkedIn-Profile-0A66C2?style=for-the-badge&logo=linkedin&logoColor=white"/>
      </a>
    </td>
  </tr>

  <!-- ================= MECHANICAL TEAM ================= -->
  <tr>
    <th colspan="2" align="center">
      <h2> Mechanical Team</h2>
    </th>
  </tr>

  <tr>
    <td><b>Kareem Ahmed Taha</b></td>
    <td align="center">
      <a href="https://www.linkedin.com/in/karim-ahmed-657307263">
        <img src="https://img.shields.io/badge/LinkedIn-Profile-0A66C2?style=for-the-badge&logo=linkedin&logoColor=white"/>
      </a>
    </td>
  </tr>

  <tr>
    <td><b>Seif Ayman Hassan</b></td>
    <td align="center">
      <a href="https://www.linkedin.com/in/seif-ayman-a98028384">
        <img src="https://img.shields.io/badge/LinkedIn-Profile-0A66C2?style=for-the-badge&logo=linkedin&logoColor=white"/>
      </a>
    </td>
  </tr>

  <tr>
    <td><b>Eslam Tohamy Shaaban</b></td>
    <td align="center">
      <a href="https://www.linkedin.com/in/eslam-tohamy">
        <img src="https://img.shields.io/badge/LinkedIn-Profile-0A66C2?style=for-the-badge&logo=linkedin&logoColor=white"/>
      </a>
    </td>
  </tr>

</table>


<br />

## Acknowledgments

We would like to express our sincere gratitude to our project supervisors for their invaluable guidance and support throughout this journey.

<table align="center">
  <tr>
    <td align="center"><b>Prof. Dr. Amal Ibrahim</b></td>
    <td align="center"><b>Dr. Ahmed El-Sayed</b></td>
  </tr>
</table>

---

## License

This project is released under the [MIT License](LICENSE).

<div align="center">
  <sub>Created for HTI Mechatronics Graduation Project</sub>
</div>

