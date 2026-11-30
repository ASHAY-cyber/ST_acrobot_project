function [ok, eFinal, peakTau] = closed_loop_batch(xs, K, X0, T, P)

dt = 1e-3;
N  = round(T/dt);
X  = X0;
peakTau = zeros(1, size(X0, 2));

for k = 1:N
    tau = -K * angle_err(X, xs);
    tau = max(min(tau, P.tau_max), -P.tau_max);
    peakTau = max(peakTau, abs(tau));

    k1 = f_batch(X, tau, P);
    k2 = f_batch(X + dt/2*k1, tau, P);
    k3 = f_batch(X + dt/2*k2, tau, P);
    k4 = f_batch(X + dt*k3, tau, P);
    X  = X + dt/6*(k1 + 2*k2 + 2*k3 + k4);

    bad = any(~isfinite(X), 1) | any(abs(X(3:4, :)) > 200, 1);
    X(:, bad) = repmat([1e3; 1e3; 0; 0], 1, nnz(bad));
end

eFinal = vecnorm(angle_err(X, xs), 2, 1);
ok = eFinal < 0.02;
end

function dX = f_batch(X, tau, P)
q1 = X(1,:); q2 = X(2,:); d1 = X(3,:); d2 = X(4,:);
c2 = cos(q2);  s2 = sin(q2);
M11 = P.I1 + P.I2 + P.m1*P.lc1^2 + P.m2*(P.l1^2 + P.lc2^2 + P.l1*P.l2*c2);
M12 = P.I2 + P.m2*(P.lc2^2 + P.l1*P.lc2*c2);
M22 = P.I2 + P.m2*P.lc2^2;
h   = P.m2*P.l1*P.lc2*s2;
r1  = -P.a*sin(q1) - P.b*sin(q1+q2) + h.*(2*d1.*d2 + d2.^2);
r2  = -P.b*sin(q1+q2) + tau - h.*d1.^2;
dt  = M11.*M22 - M12.^2;
dX  = [d1; d2; (M22.*r1 - M12.*r2)./dt; (-M12.*r1 + M11.*r2)./dt];
end
