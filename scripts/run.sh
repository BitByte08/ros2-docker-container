#!/usr/bin/env bash
# ----------------------------------------------------------------------------
# Linux + macOS + WSL2 launcher for the ROS 2 dev container.
#
# Starts the container in the background (if not already running) and
# execs a shell or one-off command into it. The same container survives
# across `run.sh` invocations, so multiple terminals each `run.sh` lands
# in the same place. Apt packages, env tweaks, and background processes
# all persist between calls.
#
# For explicit lifecycle control, use:
#   ./scripts/start.sh   - detached, no shell
#   ./scripts/stop.sh    - stop + remove container
#
# Usage:
#   ./scripts/run.sh                  # interactive bash
#   ./scripts/run.sh ros2 doctor
#   ./scripts/run.sh rviz2
# ----------------------------------------------------------------------------
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# start.sh handles OS detection, GUI plumbing, build, and up -d.
"${SCRIPT_DIR}/start.sh" >/dev/null

COMPOSE_FILES=(-f "${SCRIPT_DIR}/../docker-compose.yml")
if [ "$(uname -s)" = "Linux" ] && grep -qiE "microsoft|wsl" /proc/sys/kernel/osrelease 2>/dev/null; then
    COMPOSE_FILES+=(-f "${SCRIPT_DIR}/../docker-compose.wslg.yml")
fi

if [ $# -eq 0 ]; then
    exec docker compose "${COMPOSE_FILES[@]}" exec -it ros2 bash
else
    exec docker compose "${COMPOSE_FILES[@]}" exec ros2 "$@"
fi
