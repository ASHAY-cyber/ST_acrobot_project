# acrobot_gazebo

The ST_acrobot_project acrobot in Gazebo (Harmonic, ROS 2 Humble), running the
project's own controllers: the Phase 3 LQR at each equilibrium and the Phase 4
energy-pumping swing-up with handover to the upright LQR. Parameters, gains and
test cases are taken from the MATLAB code (`code/params.m`, `p3_design.m`,
`p3_response.m`, `p4_rho.m`, `p4_swingup.m`).

## Run everything (with videos)

Inside the dev container, from the workspace folder:

    colcon build --symlink-install && source install/setup.bash
    ros2 run acrobot_gazebo run_all.sh

Each scenario opens Gazebo, runs for its set time and closes by itself. Results
go to `results/`:

| File | What it is |
|---|---|
| `results/README.md` | Table: MATLAB result vs Python model vs Gazebo, PASS/FAIL per scenario |
| `results/all_scenarios.mp4` | Every scenario's video, one after another |
| `results/<scenario>/video.mp4` | The run, filmed in sim time, with title and controller status |
| `results/<scenario>/plot.png` | Angle errors, torques, and energy or V |
| `results/<scenario>/log.csv` | t, q1, q2, q1dot, q2dot, elbow torque, shoulder push, V, E, mode |
| `results/<scenario>/summary.yaml` | Numbers and PASS/FAIL |

## One scenario

    ros2 launch acrobot_gazebo acrobot.launch.py scenario:=p3_0pi
    ros2 launch acrobot_gazebo acrobot.launch.py scenario:=push_test record:=false
    ros2 launch acrobot_gazebo acrobot.launch.py scenario:=p4_swingup keep_running:=true

## Scenarios (`config/scenarios.yaml`)

| Name | What | Expected (MATLAB) |
|---|---|---|
| `p4_swingup` | Swing-up from hanging, LQR handover at V < 10 | handover at 6.6 s, holds upright |
| `p4_pump_only` | Energy pumping without the LQR | energy near Edes, never stays up |
| `p3_upright_007` | Upright LQR, start 0.07 rad off | recovers |
| `p3_upright_012` | Upright LQR, start 0.12 rad off | falls (region is 0.089 rad) |
| `p3_0pi` | (0,π) LQR, start (0.5, 2.5) rad off | recovers |
| `p3_pipi` | (π,π) LQR, start 0.3 rad off | recovers |
| `push_test` | Balanced upright, shoulder impulses of 0.2, 0.4, 0.6, 0.95 N·m·s | model: first three recovered, 0.95 falls (threshold ≈ 0.75 N·m·s), then caught again |
| `passive` | No control, released from (1.0, 0.5) | keeps swinging |

Check the predictions without Gazebo (same model and controller, RK4, 2 ms delay):

    python3 -m acrobot_gazebo.experiment config/acrobot.yaml config/scenarios.yaml

## How it works

- `config/acrobot.yaml`: model parameters and controller gains (one source for the world and the controller).
- The launch file builds the world from the YAML with the links already at the
  scenario's start angles. Gazebo measures joint angles from that pose, so the
  controller adds the start angles back.
- Topics: `/joint_states` (in), `/acrobot/elbow_torque` (out), `/acrobot/mode`, `/acrobot/lyapunov`, `/acrobot/energy`, `/acrobot/status`.
- Pushes are applied inside Gazebo as a torque on link 1 for exactly one physics
  step (ApplyLinkWrench, gz topic `/world/acrobot_world/wrench`), so ROS timing
  cannot stretch them. Each push's impulse is
  measured back from the jump in the shoulder's generalized momentum
  p1 = M11·q1dot + M12·q2dot (the elbow torque does not change p1) and reported.
- The video comes from a camera placed in the world (`/acrobot/camera`), recorded in
  sim time and encoded with ffmpeg, so it plays at real speed.
- Gazebo starts exactly at rest, while the MATLAB runs start at q1 = 1e-3, so the
  swing-up scenarios begin with a 0.5 N·m elbow nudge for 0.05 s.
