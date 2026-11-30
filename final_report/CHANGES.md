# Final report: changes and conventions

Read this before you edit the final report in `final_report/`, whether you are a teammate or a Claude session working for one.

## What happened

The first version of the full report (`report/Acrobot_Report.pdf`, 37 pages, Phases 1–4, with the code in `code/`) was generated in one go. We checked its Phase 1 maths against the official "Phase 1 Solution and Phase 2 Helper" PDF, and the numbers were correct. Even so, we decided not to reuse it. We are rewriting the report phase by phase, so every line is something we can explain in the viva.

For now each phase is written as its own report in `final_report/phaseN/`, by different teammates. We will combine them into one final report later. Phase 1 is complete in `final_report/phase1/` (sections 1.1–1.7 plus Appendix A). Phase 2 is complete in `final_report/phase2/` (sections 2.1–2.4). When the phases are combined, Appendix A goes at the very end of the final report.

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
| `final_report/phase1/figures/equilibria_hand.png` | Figure 2, the four equilibria, hand-drawn by Mohammad |
| `final_report/phase1/figures/appendix_page*.png` | Mohammad's handwritten derivations (Appendix A) |
| `final_report/phase2/Acrobot_Phase2_Report.tex` / `.pdf` | Phase 2 report |
| `final_report/phase2/figures/*.png` | Phase 2 plots, from the team's MATLAB scripts in `code/` |

Build with `cd final_report/phase1 && latexmk -pdf Acrobot_Phase1_Report.tex`. Other phases go in `final_report/phase2/`, `phase3/` and `phase4/`. Reuse the Phase 1 preamble (fonts, double spacing, headings, captions) so the parts look the same. Figure 2 (the four equilibria) is drawn in TikZ inside the `.tex`.

## Changes Mohammad made to Phase 1

1. **Structure.** "Introduction" is unnumbered. Each phase is a numbered section ("1. Phase 1: Modelling") with numbered subsections (1.1 The system, 1.2 State variables, 1.3 Energy and the Lagrangian, 1.4 Equations of motion, 1.5 Equilibria).
2. **Introduction.** A short description of the acrobot and why it is underactuated, then a table of the four phases. No torque-limit value, no gymnast analogy, no sentence about MATLAB.
3. **Figure 1** is the figure from the project handout, with its θ₁ and θ₂ labels replaced by q₁ and q₂. Its caption only says it is from the handout.
4. **Parameter table.** No header labels, and no τmax row.
5. **State variables.** One sentence of justification (second-order equations, so angles plus velocities), then the state vector.
6. **Lagrangian.** Keep it short. Show the potential energy U, then T = ½ q̇ᵀ M(q) q̇, then L = T − U. Do not derive centre-of-mass positions or velocities, and do not write out the Euler–Lagrange equation.
7. **Equations of motion.** Write M(q), C(q, q̇)q̇, τg(q) and B only with the numbers substituted (no long symbolic forms). Show det M = 1.7729 − cos² q₂ ≥ 0.7729 > 0.
8. **Figures and appendix.** Figure 2 (the four equilibria) is Mohammad's own drawing, with link 2 drawn twice as long as link 1. Appendix A holds his handwritten working for M, det M and the linearisation at the upright; the text points to it.
9. **Equilibria.** Only the four zero-torque equilibria, (0,0), (0,π), (π,0) and (π,π), with a table and a figure. The constant-torque family (any pose with |sin q₁| ≤ 2/3 can be held with torque) is deliberately left out for now. The handout says "find every equilibrium", so the team still needs to decide whether to add one short paragraph on it.

## Style rules

- Always say **link**, never "arm".
- Do not use bold run-in labels ("**Potential energy.** …"). Write normal sentences.
- Keep bullet lists to a minimum and sentences short. State each step; don't pad.
- Every claim needs a derivation, a number or a plot (handout rule).
- Use the handout's notation: q₁, q₂, τ, M(q), C(q, q̇), τg(q), B.
- The handout asks for a single-column, double-spaced report. The `.tex` uses `\doublespacing`; keep it.
- Anything written with AI help must be rewritten in our own words and be explainable by every teammate in the viva.

## Linearisation and transfer functions (sections 1.6 and 1.7)

- Same short style. Three aligned equations show what happens to each term (M frozen at M*, C q̇ dropped, gravity becomes K* δq). The upright (π, 0) is the worked example, and a table gives K*, G and b for all four equilibria.
- The linear model is written δq̈ = G δq + b δτ, with G = (M*)⁻¹K* and b = (M*)⁻¹B. (The helper PDF calls this matrix F.)
- Transfer functions are written Q₁(s)/T(s) and Q₂(s)/T(s), not G₁(s) and G₂(s), so they don't clash with the matrix G. Later phases should use the same notation.
- Transfer functions come from (s²I − G)Q(s) = b T(s). Only the upright is shown in the text; a table gives all four, with their poles. The (0, π) result matches the helper PDF.
- These sections were later simplified: the general K* matrix and the general transfer-function formula were removed, and A is written in block form [[0, I], [G, 0]].

## Phase 2 (stability)

- Keep it plot-led: short text, every claim tied to a table or figure.
- 2.1: the two tests (eigenvalues of A, and poles for BIBO), and why they agree (no zero cancels a pole).
- 2.2: one table of poles, zeros and verdict, plus the pole-zero maps. Only (0, 0) is stable, and only marginally.
- 2.3: nonlinear simulations with `ode45` (RelTol 1e-10, AbsTol 1e-12): growth rates within 0.4 %, linear vs nonlinear from 0.01 rad, hanging at 0.05 rad and 1 rad (energy conserved, FFT peaks at 2.240 and 6.101 rad/s), and resonance at 2.240 rad/s.
- 2.4: at the upright, P feedback fails because the closed-loop polynomial has only even powers (best case k ≈ −14.7 on q₁ is only marginal). PD fails because n₂ and n₀ have opposite signs (Routh). The reason is a right-half-plane zero (2.052 / 2.293) next to the unstable pole 2.240. This leads to full-state feedback in Phase 3.

