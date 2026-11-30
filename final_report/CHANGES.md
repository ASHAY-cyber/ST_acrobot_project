# Final report: changes and conventions

Read this before you edit the final report in `final_report/`, whether you are a teammate or a Claude session working for one.

## What happened

The first version of the full report (`report/Acrobot_Report.pdf`, 37 pages, Phases 1–4, with the code in `code/`) was generated in one go. We checked its Phase 1 maths against the official "Phase 1 Solution and Phase 2 Helper" PDF, and the numbers were correct. Even so, we decided not to reuse it. We are rewriting the report phase by phase, so every line is something we can explain in the viva.

For now each phase is written as its own report in `final_report/phaseN/`, by different teammates. We will combine them into one final report later. Phase 1 is in `final_report/phase1/`: sections 1.1–1.5 are done, and linearisation and transfer functions are next.

The style rules below apply to every phase, so the parts match when we combine them.

Leave these folders as they are:

- `phase1/` is the Phase 1 report we submitted at the mid submission.
- `report/` and `code/` are the earlier version we are working from.

## Files

| Path | What it is |
|---|---|
| `final_report/phase1/Acrobot_Phase1_Report.tex` | Phase 1 source (LaTeX) |
| `final_report/phase1/Acrobot_Phase1_Report.pdf` | Compiled Phase 1 report |
| `final_report/phase1/figures/acrobot_angles.png` | Handout figure with θ₁, θ₂ relabelled as q₁, q₂ |

Build with `cd final_report/phase1 && latexmk -pdf Acrobot_Phase1_Report.tex`. Other phases go in `final_report/phase2/`, `phase3/` and `phase4/`. Reuse the Phase 1 preamble (fonts, double spacing, headings, captions) so the parts look the same. Figure 2 (the four equilibria) is drawn in TikZ inside the `.tex`.

## Changes Mohammad made to Phase 1

1. **Structure.** "Introduction" is unnumbered. Each phase is a numbered section ("1. Phase 1: Modelling") with numbered subsections (1.1 The system, 1.2 State variables, 1.3 Energy and the Lagrangian, 1.4 Equations of motion, 1.5 Equilibria).
2. **Introduction.** A short description of the acrobot and why it is underactuated, then a table of the four phases. No torque-limit value, no gymnast analogy, no sentence about MATLAB.
3. **Figure 1** is the figure from the project handout, with its θ₁ and θ₂ labels replaced by q₁ and q₂. Its caption only says it is from the handout.
4. **Parameter table.** No header labels, and no τmax row.
5. **State variables.** One sentence of justification (second-order equations, so angles plus velocities), then the state vector.
6. **Lagrangian.** Keep it short. Show the potential energy U, then T = ½ q̇ᵀ M(q) q̇, then L = T − U. Do not derive centre-of-mass positions or velocities, and do not write out the Euler–Lagrange equation.
7. **Equations of motion.** Write M(q), C(q, q̇)q̇, τg(q) and B only with the numbers substituted (no long symbolic forms). Show det M = 1.7729 − cos² q₂ ≥ 0.7729 > 0.
8. **Equilibria.** Only the four zero-torque equilibria, (0,0), (0,π), (π,0) and (π,π), with a table and a figure. The constant-torque family (any pose with |sin q₁| ≤ 2/3 can be held with torque) is deliberately left out for now. The handout says "find every equilibrium", so the team still needs to decide whether to add one short paragraph on it.

## Style rules

- Always say **link**, never "arm".
- Do not use bold run-in labels ("**Potential energy.** …"). Write normal sentences.
- Keep bullet lists to a minimum and sentences short. State each step; don't pad.
- Every claim needs a derivation, a number or a plot (handout rule).
- Use the handout's notation: q₁, q₂, τ, M(q), C(q, q̇), τg(q), B.
- The handout asks for a single-column, double-spaced report. The `.tex` uses `\doublespacing`; keep it.
- Anything written with AI help must be rewritten in our own words and be explainable by every teammate in the viva.

## Reference numbers for the next sections (verified)

These are for checking the linearisation and transfer-function sections when we write them. With x = [q₁, q₂, q̇₁, q̇₂]ᵀ, the linear model is δẋ = A δx + B̄ δτ, where A = [[0, I], [G, 0]], G = M*⁻¹K*, B̄ = [0, 0, b₁, b₂]ᵀ and b = M*⁻¹[0, 1]ᵀ.

| Equilibrium | G | b | eig(A) |
|---|---|---|---|
| (0,0) | [[−12.629, 12.693], [14.749, −29.612]] | [−3.015, 6.033] | ±j2.240, ±j6.101 |
| (0,π) | [[−12.629, 12.693], [10.509, 4.227]] | [−0.427, 0.858] | ±3.177, ±j4.301 |
| (π,0) | [[12.629, −12.693], [−14.749, 29.612]] | [−3.015, 6.033] | ±2.240, ±6.101 |
| (π,π) | [[12.629, −12.693], [−10.509, −4.227]] | [−0.427, 0.858] | ±4.301, ±j3.177 |

The (0,π) transfer functions match the official helper PDF:

- G₁(s) = (−0.4270 s² + 12.693) / (s⁴ + 8.4025 s² − 186.77)
- G₂(s) = (0.8578 s² + 6.346) / (s⁴ + 8.4025 s² − 186.77)
