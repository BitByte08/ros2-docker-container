# ----------------------------------------------------------------------------
# ROS 2 dev container - extra bashrc loaded by ~/.bashrc
# ----------------------------------------------------------------------------

# Source ROS 2 in interactive shells too (entrypoint covers non-interactive).
if [ -f "/opt/ros/${ROS_DISTRO:-jazzy}/setup.bash" ]; then
    # shellcheck disable=SC1090
    source "/opt/ros/${ROS_DISTRO:-jazzy}/setup.bash"
fi

# Source colcon overlay if it exists.
if [ -f "/workspace/install/setup.bash" ]; then
    # shellcheck disable=SC1091
    source "/workspace/install/setup.bash"
fi

# colcon argcomplete + ros2 argcomplete
if [ -f /usr/share/colcon_argcomplete/hook/colcon-argcomplete.bash ]; then
    # shellcheck disable=SC1091
    source /usr/share/colcon_argcomplete/hook/colcon-argcomplete.bash
fi
if command -v register-python-argcomplete3 >/dev/null 2>&1; then
    eval "$(register-python-argcomplete3 ros2 2>/dev/null || true)"
    eval "$(register-python-argcomplete3 colcon 2>/dev/null || true)"
fi

# Convenience aliases for the standard colcon dev loop.
alias cb='colcon build --symlink-install'
alias cbr='colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=Release'
alias cbd='colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=Debug'
alias ct='colcon test && colcon test-result --verbose'
alias src='source /workspace/install/setup.bash'

# Make the prompt obviously "you are inside the dev container".
export PS1='\[\e[1;32m\][ros2:${ROS_DISTRO:-jazzy}]\[\e[0m\] \w \$ '
