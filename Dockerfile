# Autonomous Delivery Robot: one image for the app bridge, dashboard and chatbot.
FROM ros:humble

ENV DEBIAN_FRONTEND=noninteractive \
    PIP_NO_CACHE_DIR=1 \
    PIP_ROOT_USER_ACTION=ignore
WORKDIR /ws

# Layer 1: dependencies. Re-runs only when requirements or package manifests change.
COPY install.sh install_deps.sh requirements.txt requirements-xtts.txt ./
COPY scripts ./scripts
COPY src ./src
RUN apt-get update \
 && ./install.sh --no-build --skip-models \
 && rm -rf /var/lib/apt/lists/*

# Layer 2: build the ROS workspace.
RUN . /opt/ros/humble/setup.sh && colcon build --symlink-install

# Layer 3: everything else (launchers, maps, docs).
COPY . .
COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh app chat

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["./app"]
