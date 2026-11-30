# Acrobot Project: Systems Thinking (EC5.202)

Modelling, analysis and control of the Acrobot, a two-link pendulum with a motor at the elbow only.

**Team:** Ashay Tiwari (2025102037), Ridhim Mittal (2025102075), Aditya Narayan Gaur (2025102104), Mohammad Dhilawala (2025112002)

## Contents

| Folder | What's inside |
|---|---|
| `final_report/` | Final-report parts, one folder per phase (`phase1/` and `phase2/` done so far), to be combined later. Read `final_report/CHANGES.md` before editing |
| `report/` | Earlier full report covering Phases 1–4 (PDF and Word) |
| `code/` | MATLAB code that regenerates every number and figure in the report; see `code/README.md` |
| `phase1/` | Phase 1 modelling report as submitted (PDF and LaTeX source) |
| `course_material/` | Project handout and the Phase 1 helper (nonlinear model) |

## Running the code

Requires MATLAB R2020a or newer with the Control System Toolbox. From the `code` folder:

```matlab
run_all      % Phase 2: stability analysis
run_phase3   % Phase 3: LQR control around equilibria
run_phase4   % Phase 4: swing-up
```

## Building the Phase 1 report

```
cd phase1
pdflatex Acrobot_Phase1_Report.tex
```

## Building the final-report parts

```
cd final_report/phase1
latexmk -pdf Acrobot_Phase1_Report.tex
```
