# Acrobot: analysis and control (Systems Thinking EC5.202)

MATLAB code for the acrobot project: a two-link pendulum with a motor at the elbow and none at the shoulder. It regenerates every number and figure in the report (`Acrobot_Report.pdf`).

Team: Ashay Tiwari (2025102037), Ridhim Mittal (2025102075), Aditya Narayan Gaur (2025102104), Mohammad Dhilawala (2025112002).

## Requirements

- MATLAB R2020a or newer (uses `exportgraphics`, `xline`/`yline`, local functions in scripts)
- Control System Toolbox (`ss`, `tf`, `pole`, `zero`, `ctrb`, `obsv`, `rlocus`, `lqr`)

## How to run

Open MATLAB in the `code` folder and run, in this order:

```matlab
run_all      % Phase 2: stability analysis            (about 1 min)
run_phase3   % Phase 3: LQR control around equilibria (a few min)
run_phase4   % Phase 4: swing-up                      (1-2 min)
```

Each script prints its results to the Command Window and saves its figures to `figures/`. `run_phase3` and `run_phase4` also write `p3_gains.mat` and `p4_lqr.mat`, which later scripts read.

## Files

| File | What it does |
|---|---|
| `params.m` | Physical constants and the four torque-free equilibria |
| `acrobot_M.m` | Inertia matrix M(q) |
| `acrobot_dyn.m` | Full nonlinear dynamics dx/dt = f(x, τ), torque clipped to ±20 N·m |
| `acrobot_energy.m` | Total energy (kinetic + potential) |
| `linearize_eq.m` | Linear model (A, B) about an equilibrium |
| `joint_tfs.m` | Transfer functions τ → q1 and τ → q2 |
| `p2_stability.m` | Phase 2: eigenvalues, controllability/observability ranks, poles and zeros, verdicts |
| `p2_simulations.m` | Phase 2: nonlinear simulations (growth rates, hanging oscillation, resonance) |
| `p2_single_output.m` | Phase 2: single-angle P and PD feedback at the upright (root loci, sweeps, Routh test) |
| `angle_err.m` | State error x − x* with angles wrapped to (−π, π] |
| `closed_loop_batch.m` | Many saturated closed-loop runs at once (RK4, 1 ms step) |
| `p3_design.m` | Phase 3: LQR gains and closed-loop poles at (π,0), (0,π), (π,π); effect of R |
| `p3_response.m` | Phase 3: nonlinear closed-loop responses with the 20 N·m torque limit |
| `p3_region.m` | Phase 3: how far from each equilibrium the controller still works |
| `swingup_batch.m` | Phase 4: energy-pumping law, LQR handover and simulation |
| `p4_rho.m` | Phase 4: handover threshold for the upright LQR |
| `p4_swingup.m` | Phase 4: swing-up run and pumping-only run |
| `p4_sweep.m` | Phase 4: gain sweep and robustness to the starting state |
| `run_all.m`, `run_phase3.m`, `run_phase4.m` | Run each phase's scripts in order |

## Expected results

Phase 2

| Equilibrium | eig(A) | Verdict |
|---|---|---|
| (0,0) | ±2.240j, ±6.101j | marginally stable |
| (0,π) | ±3.177, ±4.301j | unstable |
| (π,0) | ±2.240, ±6.101 | unstable |
| (π,π) | ±4.301, ±3.177j | unstable |

- Fitted growth rates (nonlinear): 3.166, 6.108, 4.310 for (0,π), (π,0), (π,π)
- Upright: P control never stable; PD impossible (Routh); best PD grid values +0.96 (q1), +2.29 (q2)

Phase 3 (LQR, R = 1)

| Equilibrium | K | Works in every direction up to |
|---|---|---|
| (π,0) | [−266.1 −107.3 −115.0 −54.3] | 0.089 rad |
| (0,π) | [6.3 53.7 6.3 14.5] | almost the whole ±π grid |
| (π,π) | [−55.8 45.2 −15.2 5.9] | 0.57 rad |

Phase 4 (gains k = [20 10 10], handover at V < 10)

- Swing-up succeeds, LQR takes over at t ≈ 6.6 s
- 6 of 18 gain sets succeed; failures spend 19–82 % of the time at the torque limit
- Chosen gains succeed from 20/20 random small starts

Random starts in `p4_rho.m` and `p4_sweep.m` use fixed seeds, so repeated runs give the same numbers.
