function dx = acrobot_dyn(t, x, P, tauFun)

q1 = x(1); q2 = x(2); dq1 = x(3); dq2 = x(4);

if nargin < 4 || isempty(tauFun)
    tau = 0;
else
    tau = tauFun(t, x);
    tau = max(min(tau, P.tau_max), -P.tau_max);
end

M = acrobot_M(q2, P);

h   = P.m2*P.l1*P.lc2*sin(q2);
Cqd = [-h*(2*dq1*dq2 + dq2^2);
        h*dq1^2];

tg = [-P.a*sin(q1) - P.b*sin(q1+q2);
      -P.b*sin(q1+q2)];

qdd = M \ (tg + [0; tau] - Cqd);

dx = [dq1; dq2; qdd];
end
