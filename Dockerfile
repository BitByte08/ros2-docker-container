# syntax=docker/dockerfile:1.7
# ----------------------------------------------------------------------------
# Cross-platform ROS 2 development workspace container
#
# Defaults: ROS 2 Jazzy Jalisco (LTS, Ubuntu 24.04 Noble Numbat)
# Includes: rviz2 + Gazebo Harmonic + colcon + common build tools
#
# Build with host-matching UID/GID so bind-mounted workspace files keep
# the right ownership on the host filesystem.
# ----------------------------------------------------------------------------

ARG ROS_DISTRO=jazzy
FROM osrf/ros:${ROS_DISTRO}-desktop-full

ARG ROS_DISTRO
ARG ROS_USER=ros
ARG USER_UID=1000
ARG USER_GID=1000

ENV DEBIAN_FRONTEND=noninteractive
ENV ROS_DISTRO=${ROS_DISTRO}
ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8

# ----------------------------------------------------------------------------
# Dev / build tools, Gazebo (Harmonic for Jazzy), common ROS dev deps.
# We deliberately keep this thin: rviz2 already ships in -desktop-full, and
# we add only the tooling needed for typical ROS 2 development.
# ----------------------------------------------------------------------------
RUN apt-get update && apt-get install -y --no-install-recommends \
        bash-completion \
        build-essential \
        ccache \
        clang \
        clang-format \
        clang-tidy \
        cmake \
        curl \
        gdb \
        git \
        gnupg2 \
        less \
        lsb-release \
        nano \
        openssh-client \
        pkg-config \
        python3-argcomplete \
        python3-colcon-common-extensions \
        python3-colcon-mixin \
        python3-pip \
        python3-rosdep \
        python3-vcstool \
        ros-dev-tools \
        ros-${ROS_DISTRO}-ros-gz \
        sudo \
        tmux \
        tree \
        unzip \
        vim \
        wget \
    && rm -rf /var/lib/apt/lists/*

# ----------------------------------------------------------------------------
# Non-root user matching host UID/GID. The base image already provisions a
# 'ubuntu' user at UID 1000 on Noble; we tolerate that conflict by reusing
# the existing entry when GID/UID match.
# ----------------------------------------------------------------------------
RUN set -eux; \
    if getent group "${USER_GID}" >/dev/null; then \
        existing_group="$(getent group "${USER_GID}" | cut -d: -f1)"; \
        if [ "${existing_group}" != "${ROS_USER}" ]; then \
            groupmod -n "${ROS_USER}" "${existing_group}"; \
        fi; \
    else \
        groupadd --gid "${USER_GID}" "${ROS_USER}"; \
    fi; \
    if getent passwd "${USER_UID}" >/dev/null; then \
        existing_user="$(getent passwd "${USER_UID}" | cut -d: -f1)"; \
        if [ "${existing_user}" != "${ROS_USER}" ]; then \
            usermod -l "${ROS_USER}" -d "/home/${ROS_USER}" -m "${existing_user}" || true; \
            usermod -g "${USER_GID}" "${ROS_USER}"; \
        fi; \
    else \
        useradd --uid "${USER_UID}" --gid "${USER_GID}" --create-home --shell /bin/bash "${ROS_USER}"; \
    fi; \
    echo "${ROS_USER} ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/${ROS_USER}"; \
    chmod 0440 "/etc/sudoers.d/${ROS_USER}"

# ----------------------------------------------------------------------------
# rosdep init (the base image often has it initialised already - tolerate that)
# ----------------------------------------------------------------------------
RUN rosdep init 2>/dev/null || true

# ----------------------------------------------------------------------------
# Entrypoint + bashrc additions
# ----------------------------------------------------------------------------
COPY --chmod=0755 docker/entrypoint.sh /usr/local/bin/entrypoint.sh
COPY --chown=${USER_UID}:${USER_GID} docker/bashrc-extra.sh /home/${ROS_USER}/.bashrc.d/ros2.sh

# colcon convenience aliases as proper shell functions. Putting them on PATH
# means they work in non-interactive `docker compose run ros2 cb` invocations
# the same way they do inside an interactive shell.
COPY docker/colcon-aliases.sh /usr/local/bin/colcon-aliases.sh
RUN for name in cb cbr cbd ct src; do \
        ln -sf /usr/local/bin/colcon-aliases.sh /usr/local/bin/$name; \
    done

RUN set -eux; \
    mkdir -p "/home/${ROS_USER}/.bashrc.d"; \
    chown -R "${USER_UID}:${USER_GID}" "/home/${ROS_USER}/.bashrc.d"; \
    grep -q 'bashrc.d/ros2.sh' "/home/${ROS_USER}/.bashrc" 2>/dev/null \
        || printf '\n# Load ROS 2 dev environment\nif [ -f "$HOME/.bashrc.d/ros2.sh" ]; then\n    source "$HOME/.bashrc.d/ros2.sh"\nfi\n' >> "/home/${ROS_USER}/.bashrc"

# Workspace mount point. The host bind-mounts ./workspace here.
RUN mkdir -p /workspace && chown -R "${USER_UID}:${USER_GID}" /workspace

USER ${ROS_USER}
WORKDIR /workspace

# rosdep update needs to run as the target user, not root.
RUN rosdep update --rosdistro=${ROS_DISTRO} || true

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["bash"]
