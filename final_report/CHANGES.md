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
9. **Equilibria.** The four zero-torque equilibria (0,0), (0,π), (π,0) and (π,π) get a table and a figure. A short paragraph then covers the constant-torque family (|sin q₁| ≤ 2/3, |τ*| ≤ 9.81 N·m), because the handout says "find every equilibrium". Only the four torque-free ones are linearised.

## Style rules

- Always say **link**, never "arm".
- Do not use bold run-in labels ("**Potential energy.** …"). Write normal sentences.
- Keep bullet lists to a minimum and sentences short. State each step; don't pad.
- Every claim needs a derivation, a number or a plot (handout rule).
- Use the handout's notation: q₁, q₂, τ, M(q), C(q, q̇), τg(q), B.
- The handout asks for a single-column, double-spaced report. The `.tex` uses `\doublespacing`; keep it.
- Anything written with AI help must be rewritten in our own words and be explainable by every teammate in the viva.
- Plots are **Figures**. MATLAB Command Window screenshots are **Outputs** (Output 1, 2, …) and the swing-up diagram is a **Flowchart**, each numbered on its own. They use the caption types `termout` and `flowchart`, declared with `\DeclareCaptionType` after the `caption` package. Refer to them as `Output~\ref{…}` and `Flowchart~\ref{…}`.
- No filler sentences about how we felt ("surprisingly", "the good news", "finally done"). Every sentence should state a step, a number or a reason.

## Linearisation and transfer functions (sections 1.6 and 1.7)

- Same short style. Three aligned equations show what happens to each term (M frozen at M*, C q̇ dropped, gravity becomes K* δq). The upright (π, 0) is the worked example, and a table gives K*, G and b for all four equilibria.
- The linear model is written δq̈ = G δq + b δτ, with G = (M*)⁻¹K* and b = (M*)⁻¹B. (The helper PDF calls this matrix F.)
- Transfer functions are written Q₁(s)/T(s) and Q₂(s)/T(s), not G₁(s) and G₂(s), so they don't clash with the matrix G. Later phases should use the same notation.
- Transfer functions come from (s²I − G)Q(s) = b T(s). Only the upright is shown in the text; a table gives all four, with their poles. The (0, π) result matches the helper PDF.
- These sections were later simplified: the general K* matrix and the general transfer-function formula were removed, and A is written in block form [[0, I], [G, 0]].

## Phase 2 (stability)

- Keep it plot-led and simple: short text, four plots only, and no solver jargon (say "we simulate in MATLAB", not ode45 and tolerances).
- 2.1: eigenvalues of A = transfer-function poles. Positive real part means unstable; ±jω means it swings forever (marginal), but it is not BIBO stable (resonance). No zero cancels a pole, so the two tests agree.
- 2.2: one table of poles, zeros and two verdicts (state space and BIBO). Only (0, 0) is stable, and only marginally; no equilibrium is BIBO stable.
- 2.3: four plots: the growth-rate check on a log scale (slopes match the eigenvalues within 0.4 %, with a table), the fall from 0.01 rad (linear vs nonlinear), hanging from 0.05 rad (angles only), and resonance at 2.240 rad/s.
- 2.4: P fails because the closed loop has only even powers of s (one sweep plot). PD fails because n₂ and n₀ have opposite signs. The cause is a right-half-plane zero (2.052 / 2.293) next to the unstable pole 2.240, which leads to full-state feedback in Phase 3. One sentence notes that an observer-based controller could work in principle (each angle alone is observable), but it would be very sensitive.
- 2.2 also shows the pole-zero maps, kept because they are easy to explain.
- Removed on purpose, to keep it simple: the energy/FFT panels, the 1 rad hanging run, the root loci, and the PD heat map. The originals are in `code/figures/` if needed.

## Review fixes (30 Nov 2026)

- Phases 3 and 4: MATLAB screenshots relabelled as Outputs and the flowchart as Flowchart 1; all references updated.
- Phase 3, section 3.5: the failing starts at (0, π) are six starts at δq₁ = ±π, δq₂ ≈ 0 (the (π, π) pose), not "two corner points". The text now says why they fail (the wrapped error flips sign half a turn from the target).
- Phase 3, section 3.1: LQR's stability guarantee now states its conditions (controllable, Q positive definite, R > 0) and that MATLAB's `lqr` solves the Riccati equation.
- Phase 3 and 4: filler sentences removed; no numbers or results changed.
- Phase 3 (the (0, π) failures) and Phase 4 (the energy spikes): both paragraphs reworded in plainer language; same facts and numbers.
- Phase 2, section 2.3: the hanging-position paragraph now quotes the energy drift (< 3 × 10⁻¹¹ J) and the two frequencies (2.240, 6.101 rad/s). These numbers are printed by `p2_simulations`; the figure itself shows only the angles.
- Phase 4, section 4.5: added the explanation of the two energy spikes in the swing-up plot (torque saturation while link 1 passes the bottom fast).
- Phase 4 conclusion: mentions the constant-torque equilibria from Phase 1 and says the swing-up result is in simulation.
- Phase 1 overview table: Phase 3 holds the acrobot at the upright and at the two other unstable equilibria (it said "one other").
- Phase 3, section 3.1: the controllability matrix uses $\bar B$ (the linear-model input from Phase 1), not $B$.

## Code kept in sync with the reports (30 Nov 2026)

`code/` now makes only the plots the reports use. Removed: the 1 rad hanging run (`p2_hanging_large`), the root loci (`p2_rootlocus`), the PD gain sweep (`p2_PD_sweep`) and the upright angle–velocity map (`p3_roa_upright_velocity`). The shoulder-velocity calculation stays, because Phase 3 quotes its result (0.10 rad/s). The hanging-position plot now shows only the angles, like the report; the energy drift and frequencies are still printed. `p3_design` now prints the minimum upright gain it computes (about 231 N·m/rad) instead of a fixed "232". If the code changes again, keep it matching the reports.

## Combined final report (30 Nov 2026)

`final_report/Acrobot_Final_Report.tex` / `.pdf` (31 pages) joins the four phases: title page, contents, Introduction, Phases 1–4, Conclusion, and Appendix A at the very end. It is generated by `final_report/build_final.py`, which copies each phase's text unchanged and only adds the title page, contents and page breaks. Don't edit the combined `.tex` by hand: change the phase report, then run

```
cd final_report
python3 build_final.py
latexmk -pdf Acrobot_Final_Report.tex
```

In the combined report, figures, tables, Outputs, the flowchart and equations are numbered by phase: Figure 2.3 is the third figure of Phase 2, Output 4.1 the first Output of Phase 4, equation (3.5) the fifth equation of Phase 3. The Introduction's table of phases is unnumbered, since it comes before Phase 1. (Changed 1 Dec 2026; before that they were numbered 1, 2, 3, … through the whole document.)

## Combined report layout (30 Nov 2026)

These changes are made by `build_final.py`, so they only affect the combined report; the phase reports are unchanged.

- New cover page: "SYSTEMS THINKING COURSE PROJECT 2026" in Avant Garde, then "Self-Balancing Acrobot", the names and roll numbers, and a meme, on a faded floral background (`final_report/cover/`). The subject code, IIIT Hyderabad and the date were removed from the cover.
- Each phase opens on a new page with a large "PHASE n" heading above its first section.
- The top-left page header reads "Self-Balancing Acrobot".
- In the combined report, figures, tables, Outputs and the flowchart use `[htbp]` instead of `[H]`, so pages are not left half empty. Only the pages just before a new phase or the Conclusion can be part-empty.
- A last "THE END" page with the same background as the cover and a picture.

## Numbering by phase and two missing references (1 Dec 2026)

- Combined report: figures, tables, Outputs, the flowchart and equations are numbered by phase (Figure 2.3, Table 3.1, Output 4.2, equation (1.5)), set in `build_final.py` with `\counterwithin{…}{section}`.
- Every figure is now referred to in the text: Phase 2 cites the pole–zero maps next to the stability table, and Phase 3 cites the region-of-attraction grids where the safe radius is defined.
- `code/README.md` lists each plot with its figure number in the final report and its name in the submission zip's `code plots/` folder.

## Team name (1 Dec 2026)

- Our team name is Team NR. It is on the final report's cover (between the title and the names, set in `build_final.py`) and in the repo README.
