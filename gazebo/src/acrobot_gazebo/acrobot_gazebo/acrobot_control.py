"""Acrobot controllers from the ST_acrobot_project MATLAB code, in Python.

  - Model (code/params.m, acrobot_M.m, acrobot_dyn.m)
  - Phase 3 LQR about any equilibrium (code/p3_design.m): A, B from
    linearize_eq.m, K = lqr(A, B, Q, R), tau = -K * angle_err(x, x*)
  - Phase 4 swing-up (code/swingup_batch.m): collocated PFL on q2 with
        v   = -k1*q2 - k2*q2dot + k3*q1dot*(E - Edes)
        tau = (M22 - M12^2/M11)*v + M12*h1/M11 - h2
    handing over to the upright LQR once V = e' S e < rho. As in the MATLAB
    code, the LQR then stays in charge. For the push test only (recatch=True)
    the controller goes back to pumping once the arm has clearly fallen, so it
    can swing up again.
  - Torque clipped to +/- tau_max.

Only numpy is needed: the Riccati equation is solved through the stable
invariant subspace of the Hamiltonian matrix.
"""

import math

import numpy as np


class Params:
    def __init__(self, d):
        self.m1 = float(d["m1"])
        self.m2 = float(d["m2"])
        self.l1 = float(d["l1"])
        self.l2 = float(d["l2"])
        self.lc1 = float(d["lc1"])
        self.lc2 = float(d["lc2"])
        self.I1 = float(d["I1"])      # about the link's centre of mass
        self.I2 = float(d["I2"])
        self.g = float(d["g"])
        self.a = (self.m1 * self.lc1 + self.m2 * self.l1) * self.g
        self.b = self.m2 * self.lc2 * self.g


def mass_matrix(q2, P):
    c2 = math.cos(q2)
    M11 = P.I1 + P.I2 + P.m1 * P.lc1 ** 2 + P.m2 * (P.l1 ** 2 + P.lc2 ** 2 + 2 * P.l1 * P.lc2 * c2)
    M12 = P.I2 + P.m2 * (P.lc2 ** 2 + P.l1 * P.lc2 * c2)
    M22 = P.I2 + P.m2 * P.lc2 ** 2
    return M11, M12, M22


def rhs_terms(x, P):
    """h1, h2: gravity and Coriolis terms on the right-hand side, M qdd = h + [0; tau]."""
    q1, q2, d1, d2 = x
    h = P.m2 * P.l1 * P.lc2 * math.sin(q2)
    h1 = -P.a * math.sin(q1) - P.b * math.sin(q1 + q2) + h * (2 * d1 * d2 + d2 ** 2)
    h2 = -P.b * math.sin(q1 + q2) - h * d1 ** 2
    return h1, h2


def dynamics(x, tau, P, tau1=0.0):
    """dx/dt. tau acts at the elbow; tau1 (a disturbance) at the shoulder."""
    M11, M12, M22 = mass_matrix(x[1], P)
    h1, h2 = rhs_terms(x, P)
    r1 = h1 + tau1
    r2 = h2 + tau
    det = M11 * M22 - M12 ** 2
    return np.array([x[2], x[3], (M22 * r1 - M12 * r2) / det, (-M12 * r1 + M11 * r2) / det])


def energy(x, P):
    M11, M12, M22 = mass_matrix(x[1], P)
    ke = 0.5 * (M11 * x[2] ** 2 + 2 * M12 * x[2] * x[3] + M22 * x[3] ** 2)
    return ke - P.a * math.cos(x[0]) - P.b * math.cos(x[0] + x[1])


def linearize(q1s, q2s, P):
    M11, M12, M22 = mass_matrix(q2s, P)
    M = np.array([[M11, M12], [M12, M22]])
    c1, c12 = math.cos(q1s), math.cos(q1s + q2s)
    K = -np.array([[P.a * c1 + P.b * c12, P.b * c12], [P.b * c12, P.b * c12]])
    A = np.block([[np.zeros((2, 2)), np.eye(2)], [np.linalg.solve(M, K), np.zeros((2, 2))]])
    B = np.concatenate([np.zeros(2), np.linalg.solve(M, [0.0, 1.0])]).reshape(4, 1)
    return A, B


def care(A, B, Q, R):
    """Continuous-time algebraic Riccati equation via the Hamiltonian's stable subspace."""
    n = A.shape[0]
    Rinv = np.linalg.inv(R)
    H = np.block([[A, -B @ Rinv @ B.T], [-Q, -A.T]])
    w, V = np.linalg.eig(H)
    Vs = V[:, w.real < 0]
    S = np.real(Vs[n:, :] @ np.linalg.inv(Vs[:n, :]))
    S = 0.5 * (S + S.T)
    K = Rinv @ B.T @ S
    return K, S


def wrap(a):
    return (a + math.pi) % (2 * math.pi) - math.pi


def angle_err(x, xs):
    return np.array([wrap(x[0] - xs[0]), wrap(x[1] - xs[1]), x[2] - xs[2], x[3] - xs[3]])


class AcrobotController:
    """kind: 'swingup' (Phase 4 pump + upright LQR), 'pump' (pumping only),
    'lqr' (Phase 3 LQR about `eq`), 'off' (zero torque)."""

    def __init__(self, P, kind="swingup", eq=(math.pi, 0.0), Q=(10.0, 10.0, 1.0, 1.0), R=1.0,
                 gains=(20.0, 10.0, 10.0), rho=10.0, tau_max=20.0, recatch=False, fall_angle=1.0):
        self.P = P
        self.kind = kind
        self.k1, self.k2, self.k3 = (float(g) for g in gains)
        self.rho = float(rho)
        self.tau_max = float(tau_max)
        self.recatch = bool(recatch)
        self.fall_angle = float(fall_angle)
        if kind in ("swingup", "pump"):
            eq = (math.pi, 0.0)
        self.xs = np.array([float(eq[0]), float(eq[1]), 0.0, 0.0])
        A, B = linearize(self.xs[0], self.xs[1], P)
        self.K, self.S = care(A, B, np.diag([float(q) for q in Q]), np.array([[float(R)]]))
        self.Edes = P.a + P.b
        self.caught = (kind == "lqr")
        self.n_catches = 1 if self.caught else 0

    def status(self):
        if self.kind == "off":
            return "off"
        return "lqr" if self.caught else "pumping"

    def compute(self, x):
        """Returns (tau, V, E) for state x = [q1, q2, q1dot, q2dot] (absolute angles)."""
        P = self.P
        e = angle_err(x, self.xs)
        V = float(e @ self.S @ e)
        E = energy(x, P)
        if self.kind == "off":
            return 0.0, V, E

        if self.kind == "swingup":
            if not self.caught and V < self.rho:
                self.caught = True
                self.n_catches += 1
            elif self.caught and self.recatch and abs(e[0]) > self.fall_angle:
                self.caught = False

        if self.caught:
            tau = float(-(self.K @ e)[0])
        else:
            M11, M12, M22 = mass_matrix(x[1], P)
            h1, h2 = rhs_terms(x, P)
            v = -self.k1 * wrap(x[1]) - self.k2 * x[3] + self.k3 * x[2] * (E - self.Edes)
            tau = (M22 - M12 ** 2 / M11) * v + M12 * h1 / M11 - h2
        tau = max(-self.tau_max, min(self.tau_max, tau))
        return tau, V, E
