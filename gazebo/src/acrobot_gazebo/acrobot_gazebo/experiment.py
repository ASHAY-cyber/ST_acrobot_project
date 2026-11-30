"""Scenario logic shared by the Gazebo controller node and the offline predictor:
start-up kick, push schedule, logging, pass/fail and the summary plot."""

import csv
import math
import os

import numpy as np
import yaml

from acrobot_gazebo.acrobot_control import AcrobotController, Params, angle_err, dynamics, wrap


def _num(v):
    if isinstance(v, (int, float)):
        return float(v)
    return float(eval(str(v), {"__builtins__": {}}, {"pi": math.pi}))


def load_config(cfg_path, scen_path, name):
    with open(cfg_path) as fh:
        cfg = yaml.safe_load(fh)
    with open(scen_path) as fh:
        scen = yaml.safe_load(fh)
    if name not in scen:
        raise KeyError(f"unknown scenario '{name}'. Available: {', '.join(scen)}")
    s = dict(scen[name])
    s["name"] = name
    s["start"] = [_num(v) for v in s.get("start", [0, 0])]
    if "eq" in s:
        s["eq"] = [_num(v) for v in s["eq"]]
    return cfg, s


class Experiment:
    SETTLED_V = 1e-2      # "balanced" means V below this

    def __init__(self, cfg, scen):
        self.cfg, self.scen = cfg, scen
        c = cfg.get("controller", {})
        self.P = Params(cfg["acrobot"])
        kind = scen.get("controller", "swingup")
        self.ctrl = AcrobotController(
            self.P, kind=kind,
            eq=scen.get("eq", (math.pi, 0.0)),
            Q=scen.get("Q", c.get("Q", [10, 10, 1, 1])),
            R=scen.get("R", c.get("R", 1.0)),
            gains=c.get("gains", [20, 10, 10]),
            rho=c.get("rho", 10.0),
            tau_max=c.get("tau_max", 20.0),
            recatch=scen.get("recatch", False),
        )
        at_rest_bottom = all(abs(wrap(q)) < 1e-9 for q in scen["start"])
        self.kick = (kind in ("swingup", "pump")) and at_rest_bottom
        self.kick_torque = float(c.get("kick_torque", 0.5))
        self.kick_duration = float(c.get("kick_duration", 0.05))
        self.duration = float(scen.get("duration", 20))

        self.pushes = [float(p) for p in scen.get("pushes", [])]
        self.settle = float(scen.get("settle", 4.0))
        self.push_i = 0
        self.settled_since = None
        self.push_results = []          # dicts: torque, t, outcome
        self.pending = None             # push being evaluated

        self.t0 = None
        self.t_first_catch = None
        self.rows = []
        self.done = False

    # ------------------------------------------------------------------ step
    def step(self, t_abs, x):
        """x: absolute [q1, q2, q1dot, q2dot].
        Returns (tau_elbow, push_impulse, status, t, V, E); push_impulse is nonzero on one step."""
        if self.t0 is None:
            self.t0 = t_abs
        t = t_abs - self.t0
        tau, V, E = self.ctrl.compute(x)
        status = self.ctrl.status()
        if self.ctrl.caught and self.t_first_catch is None and self.ctrl.kind == "swingup":
            self.t_first_catch = t
        if self.kick and t < self.kick_duration and not self.ctrl.caught:
            tau, status = self.kick_torque, "kick"

        push = self._push_logic(t, V)
        if push != 0.0:
            status = "PUSH"
        self.rows.append((t, *x, tau, push, V, E, status))
        if t >= self.duration:
            self.done = True
        return tau, push, status, t, V, E

    def _push_logic(self, t, V):
        """Returns the shoulder impulse (N m s) to apply at this step, else 0."""
        if not self.pushes:
            return 0.0
        settled = self.ctrl.caught and V < self.SETTLED_V
        if settled:
            if self.settled_since is None:
                self.settled_since = t
        else:
            self.settled_since = None

        # evaluate the last push
        if self.pending is not None and t > self.pending["t"]:
            if not self.ctrl.caught:
                self.pending["outcome"] = "fell"
                self.push_results.append(self.pending)
                self.pending = None
            elif self.settled_since is not None and t - self.settled_since > 1.0 \
                    and self.settled_since > self.pending["t"] + 0.05:
                self.pending["outcome"] = "recovered"
                self.pending["recovery_time"] = round(self.settled_since - self.pending["t"], 2)
                self.push_results.append(self.pending)
                self.pending = None

        # next push
        if (self.pending is None and self.push_i < len(self.pushes)
                and self.settled_since is not None and t - self.settled_since >= self.settle):
            J = self.pushes[self.push_i]
            self.pending = {"impulse": J, "t": round(t, 3)}
            self.push_i += 1
            self.settled_since = None
            return J
        return 0.0

    def measured_impulses(self):
        """Shoulder impulse actually received, from the jump in the generalized momentum
        p1 = M11*q1dot + M12*q2dot. Only gravity (tiny near upright) and the push change p1:
        the elbow torque does not enter its equation."""
        if not self.rows:
            return []
        a = np.array([r[:9] for r in self.rows], dtype=float)
        t = a[:, 0]
        c2 = np.cos(a[:, 2])
        P = self.P
        M11 = P.I1 + P.I2 + P.m1 * P.lc1 ** 2 + P.m2 * (P.l1 ** 2 + P.lc2 ** 2 + 2 * P.l1 * P.lc2 * c2)
        M12 = P.I2 + P.m2 * (P.lc2 ** 2 + P.l1 * P.lc2 * c2)
        p1 = M11 * a[:, 3] + M12 * a[:, 4]
        dp = np.diff(p1)
        out = []
        for r in self.push_results + ([self.pending] if self.pending else []):
            # the push may land a little after it was requested: take the first big jump
            w = np.where((t[1:] >= r["t"] - 1e-6) & (t[1:] < r["t"] + 5.0)
                         & (np.abs(dp) > 0.5 * abs(r["impulse"])))[0]
            if len(w) == 0:
                out.append(0.0)
                continue
            k = w[0]
            # include the next state too, in case the jump was split across two messages
            jump = dp[k] + (dp[k + 1] if k + 1 < len(dp) and t[k + 2] - t[k + 1] < 0.003 and
                            abs(dp[k + 1]) > 0.05 * abs(r["impulse"]) else 0.0)
            r["landed_after"] = round(float(t[k + 1] - r["t"]), 3)
            out.append(round(float(jump), 3))
        return out

    # ------------------------------------------------------------- results
    def summary(self):
        if not self.rows:
            return {"scenario": self.scen["name"], "error": "no data"}
        a = np.array([r[:9] for r in self.rows], dtype=float)
        t, X, tau, V, E = a[:, 0], a[:, 1:5], a[:, 5], a[:, 7], a[:, 8]
        xs = self.ctrl.xs
        err = float(np.linalg.norm(angle_err(X[-1], xs)))
        held = err < 0.02
        expect = self.scen.get("expect", "hold")
        passed = held if expect == "hold" else not held
        if self.pushes:
            thr = float(self.scen.get("push_threshold", float("inf")))
            meas = self.measured_impulses()
            for r, m in zip(self.push_results, meas):
                r["measured_impulse"] = m
            want = ["recovered" if p < thr else "fell" for p in self.pushes]
            got = [r["outcome"] for r in self.push_results]
            arrived = all(m is not None and abs(m - r["impulse"]) < 0.2 * r["impulse"]
                          for r, m in zip(self.push_results, meas))
            passed = passed and got == want and arrived
        tau_max = self.ctrl.tau_max
        last5 = t > t[-1] - 5.0
        out = {
            "scenario": self.scen["name"],
            "title": self.scen.get("title", ""),
            "controller": self.ctrl.kind,
            "equilibrium": [round(float(v), 4) for v in xs[:2]],
            "start": [round(v, 4) for v in self.scen["start"]],
            "sim_time": round(float(t[-1]), 2),
            "expected": expect,
            "final_state_error": float(f"{err:.3g}"),
            "held_equilibrium": bool(held),
            "PASS": bool(passed),
            "matlab_result": self.scen.get("matlab", ""),
            "peak_torque": round(float(np.max(np.abs(tau))), 2),
            "time_at_torque_limit_s": round(float(np.sum(np.abs(tau) >= tau_max - 1e-6) * np.median(np.diff(t))), 2),
            "control_rate_hz": round(float(1.0 / np.median(np.diff(t))), 1),
        }
        if self.ctrl.kind in ("swingup", "pump"):
            out["Edes"] = round(self.ctrl.Edes, 3)
            out["mean_energy_last_5s"] = round(float(np.mean(E[last5])), 3)
        if self.ctrl.kind == "swingup":
            out["lqr_handover_t"] = None if self.t_first_catch is None else round(self.t_first_catch, 2)
            out["catches"] = self.ctrl.n_catches
        if self.pushes:
            out["pushes"] = self.push_results
            out["pushes_not_reached"] = self.pushes[len(self.push_results):]
            if self.pending is not None:
                # requested but never resolved: e.g. it never reached Gazebo
                out["push_unresolved"] = dict(self.pending, measured_impulse=meas[-1] if meas else None)
        return out

    def save(self, out_dir):
        os.makedirs(out_dir, exist_ok=True)
        with open(os.path.join(out_dir, "log.csv"), "w", newline="") as fh:
            w = csv.writer(fh)
            w.writerow(["t", "q1", "q2", "q1dot", "q2dot", "tau_elbow", "push_impulse", "V", "E", "status"])
            w.writerows(self.rows)
        s = self.summary()
        try:
            self.plot(os.path.join(out_dir, "plot.png"))
        except Exception as exc:  # plotting is a convenience
            s["plot_error"] = f"{type(exc).__name__}: {exc}"
        with open(os.path.join(out_dir, "summary.yaml"), "w") as fh:
            yaml.safe_dump(s, fh, sort_keys=False)
        return s

    def plot(self, path):
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
        a = np.array([r[:9] for r in self.rows], dtype=float)
        t = a[:, 0]
        e = np.array([angle_err(x, self.ctrl.xs) for x in a[:, 1:5]])
        fig, ax = plt.subplots(3, 1, figsize=(10, 8), sharex=True)
        ax[0].plot(t, e[:, 0], "b", lw=1.2, label="q1 error")
        ax[0].plot(t, e[:, 1], "r", lw=1.2, label="q2 error")
        ax[0].set_ylabel("angle error [rad]")
        ax[0].legend(loc="upper right")
        ax[0].grid(True)
        ax[1].plot(t, a[:, 5], "k", lw=0.8, label="elbow torque")
        for r in self.push_results + ([self.pending] if self.pending else []):
            ax[1].annotate(f"push {r['impulse']:g} N m s", (r["t"], self.ctrl.tau_max * 0.9),
                           color="m", fontsize=8, rotation=90, va="top", ha="right")
        ax[1].axhline(self.ctrl.tau_max, color="r", ls="--", lw=0.8)
        ax[1].axhline(-self.ctrl.tau_max, color="r", ls="--", lw=0.8)
        ax[1].set_ylabel("torque [N m]")
        ax[1].legend(loc="upper right")
        ax[1].grid(True)
        if self.ctrl.kind in ("swingup", "pump"):
            ax[2].plot(t, a[:, 8], "k", lw=1.0)
            ax[2].axhline(self.ctrl.Edes, color="g", ls="--", lw=0.8)
            ax[2].set_ylabel("energy [J]")
        else:
            ax[2].semilogy(t, np.maximum(a[:, 7], 1e-12), "m", lw=1.0)
            ax[2].set_ylabel("V = e'Se")
        ax[2].set_xlabel("sim time [s]")
        ax[2].grid(True)
        for r in self.push_results + ([self.pending] if self.pending else []):
            for x_ in ax:
                x_.axvline(r["t"], color="m", ls=":", lw=0.8)
        if self.t_first_catch is not None:
            for x_ in ax:
                x_.axvline(self.t_first_catch, color="g", ls=":", lw=0.8)
        s = self.summary()
        ax[0].set_title(f"{self.scen.get('title', self.scen['name'])}  [Gazebo, {'PASS' if s['PASS'] else 'FAIL'}]")
        fig.tight_layout()
        fig.savefig(path, dpi=130)
        plt.close(fig)


def simulate(cfg, scen, dt=1e-3, delay_steps=2):
    """Offline prediction with the same model (RK4) and a control delay."""
    ex = Experiment(cfg, scen)
    x = np.array([scen["start"][0], scen["start"][1], 0.0, 0.0])
    queue = [(0.0, 0.0)] * (delay_steps + 1)
    k = 0
    while not ex.done:
        tau, J, *_ = ex.step(k * dt, x)
        queue.append((tau, J))
        u, J_now = queue[-1 - delay_steps]
        if J_now:
            from acrobot_gazebo.acrobot_control import mass_matrix
            M11, M12, M22 = mass_matrix(x[1], ex.P)
            x[2:] += np.linalg.solve([[M11, M12], [M12, M22]], [J_now, 0.0])
        f = lambda y: dynamics(y, u, ex.P)
        k1 = f(x); k2 = f(x + dt / 2 * k1); k3 = f(x + dt / 2 * k2); k4 = f(x + dt * k3)
        x = x + dt / 6 * (k1 + 2 * k2 + 2 * k3 + k4)
        k += 1
    return ex


def main(argv=None):
    """python3 -m acrobot_gazebo.experiment <acrobot.yaml> <scenarios.yaml> [name ...]"""
    import sys
    argv = sys.argv[1:] if argv is None else argv
    cfg_path, scen_path, names = argv[0], argv[1], argv[2:]
    with open(scen_path) as fh:
        names = names or list(yaml.safe_load(fh))
    for n in names:
        cfg, scen = load_config(cfg_path, scen_path, n)
        s = simulate(cfg, scen).summary()
        extra = {k: s[k] for k in ("lqr_handover_t", "pushes", "mean_energy_last_5s") if k in s}
        print(f"{n:16s} {'PASS' if s['PASS'] else 'FAIL'}  final error {s['final_state_error']:<9g} "
              f"peak tau {s['peak_torque']:5.1f}  {extra}")


if __name__ == "__main__":
    main()
