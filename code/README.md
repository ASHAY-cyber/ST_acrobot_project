# Acrobot: analysis and control (Systems Thinking EC5.202)

MATLAB code for the acrobot project: a two-link pendulum with a motor at the elbow and none at the shoulder. It regenerates every number and figure in the phase reports in `final_report/`.

Team: Ashay Tiwari (2025102037), Ridhim Mittal (2025102075), Aditya Narayan Gaur (2025102104), Mohammad Dhilawala (2025112002).

## Requirements

- MATLAB R2020a or newer (uses `exportgraphics`, `xline`/`yline`, local functions in scripts)
- Control System Toolbox (`ss`, `tf`, `pole`, `zero`, `ctrb`, `obsv`, `lqr`)

## How to run

Open MATLAB in the code folder (`code/` in the repository, `codes/` in the submission zip) and run:

```matlab
run_all
```

This runs Phase 2, Phase 3 and Phase 4 in order. Each script prints its results to the Command Window and saves its figures to `figures/`. `p3_design` writes `p3_gains.mat` (read by `p3_response` and `p3_region`) and `p4_rho` writes `p4_lqr.mat` (read by `p4_swingup` and `p4_sweep`), so the order matters.

## Files

| File | What it does |
|---|---|
| `params.m` | Physical constants and the four torque-free equilibria |
| `acrobot_M.m` | Inertia matrix M(q) |
| `acrobot_dyn.m` | Full nonlinear dynamics dx/dt = f(x, τ), torque clipped to ±20 N·m |
| `linearize_eq.m` | Linear model (A, B) about an equilibrium, and the transfer functions τ → q1 and τ → q2 |
| `p2_stability.m` | Phase 2: eigenvalues, controllability/observability ranks, poles and zeros, verdicts |
| `p2_simulations.m` | Phase 2: nonlinear simulations (growth rates, linear vs nonlinear, hanging oscillation with its energy drift and frequencies, resonance); contains the energy function |
| `p2_single_output.m` | Phase 2: single-angle feedback at the upright (P-gain sweep, Routh test for PD) |
| `angle_err.m` | State error x − x* with angles wrapped to (−π, π] |
| `closed_loop_batch.m` | Many saturated closed-loop runs at once (RK4, 1 ms step) |
| `p3_design.m` | Phase 3: LQR gains and closed-loop poles at (π,0), (0,π), (π,π); effect of R |
| `p3_response.m` | Phase 3: nonlinear closed-loop responses with the 20 N·m torque limit |
| `p3_region.m` | Phase 3: how far from each equilibrium the controller still works, the effect of R, and the shoulder-velocity limit |
| `swingup_batch.m` | Phase 4: energy-pumping law, LQR handover and simulation |
| `p4_rho.m` | Phase 4: handover threshold for the upright LQR |
| `p4_swingup.m` | Phase 4: swing-up run and pumping-only run |
| `p4_sweep.m` | Phase 4: gain sweep and robustness to the starting state |
| `run_all.m` | Runs every phase's scripts in order |

## Expected results

Phase 2

| Equilibrium | eig(A) | Verdict |
|---|---|---|
| (0,0) | ±2.240j, ±6.101j | marginally stable |
| (0,π) | ±3.177, ±4.301j | unstable |
| (π,0) | ±2.240, ±6.101 | unstable |
| (π,π) | ±4.301, ±3.177j | unstable |

- Fitted growth rates (nonlinear): 3.166, 6.108, 4.310 for (0,π), (π,0), (π,π)
- Upright: P control never stable (best case only marginal, near k ≈ −14.7 with q1); PD impossible (Routh: n2 and n0 have opposite signs)

Phase 3 (LQR, R = 1)

| Equilibrium | K | Works in every direction up to |
|---|---|---|
| (π,0) | [−266.1 −107.3 −115.0 −54.3] | 0.089 rad (shoulder velocity alone: 0.10 rad/s) |
| (0,π) | [6.3 53.7 6.3 14.5] | almost the whole ±π grid |
| (π,π) | [−55.8 45.2 −15.2 5.9] | 0.57 rad |

Phase 4 (gains k = [20 10 10], handover at V < 10)

- Swing-up succeeds, LQR takes over at t ≈ 6.6 s
- 6 of 18 gain sets succeed; failures spend 19–82 % of the time at the torque limit
- Chosen gains succeed from 20/20 random small starts

Random starts in `p4_rho.m` and `p4_sweep.m` use fixed seeds, so repeated runs give the same numbers.

## Figures

The scripts make exactly the plots used in the reports. The table gives each plot's figure number in the final report, its name in the `code plots/` folder of the submission zip, and its file name in the phase report.

| Code (`figures/`) | Final report | Submission zip (`code plots/`) | Phase report |
|---|---|---|---|
| `p2_pzmaps.png` | Figure 2.1 | `Phase2_1_pole_zero_maps.png` | `phase2/figures/pzmaps.png` |
| `p2_unstable_growth.png` | Figure 2.2 | `Phase2_2_unstable_growth_rates.png` | `phase2/figures/growth_rates.png` |
| `p2_unstable_lin_vs_nonlin.png` | Figure 2.3 | `Phase2_3_linear_vs_nonlinear_fall.png` | `phase2/figures/unstable_lin_vs_nonlin.png` |
| `p2_hanging_small.png` | Figure 2.4 | `Phase2_4_hanging_small_oscillation.png` | `phase2/figures/hanging_small.png` |
| `p2_hanging_resonance.png` | Figure 2.5 | `Phase2_5_resonance_forcing.png` | `phase2/figures/resonance.png` |
| `p2_P_sweep.png` | Figure 2.6 | `Phase2_6_P_control_gain_sweep.png` | `phase2/figures/p_sweep.png` |
| `p3_responses.png` | Figure 3.1 | `Phase3_1_closed_loop_responses.png` | `phase3/figures/p3_responses.png` |
| `p3_roa_angles.png` | Figure 3.2 | `Phase3_2_region_of_attraction.png` | `phase3/figures/p3_roa_angles.png` |
| `p4_rho.png` | Figure 4.1 | `Phase4_1_handover_threshold.png` | `phase4/figures/p4_rho.png` |
| `p4_swingup.png` | Figure 4.2 | `Phase4_2_swingup_with_LQR.png` | `phase4/figures/p4_swingup.png` |
| `p4_pump_only.png` | Figure 4.3 | `Phase4_3_pumping_only.png` | `phase4/figures/p4_pump_only.png` |
| `p4_sweep.png` | Figure 4.4 | `Phase4_4_gain_sweep.png` | `phase4/figures/p4_sweep_plot.png` |

Phase report paths are under `final_report/`. The MATLAB Command Window screenshots in the reports (shown as Outputs 3.1–3.3, 4.1 and 4.2) were taken from the final run of `run_all` and match the code.
