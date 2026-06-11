#!/usr/bin/env bash
# ----------------------------------------------------------------------------
# Build the ROS 2 dev container image with host-matching UID/GID.
#
# Usage:
#   ./scripts/build.sh                  # default ROS_DISTRO (jazzy)
#   ROS_DISTRO=humble ./scripts/build.sh
#   ./scripts/build.sh --no-cache       # any extra flags forwarded to compose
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

export USER_UID="${USER_UID:-$(id -u)}"
export USER_GID="${USER_GID:-$(id -g)}"
export ROS_DISTRO="${ROS_DISTRO:-jazzy}"
export ROS_USER="${ROS_USER:-ros}"

echo "[build.sh] ROS_DISTRO=${ROS_DISTRO}  UID=${USER_UID}:${USER_GID}"

docker compose -f "${REPO_ROOT}/docker-compose.yml" build "$@"
