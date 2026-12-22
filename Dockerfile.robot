# The robot side (runs on the Raspberry Pi): motor driver, lidar, camera, IMU, odometry.
# Also installs what andino_robot.launch.py starts but package.xml does not list (IMU filter, EKF, Pi camera).
# Only the packages the Pi needs, so the image is small and also builds on arm64.
#   docker compose --profile pi up -d robot
# Base image pinned by digest (the ros:humble tag moves); update on purpose: docker buildx imagetools inspect ros:humble
FROM ros:humble@sha256:a18afd4a42ad603579d03b9012385dfeaf2e848423f0a6c41699766e7849c86c

ENV DEBIAN_FRONTEND=noninteractive
WORKDIR /ws

COPY src/andino/andino_base src/andino/andino_base
COPY src/andino/andino_control src/andino/andino_control
COPY src/andino/andino_description src/andino/andino_description
COPY src/andino/andino_bringup src/andino/andino_bringup

RUN set -x; for i in 1 2 3 4 5; do rm -rf /var/lib/apt/lists/*; apt-get -o Acquire::Retries=5 update && break; sleep 15; done
RUN set -x; for i in 1 2 3 4 5; do apt-get install -y --no-install-recommends build-essential libtinyxml2-dev ros-humble-tinyxml2-vendor python3-rosdep python3-colcon-common-extensions && break || { apt-get -o Acquire::Retries=5 update; sleep 15; }; done; dpkg -l libtinyxml2-dev ros-humble-tinyxml2-vendor; ls -l /usr/include/tinyxml2.h /usr/lib/$(gcc -dumpmachine)/libtinyxml2.so
RUN set -x; ln -sf /usr/lib/$(gcc -dumpmachine)/libtinyxml2.so /usr/lib/libtinyxml2.so && test -e /usr/lib/libtinyxml2.so
RUN set -x; ( [ -f /etc/ros/rosdep/sources.list.d/20-default.list ] || rosdep init ) && for i in 1 2 3 4 5; do rosdep update && break || sleep 15; done && for i in 1 2 3; do rosdep install --from-paths src --ignore-src -r -y && break || { dpkg --configure -a || true; apt-get install -y -f || true; sleep 15; }; [ "$i" = 3 ] && exit 1; done
RUN set -x; apt-get install -y --no-install-recommends ros-humble-imu-filter-madgwick ros-humble-robot-localization && ( apt-get install -y --no-install-recommends ros-humble-camera-ros || echo "NOTE: ros-humble-camera-ros is not available for this architecture; the Pi camera node will not start" ) && rm -rf /var/lib/apt/lists/*

RUN . /opt/ros/humble/setup.sh \
 && colcon build --symlink-install --packages-up-to andino_bringup --cmake-args -DTINYXML2_LIBRARY=/usr/lib/libtinyxml2.so -DTINYXML2_INCLUDE_DIR=/usr/include

COPY docker/entrypoint-robot.sh /usr/local/bin/entrypoint-robot.sh
RUN chmod +x /usr/local/bin/entrypoint-robot.sh
ENTRYPOINT ["/usr/local/bin/entrypoint-robot.sh"]
CMD ["ros2", "launch", "andino_bringup", "andino_robot.launch.py"]
