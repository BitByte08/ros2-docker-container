#!/usr/bin/env bash
# ----------------------------------------------------------------------------
# Start the ROS 2 dev container in the background (no shell).
#
# Use this when you want the container to keep running across multiple
# `docker compose exec` / `run.sh` calls - e.g. when you're going to open
# several terminals into it, or when a long-running `ros2 launch` /
# rviz2 / colcon watch should outlive any single `run.sh` invocation.
#
# Equivalent to `docker compose up -d`. Idempotent: no-op if already running.
# The image is built on first call; subsequent calls are instant.
# ----------------------------------------------------------------------------
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${REPO_ROOT}"

if [ -f "${REPO_ROOT}/.env" ]; then
    set -a
    # shellcheck disable=SC1091
    source "${REPO_ROOT}/.env"
    set +a
fi

OS="$(uname -s)"
export USER_UID="${USER_UID:-$(id -u)}"
export USER_GID="${USER_GID:-$(id -g)}"
export ROS_DISTRO="${ROS_DISTRO:-jazzy}"
export ROS_USER="${ROS_USER:-ros}"

COMPOSE_FILES=(-f "${REPO_ROOT}/docker-compose.yml")

is_wsl2() {
    grep -qiE "microsoft|wsl" /proc/sys/kernel/osrelease 2>/dev/null
}

case "${OS}" in
    Linux)
        if is_wsl2; then
            export DISPLAY="${DISPLAY:-:0}"
            export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}"
            COMPOSE_FILES+=(-f "${REPO_ROOT}/docker-compose.wslg.yml")
        else
            export DISPLAY="${DISPLAY:-:0}"
            xhost +local:root >/dev/null 2>&1 || true
        fi
        ;;
    Darwin)
        export DISPLAY="host.docker.internal:0"
        export LIBGL_ALWAYS_INDIRECT=1
        if command -v xhost >/dev/null 2>&1; then
            open -a XQuartz 2>/dev/null || true
            sleep 1
            xhost +localhost >/dev/null 2>&1 || true
        fi
        ;;
    *)
        echo "[start.sh] Unsupported OS: ${OS}." >&2
        exit 1
        ;;
esac

if ! docker image inspect "ros2-dev-workspace:${ROS_DISTRO}" >/dev/null 2>&1; then
    echo "[start.sh] image 'ros2-dev-workspace:${ROS_DISTRO}' not found, building (first run only)..."
    docker compose "${COMPOSE_FILES[@]}" build
fi

docker compose "${COMPOSE_FILES[@]}" up -d

# Quick status banner.
docker ps --filter name=ros2-dev --format 'ros2-dev | {{.Status}} | {{.ID}}'
