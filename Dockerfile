# Autonomous Delivery Robot: one image for the app bridge, dashboard and chatbot.
# Base image pinned by digest (the ros:humble tag moves); update on purpose: docker buildx imagetools inspect ros:humble
FROM ros:humble@sha256:a18afd4a42ad603579d03b9012385dfeaf2e848423f0a6c41699766e7849c86c

# GPU image: bnnasser/delivery-bot:gpu (docker-compose.gpu.yml), built with DELIVERYBOT_CUDA=ON
ARG DELIVERYBOT_CUDA=auto
ENV DEBIAN_FRONTEND=noninteractive \
    PIP_NO_CACHE_DIR=1 \
    PIP_ROOT_USER_ACTION=ignore
WORKDIR /ws

# Layer 1: dependencies. Re-runs only when requirements or package manifests change.
COPY install.sh install_deps.sh environment.yml requirements.txt requirements.lock requirements-build.txt requirements-xtts.txt requirements-xtts.lock ./
COPY scripts ./scripts
COPY src ./src
# Guard: the installer must stay executable even if a push ever drops its +x.
RUN chmod +x install.sh install_deps.sh
RUN apt-get update \
 && DELIVERYBOT_CUDA=${DELIVERYBOT_CUDA} ./install.sh --no-build --skip-models --no-bashrc \
 && rm -rf /var/lib/apt/lists/*

# Layer 2: build the ROS workspace.
RUN ./install.sh --build-only

# Layer 3: everything else (launchers, maps, docs).
COPY . .
COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh app chat install.sh install_deps.sh \
 && mkdir -p /seed /data \
 && mv src/App/order_logger/dashboard/delivery_log.csv /seed/delivery_log.csv \
 && ln -s /data/delivery_log.csv src/App/order_logger/dashboard/delivery_log.csv

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["./app"]
