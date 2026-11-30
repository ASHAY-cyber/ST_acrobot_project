# Gazebo verification of the acrobot controllers

We ran our Phase 3 and Phase 4 controllers on the acrobot in Gazebo (Harmonic,
with ROS 2 Humble), a physics engine we did not write, and compared every run
with the numbers in our phase reports. **All 8 scenarios behave as the reports
predict**, and the key numbers (peak torques, time at the torque limit, energy)
agree closely. Gazebo also passed one test the reports did not have: pushing the
balanced acrobot and checking which pushes the controller recovers from.

Videos of every run are in [`results/`](results/) (all of them back to back in
[`results/all_scenarios.mp4`](results/all_scenarios.mp4)), with a plot and a
summary for each.

## 1. What was simulated

The Gazebo model uses the same parameters as `code/params.m`:

| m1 | m2 | l1 | l2 | lc1 | lc2 | I1 (about COM) | I2 (about COM) | g | torque limit |
|---|---|---|---|---|---|---|---|---|---|
| 1 kg | 1 kg | 1 m | 2 m | 0.5 m | 1 m | 0.083 kg m² | 0.33 kg m² | 9.81 m/s² | ±20 N m |

Two rigid links, a free shoulder joint and a motor at the elbow, no friction (as in
our model). Gazebo integrates the motion itself with its own physics engine
(DART, 1 ms step); it never uses our equations of motion.

The controller is our MATLAB code ported to Python, running as a ROS 2 node that
reads the joint angles from Gazebo and sends back the elbow torque:

- **Phase 3 LQR** at (π,0), (0,π) and (π,π), with the same Q and R as `p3_design.m`.
- **Phase 4 swing-up** (`swingup_batch.m`): energy pumping with gains k = [20 10 10],
  handing over to the upright LQR once V = eᵀSe < 10 (`p4_rho.m`).

## 2. How we verified it

We checked at three levels, each against the one before:

1. **The Python port against MATLAB.** Same equations, same start, no delay.
2. **A model prediction for every scenario.** The ported controller on our
   equations of motion, with a 2 ms control delay to stand in for the ROS loop.
3. **Gazebo.** Each scenario run in the simulator, filmed, logged, and checked
   automatically: a run "holds" if it ends within 0.02 of the target state
   (the same test as `closed_loop_batch.m`).

## 3. Results

### 3.1 The Python port reproduces MATLAB exactly

| | MATLAB | Python port |
|---|---|---|
| Upright LQR gain K | [−266.1 −107.3 −115.0 −54.3] | [−266.1 −107.3 −115.0 −54.3] |
| Swing-up from q1 = 0.001 rad: LQR takes over at | 6.61 s | 6.61 s |

### 3.2 Phase 3: LQR at the three equilibria (cases from `p3_response.m`)

| Case | Phase 3 report | Gazebo |
|---|---|---|
| Upright (π,0), start 0.07 rad off | Recovers; first torque 18.6 N m, just under the limit | **Recovers** (final error 2.4×10⁻⁵); peak torque 18.7 N m, never at the limit |
| Upright (π,0), start 0.12 rad off | Falls; motor stuck at the limit for most of the run | **Falls**; at the limit for 5.2 of 6 s |
| (0,π), start (0.5, 2.5) rad off | Recovers; torque saturates only for the first 0.21 s | **Recovers** (final error 2.9×10⁻⁶); at the limit for 0.21 s |
| (π,π), start (0.3, 0.3) rad off | Recovers; peak torque only 3.2 N m; settles in about 4 s | **Recovers** (final error 3.7×10⁻⁶); peak torque 3.26 N m; settled by about 4 s |

The 0.07 rad and 0.12 rad cases sit either side of the upright's 0.089 rad safe
radius from the Phase 3 region-of-attraction grid, and Gazebo puts them on the
same sides.

### 3.3 Phase 4: swing-up and pumping only

| Case | Phase 4 report | Model (Python, 2 ms delay) | Gazebo |
|---|---|---|---|
| Swing-up + LQR | Holds upright; handover at 6.61 s, and 2.5–17.9 s over 20 random small starts | Holds; handover at 6.66 s | **Holds** (final error 3.6×10⁻⁸); handover at 6.88–10.34 s over five runs |
| Pumping only (no LQR) | Never stays up; energy 24.24 ± 0.10 J (target 24.53 J); closest V = 4.1 | Never stays up; 24.26 ± 0.09 J; closest V = 5.3 | **Never stays up**; 24.30 ± 0.11 J; closest V = 5.1 |

The handover time changes from run to run in Gazebo (6.89, 10.30, 6.88, 10.34 and
7.06 s). This is expected: the swing-up passes near the top several times before
V drops below 10, and which pass gets caught depends on tiny differences in timing.
Our own Phase 4 sweep showed the same spread from random small starts (2.5–17.9 s),
and every Gazebo handover falls inside it. Once caught, the acrobot stayed upright
in every run.

### 3.4 Push test (new; not in the reports)

With the acrobot balanced upright by the LQR, we hit the shoulder with impulses of
increasing size, waiting 4 s of balance between pushes. Each push is applied inside
Gazebo as a torque on link 1 for exactly one physics step, and the impulse the arm
actually received is measured back from the jump in the shoulder's generalized
momentum p1 = M11·q̇1 + M12·q̇2 (the elbow torque cannot change p1, so the jump
is the push alone).

On our model the upright LQR recovers from shoulder impulses up to about
**0.75 N m s** (0.77 with a 2 ms control delay, 0.73 with 20 ms), so we pushed with
three impulses below that and one above:

| Push | Measured in Gazebo | Model predicts | Gazebo |
|---|---|---|---|
| 0.20 N m s | 0.20 | recovers | **Recovered** in 1.9 s |
| 0.40 N m s | 0.40 | recovers | **Recovered** in 2.2 s |
| 0.60 N m s | 0.60 | recovers | **Recovered** in 1.9 s |
| 0.95 N m s | 0.95 | falls | **Fell**; the swing-up then caught it again within about 4 s, and it stayed up for the rest of the run |

### 3.5 No control

Released from (1.0, 0.5) rad with zero torque, the acrobot keeps swinging without
settling, as expected with no friction.

## 4. What this shows, and what it does not

**It shows that:**

- Our equations of motion and parameters describe the same system that an
  independent physics engine simulates: the controllers designed on them behave
  the same way in Gazebo, down to the peak torques and saturation times.
- The controllers still work inside a real software loop (ROS 2 messages at about
  1 kHz, with gaps of up to 11 ms), not only in an ideal simulation with an exact
  1 ms update. On our model the swing-up still works with up to 10 ms of delay.
- The upright LQR rejects pushes up to a measured size, and the swing-up recovers
  the acrobot when a push is too big.

**It does not show:**

- How a physical acrobot would behave. Gazebo uses the same idealised parameters,
  with no friction, motor dynamics, sensor noise or backlash.
- An exact handover time: that varies from run to run (see 3.3).
- The push threshold is our model's prediction, not a number from the reports. The
  reports give the upright's region in terms of starting angles (0.089 rad) and
  shoulder velocity alone (0.10 rad/s); a shoulder push changes both velocities at
  once, so it is a different direction in the state space.

## 5. Problems we found along the way

- **Pushes stretched by message timing.** The first push test used 20 ms torque
  pulses sent over ROS. Gazebo recovered 10 and 20 N m pulses but fell at 30 N m,
  where the model recovers (its limit was about 37 N m). The logs showed why: joint
  states sometimes arrive in bursts (27–38 per 50 ms instead of 50), and the message
  ending each pulse arrived late, so the arm got a larger kick than intended (after
  the 45 N m pulse, the shoulder was moving at 1.07 rad/s instead of the model's
  0.90). Applying each push as a one-step impulse inside Gazebo fixed this: the
  measured impulses now match the requested ones exactly.
- **Starting exactly at rest.** Gazebo starts the hanging acrobot with exactly zero
  state, where the pumping law does nothing (as the Phase 4 report notes). The MATLAB
  runs start at q1 = 0.001 rad; in Gazebo the swing-up starts with a 0.5 N m elbow
  torque for 0.05 s instead.

## 6. Reproducing these results

See [`README.md`](README.md). In short: open this `gazebo` folder in VS Code, reopen
it in the dev container, then run `ros2 run acrobot_gazebo run_all.sh`. It runs all
8 scenarios (about 5 minutes) and rewrites `results/`, including
`results/README.md`, which compares Gazebo, the model and MATLAB for each scenario.
