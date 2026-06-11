#!/usr/bin/env bash
# ----------------------------------------------------------------------------
# ROS 2 dev container entrypoint.
#
#  * Sources /opt/ros/$ROS_DISTRO/setup.bash so ros2 / rviz2 / colcon Just Work.
#  * If a colcon overlay has already been built under /workspace/install,
#    sources that too. This is the standard ROS 2 dev loop.
#  * Stays out of the way: exec's whatever command the user passed (default bash).
# ----------------------------------------------------------------------------
set -e

ROS_DISTRO="${ROS_DISTRO:-jazzy}"
ROS_SETUP="/opt/ros/${ROS_DISTRO}/setup.bash"

if [ -f "${ROS_SETUP}" ]; then
    # shellcheck disable=SC1090
    source "${ROS_SETUP}"
fi

# Pick up the aliases and prompt (cb / cbr / cbd / ct / src) for ANY bash
# invocation - not just interactive shells - so `docker compose run ros2 cb`
# works the same as `./scripts/run.sh` followed by typing `cb`.
if [ -f "/home/${ROS_USER:-ros}/.bashrc.d/ros2.sh" ]; then
    # shellcheck disable=SC1090
    source "/home/${ROS_USER:-ros}/.bashrc.d/ros2.sh" 2>/dev/null || true
fi

if [ -f "/workspace/install/setup.bash" ]; then
    # shellcheck disable=SC1091
    source "/workspace/install/setup.bash"
fi

# Make build/install/log directories on first run so colcon doesn't choke
# when the host only bind-mounts ./workspace as a whole.
mkdir -p /workspace/src /workspace/build /workspace/install /workspace/log 2>/dev/null || true

exec "$@"
