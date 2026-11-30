# Acrobot Project: Systems Thinking (EC5.202)

Modelling, analysis and control of the Acrobot, a two-link pendulum with a motor at the elbow only.

**Team NR:** Ashay Tiwari (2025102037), Ridhim Mittal (2025102075), Aditya Narayan Gaur (2025102104), Mohammad Dhilawala (2025112002)

## Contents

| Folder | What's inside |
|---|---|
| `final_report/` | **Final report**: `Acrobot_Final_Report.pdf` (all four phases in one document), built from the phase reports in `phase1/` to `phase4/`. Read `final_report/CHANGES.md` before editing |
| `report/` | Earlier full report covering Phases 1–4 (PDF and Word) |
| `code/` | MATLAB code that regenerates every number and figure in the report; see `code/README.md` |
| `gazebo/` | The acrobot simulated in Gazebo with our Phase 3 and 4 controllers: videos, plots and a check of every result against the reports; see `gazebo/RESULTS.md` |
| `phase1/` | Phase 1 modelling report as submitted (PDF and LaTeX source) |
| `course_material/` | Project handout and the Phase 1 helper (nonlinear model) |

## Running the code

Requires MATLAB R2020a or newer with the Control System Toolbox. From the `code` folder:

```matlab
run_all      % runs Phase 2 (stability), Phase 3 (LQR control) and Phase 4 (swing-up)
```

## Running the Gazebo simulation

See `gazebo/README.md`. In short: open the `gazebo` folder in VS Code, reopen it in the dev container, and run `ros2 run acrobot_gazebo run_all.sh`.

## Building the Phase 1 report

```
cd phase1
pdflatex Acrobot_Phase1_Report.tex
```

## Building the final report

Edit the phase reports, then combine and build:

```
cd final_report
python3 build_final.py
latexmk -pdf Acrobot_Final_Report.tex
```

A single phase can still be built on its own, for example:

```
cd final_report/phase1
latexmk -pdf Acrobot_Phase1_Report.tex
```
