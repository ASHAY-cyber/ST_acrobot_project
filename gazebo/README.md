# Acrobot in Gazebo

Our acrobot simulated in Gazebo (Harmonic) with ROS 2 Humble, running the Phase 3
LQR and the Phase 4 swing-up from `code/`. Each test scenario is filmed, logged and
checked against what our phase reports predict.

**Results: all 8 scenarios match the reports. See [`RESULTS.md`](RESULTS.md) for
what we verified and how, and [`results/`](results/) for the videos and plots.**

| Folder / file | What's inside |
|---|---|
| `RESULTS.md` | What we verified, the numbers, and what it does and does not show |
| `results/` | One folder per scenario (`video.mp4`, `plot.png`, `summary.yaml`), `all_scenarios.mp4`, and `README.md` (results table) |
| `src/acrobot_gazebo/` | The ROS 2 package: world, controllers, launch file, recorder |
| `.devcontainer/` | Dev container with ROS 2 Humble and Gazebo Harmonic (same image as AVATIC) |

## Scenarios

| Name | What happens | Expected (from the reports) |
|---|---|---|
| `p4_swingup` | Swing-up from hanging, LQR takes over at V < 10 | Swings up and holds the upright |
| `p4_pump_only` | Energy pumping without the LQR | Energy reaches about Edes, never stays up |
| `p3_upright_007` | Upright LQR, starts 0.07 rad off | Recovers |
| `p3_upright_012` | Upright LQR, starts 0.12 rad off | Falls (safe radius 0.089 rad) |
| `p3_0pi` | (0,π) LQR, starts (0.5, 2.5) rad off | Recovers |
| `p3_pipi` | (π,π) LQR, starts 0.3 rad off in both angles | Recovers |
| `push_test` | Balanced upright, shoulder pushes of 0.2, 0.4, 0.6 and 0.95 N m s | First three recovered, 0.95 falls, then swung up again |
| `passive` | No control, released from (1.0, 0.5) rad | Keeps swinging |

They are defined in `src/acrobot_gazebo/config/scenarios.yaml`, and the model
parameters and gains in `src/acrobot_gazebo/config/acrobot.yaml`.

## Running it

You need Docker and VS Code with the Dev Containers extension.

1. Open **this `gazebo` folder** (not the repository root) in VS Code.
2. Run **Dev Containers: Reopen in Container** and pick your setup. On a laptop
   with an NVIDIA GPU, pick **Linux + NVIDIA GPU**. The container uses the image
   `ghcr.io/srindot/avatic:latest` (ROS 2 Humble + Gazebo Harmonic). The first
   start builds the package automatically.
3. In a new terminal inside the container:

```bash
ros2 run acrobot_gazebo run_all.sh                                   # all 8 scenarios, about 5 min
ros2 run acrobot_gazebo run_all.sh push_test                         # only some
ros2 launch acrobot_gazebo acrobot.launch.py scenario:=p3_0pi        # one scenario
ros2 launch acrobot_gazebo acrobot.launch.py scenario:=p4_swingup keep_running:=true
```

Each scenario opens Gazebo, runs for its set time, saves its results to
`results/<scenario>/` and closes. `run_all.sh` then rewrites `results/README.md`
and `results/all_scenarios.mp4`. If you change code, run `colcon build
--symlink-install && source install/setup.bash` first.

To check the predictions without Gazebo (same controller on our equations of motion):

```bash
cd src/acrobot_gazebo
python3 -m acrobot_gazebo.experiment config/acrobot.yaml config/scenarios.yaml
```

## How it works

- The launch file builds the Gazebo world from `acrobot.yaml`, with the links
  already at the scenario's starting angles.
- The controller node gets the joint angles and speeds on `/joint_states` and sends
  the elbow torque on `/acrobot/elbow_torque`, through the ROS–Gazebo bridge.
- Pushes go straight to Gazebo (no ROS) as a torque on link 1 for one physics step.
- A camera placed in the world films each run. The recorder saves the video in sim
  time, so it plays at real speed, with the controller's mode and torque written on
  each frame.
