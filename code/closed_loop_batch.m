function [ok, peakTau] = closed_loop_batch(xs, K, X0, T, P)
dt = 1e-3;
N = round(T/dt);
X = X0;
nRuns = size(X0, 2);
peakTau = zeros(1, nRuns);
dead = false(1, nRuns);

for k = 1:N
    tau = -K * angle_err(X, xs);
    tau = max(min(tau, P.tau_max), -P.tau_max);
    peakTau = max(peakTau, abs(tau));

    k1 = f_batch(X, tau, P);
    k2 = f_batch(X + dt/2*k1, tau, P);
    k3 = f_batch(X + dt/2*k2, tau, P);
    k4 = f_batch(X + dt*k3, tau, P);
    X = X + dt/6*(k1 + 2*k2 + 2*k3 + k4);

    dead = dead | any(~isfinite(X), 1) | any(abs(X(3:4,:)) > 200, 1);
    X(:, dead) = 0;
end

err = vecnorm(angle_err(X, xs), 2, 1);
ok = (err < 0.02) & ~dead;
end

function dX = f_batch(X, tau, P)
q1 = X(1,:);
q2 = X(2,:);
d1 = X(3,:);
d2 = X(4,:);

M11 = P.I1 + P.I2 + P.m1*P.lc1^2 + P.m2*(P.l1^2 + P.lc2^2 + P.l1*P.l2*cos(q2));
M12 = P.I2 + P.m2*(P.lc2^2 + P.l1*P.lc2*cos(q2));
M22 = P.I2 + P.m2*P.lc2^2;

h = P.m2*P.l1*P.lc2*sin(q2);
r1 = -P.a*sin(q1) - P.b*sin(q1+q2) + h.*(2*d1.*d2 + d2.^2);
r2 = -P.b*sin(q1+q2) + tau - h.*d1.^2;

detM = M11.*M22 - M12.^2;
dd1 = (M22.*r1 - M12.*r2) ./ detM;
dd2 = (-M12.*r1 + M11.*r2) ./ detM;

dX = [d1; d2; dd1; dd2];
end
