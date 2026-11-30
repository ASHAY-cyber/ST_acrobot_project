# Acrobot in Gazebo: results

Each scenario was run in Gazebo with the project's controller (Phase 3 LQR, Phase 4 swing-up). *Model* is the same controller on the project's equations of motion (Python port of the MATLAB code, RK4, 2 ms control delay). PASS means the outcome matches the expectation (hold or fall; for the push test, which pushes are recovered).

| Scenario | Expected | MATLAB result | Model | Gazebo | Final error | LQR handover (model / Gazebo) | Pushes in N m s (Gazebo) | Video |
|---|---|---|---|---|---|---|---|---|
| p4_swingup | hold | LQR takes over and holds the upright (t = 6.6 s; 2.5-17.9 s over 20 random small starts) | PASS | **PASS** | 3.6e-08 | 6.66 s / 10.34 s |  | [video](p4_swingup/video.mp4) |
| p4_pump_only | fall | energy is regulated near Edes but the acrobot never stays up | PASS | **PASS** | 4.93 |  |  | [video](p4_pump_only/video.mp4) |
| p3_upright_007 | hold | recovers | PASS | **PASS** | 2.43e-05 |  |  | [video](p3_upright_007/video.mp4) |
| p3_upright_012 | fall | falls (outside the 0.089 rad region) | PASS | **PASS** | 44.5 |  |  | [video](p3_upright_012/video.mp4) |
| p3_0pi | hold | recovers | PASS | **PASS** | 2.87e-06 |  |  | [video](p3_0pi/video.mp4) |
| p3_pipi | hold | recovers | PASS | **PASS** | 3.71e-06 |  |  | [video](p3_pipi/video.mp4) |
| push_test | hold | model (same equations): 0.2, 0.4, 0.6 recover; 0.95 falls, then the swing-up catches it again | PASS | **PASS** | 2.04e-12 | 6.66 s / 7.06 s | 0.2 (measured 0.2): recovered, 0.4 (measured 0.4): recovered, 0.6 (measured 0.6): recovered, 0.95 (measured 0.95): fell | [video](push_test/video.mp4) |
| passive | fall | conservative swinging (no damping in the model) | PASS | **PASS** | 3.79 |  |  | [video](passive/video.mp4) |

**8 of 8 scenarios pass in Gazebo.**

Plots: `<scenario>/plot.png`. Data: `<scenario>/log.csv` (t, q1, q2, q1dot, q2dot, elbow torque, push impulse, V, E, mode; written by each run, not kept in git).
