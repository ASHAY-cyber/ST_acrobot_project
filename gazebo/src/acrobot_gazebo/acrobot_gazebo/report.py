"""Collect results/<scenario>/summary.yaml into results/README.md, next to the
MATLAB result and the Python model's prediction for each scenario.

    ros2 run acrobot_gazebo acrobot_report [results_dir]
"""

import os
import sys

import yaml
from ament_index_python.packages import get_package_share_directory

from acrobot_gazebo.experiment import load_config, simulate


def _fmt_push(p):
    if not p:
        return ""
    return ", ".join(f"{r['impulse']:g} (measured {r.get('measured_impulse')}): {r['outcome']}" for r in p)


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    out = os.path.abspath(argv[0] if argv else "results")
    share = get_package_share_directory("acrobot_gazebo")
    cfg_path = os.path.join(share, "config", "acrobot.yaml")
    scen_path = os.path.join(share, "config", "scenarios.yaml")
    with open(scen_path) as fh:
        order = list(yaml.safe_load(fh))

    rows = []
    for name in order:
        f = os.path.join(out, name, "summary.yaml")
        if not os.path.exists(f):
            continue
        with open(f) as fh:
            g = yaml.safe_load(fh)
        cfg, scen = load_config(cfg_path, scen_path, name)
        m = simulate(cfg, scen).summary()
        rows.append((name, scen, g, m))

    lines = ["# Acrobot in Gazebo: results", "",
             "Each scenario was run in Gazebo with the project's controller (Phase 3 LQR, Phase 4 "
             "swing-up). *Model* is the same controller on the project's equations of motion "
             "(Python port of the MATLAB code, RK4, 2 ms control delay). PASS means the outcome "
             "matches the expectation (hold or fall; for the push test, which pushes are recovered).",
             "",
             "| Scenario | Expected | MATLAB result | Model | Gazebo | Final error | LQR handover (model / Gazebo) | Pushes in N m s (Gazebo) | Video |",
             "|---|---|---|---|---|---|---|---|---|"]
    n_pass = 0
    for name, scen, g, m in rows:
        n_pass += bool(g["PASS"])
        ho = ""
        if "lqr_handover_t" in g:
            ho = f"{m.get('lqr_handover_t')} s / {g.get('lqr_handover_t')} s"
        vid = f"[video]({name}/video.mp4)" if os.path.exists(os.path.join(out, name, "video.mp4")) else ""
        lines.append(f"| {name} | {scen.get('expect', 'hold')} | {scen.get('matlab', '')} | "
                     f"{'PASS' if m['PASS'] else 'FAIL'} | **{'PASS' if g['PASS'] else 'FAIL'}** | "
                     f"{g['final_state_error']:.3g} | {ho} | {_fmt_push(g.get('pushes'))} | {vid} |")
    lines += ["", f"**{n_pass} of {len(rows)} scenarios pass in Gazebo.**", "",
              "Plots: `<scenario>/plot.png`. Data: `<scenario>/log.csv` "
              "(t, q1, q2, q1dot, q2dot, elbow torque, push impulse, V, E, mode; written by each run, not kept in git).", ""]
    with open(os.path.join(out, "README.md"), "w") as fh:
        fh.write("\n".join(lines))
    print("\n".join(lines))
    print(f"\nwrote {os.path.join(out, 'README.md')}")


if __name__ == "__main__":
    main()
