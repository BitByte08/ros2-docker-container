#!/usr/bin/env bash
# ----------------------------------------------------------------------------
# Stop the ROS 2 dev container.
#
# Equivalent to `docker compose down`. Removes the container but keeps
# named volumes (ros2-ccache, ros2-colcon-cache) and the host ./workspace
# bind-mount. State preserved across restart; only the in-container process
# tree is wiped.
#
# To nuke everything (also ccache cache, etc.):
#   docker compose down -v
# ----------------------------------------------------------------------------
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${REPO_ROOT}"

COMPOSE_FILES=(-f "${REPO_ROOT}/docker-compose.yml")
# Auto-layer the WSLg overlay when invoked from inside WSL2, to match run.sh.
if [ "$(uname -s)" = "Linux" ] && grep -qiE "microsoft|wsl" /proc/sys/kernel/osrelease 2>/dev/null; then
    COMPOSE_FILES+=(-f "${REPO_ROOT}/docker-compose.wslg.yml")
fi

docker compose "${COMPOSE_FILES[@]}" down
