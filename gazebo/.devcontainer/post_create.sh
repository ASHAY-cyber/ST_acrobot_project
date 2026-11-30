#!/usr/bin/env bash
# Runs once when the dev container is created: sets up the shell and builds
# the acrobot workspace.
set -eo pipefail
cd "$(dirname "$0")/.."
REPO="$(pwd)"

MARK='# >>> acrobot dev container >>>'
if ! grep -qF "$MARK" ~/.bashrc; then
  cat >> ~/.bashrc <<EOF_RC
$MARK
source /opt/ros/humble/setup.bash
[ -f "${REPO}/install/setup.bash" ] && source "${REPO}/install/setup.bash"
cd "${REPO}"
# <<< acrobot dev container <<<
EOF_RC
fi

source /opt/ros/humble/setup.bash
colcon build --symlink-install

echo "== done. Open a new terminal and run:"
echo "   ros2 run acrobot_gazebo run_all.sh        (every scenario, with videos)"
echo "   ros2 launch acrobot_gazebo acrobot.launch.py scenario:=p4_swingup"
