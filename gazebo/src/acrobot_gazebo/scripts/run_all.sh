#!/usr/bin/env bash
# Run every scenario in Gazebo (each records video.mp4, log.csv, summary.yaml,
# plot.png), then write results/README.md comparing Gazebo with the MATLAB
# results and the Python model, and join the videos into all_scenarios.mp4.
#
#   ros2 run acrobot_gazebo run_all.sh                 (or: bash scripts/run_all.sh)
#   HEADLESS=1 ros2 run acrobot_gazebo run_all.sh      (no Gazebo window)
#   ros2 run acrobot_gazebo run_all.sh p3_0pi p3_pipi  (only some scenarios)
set -u
OUT="${OUT:-$PWD/results}"
ALL="p4_swingup p4_pump_only p3_upright_007 p3_upright_012 p3_0pi p3_pipi push_test passive"
SCENARIOS="${*:-$ALL}"
mkdir -p "$OUT"
for s in $SCENARIOS; do
  echo "================ $s"
  ros2 launch acrobot_gazebo acrobot.launch.py scenario:="$s" out_dir:="$OUT" \
      ${HEADLESS:+headless:=true} 2>&1 | tee "$OUT/$s.launch.log"
  pkill -f "gz sim" 2>/dev/null || true
  sleep 2
done
ros2 run acrobot_gazebo acrobot_report "$OUT"

# one video with every scenario that has one (including earlier runs), in the usual order
LIST="$OUT/.videos.txt"; : > "$LIST"
for s in $ALL; do
  [ -f "$OUT/$s/video.mp4" ] && echo "file '$OUT/$s/video.mp4'" >> "$LIST"
done
if [ -s "$LIST" ]; then
  ffmpeg -y -loglevel error -f concat -safe 0 -i "$LIST" -c copy "$OUT/all_scenarios.mp4" \
    && echo "saved $OUT/all_scenarios.mp4"
fi
rm -f "$LIST"
