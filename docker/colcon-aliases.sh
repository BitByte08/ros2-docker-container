#!/usr/bin/env bash
# Shared body for the cb / cbr / cbd / ct / src wrappers in /usr/local/bin.
# Invoked as `basename $0` so the wrapper knows which colcon variant to run.
cmd=$(basename "$0")
case "$cmd" in
    cb)  exec colcon build --symlink-install "$@" ;;
    cbr) exec colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=Release "$@" ;;
    cbd) exec colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=Debug "$@" ;;
    ct)  exec bash -c 'colcon test && colcon test-result --verbose' "$@" ;;
    src) exec bash -c 'source /workspace/install/setup.bash' "$@" ;;
    *)   echo "Unknown alias: $cmd" >&2; exit 1 ;;
esac
