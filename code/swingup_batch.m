function out = swingup_batch(P, K, S, G, rho, X0, T, logEvery)

dt = 1e-3;  N = round(T/dt);  n = size(X0, 2);
xs = [pi; 0; 0; 0];
Edes = P.a + P.b;
X = X0;  mode = false(1, n);  tsw = nan(1, n);  nsat = zeros(1, n);
if logEvery > 0
    nl = floor(N/logEvery) + 1;
    out.t = zeros(nl, 1);  out.X = zeros(4, n, nl);  out.tau = zeros(nl, n);
    out.E = zeros(nl, n);  out.V = zeros(nl, n);  out.mode = false(nl, n);
end
il = 0;

for k = 0:N-1
    e = angle_err(X, xs);
    V = sum(e .* (S*e), 1);
    newly = ~mode & V < rho;
    tsw(newly) = k*dt;
    mode = mode | newly;

    tau = swing_tau(X, P, G, Edes);
    tau(mode) = -K * e(:, mode);
    tau = max(min(tau, P.tau_max), -P.tau_max);
    nsat = nsat + (abs(tau) >= P.tau_max);

    if logEvery > 0 && mod(k, logEvery) == 0
        il = il + 1;
        out.t(il) = k*dt;  out.X(:, :, il) = X;  out.tau(il, :) = tau;
        out.E(il, :) = energy_batch(X, P);  out.V(il, :) = V;  out.mode(il, :) = mode;
    end

    k1 = fdyn(X, tau, P);
    k2 = fdyn(X + dt/2*k1, tau, P);
    k3 = fdyn(X + dt/2*k2, tau, P);
    k4 = fdyn(X + dt*k3, tau, P);
    X  = X + dt/6*(k1 + 2*k2 + 2*k3 + k4);
end

eF = vecnorm(angle_err(X, xs), 2, 1);
out.ok = eF < 0.02;
out.tsw = tsw;
out.satFrac = nsat / N;
out.Xend = X;
if logEvery > 0
    out.t = out.t(1:il);  out.X = out.X(:, :, 1:il);  out.tau = out.tau(1:il, :);
    out.E = out.E(1:il, :);  out.V = out.V(1:il, :);  out.mode = out.mode(1:il, :);
end
end

function [M11, M12, M22, h1, h2] = parts(X, P)
q1 = X(1,:); q2 = X(2,:); d1 = X(3,:); d2 = X(4,:);
c2 = cos(q2);
M11 = P.I1 + P.I2 + P.m1*P.lc1^2 + P.m2*(P.l1^2 + P.lc2^2 + P.l1*P.l2*c2);
M12 = P.I2 + P.m2*(P.lc2^2 + P.l1*P.lc2*c2);
M22 = (P.I2 + P.m2*P.lc2^2) * ones(size(q1));
hc  = P.m2*P.l1*P.lc2*sin(q2);
h1  = -P.a*sin(q1) - P.b*sin(q1+q2) + hc.*(2*d1.*d2 + d2.^2);
h2  = -P.b*sin(q1+q2) - hc.*d1.^2;
end

function dX = fdyn(X, tau, P)
[M11, M12, M22, h1, h2] = parts(X, P);
r2 = h2 + tau;
dM = M11.*M22 - M12.^2;
dX = [X(3,:); X(4,:); (M22.*h1 - M12.*r2)./dM; (-M12.*h1 + M11.*r2)./dM];
end

function tau = swing_tau(X, P, G, Edes)
[M11, M12, M22, h1, h2] = parts(X, P);
q2w = mod(X(2,:) + pi, 2*pi) - pi;
Et  = energy_batch(X, P) - Edes;
v   = -G(1,:).*q2w - G(2,:).*X(4,:) + G(3,:).*X(3,:).*Et;
tau = (M22 - M12.^2./M11).*v + M12.*h1./M11 - h2;
end

function E = energy_batch(X, P)
[M11, M12, M22] = parts(X, P);
d1 = X(3,:); d2 = X(4,:);
E = 0.5*(M11.*d1.^2 + 2*M12.*d1.*d2 + M22.*d2.^2) - P.a*cos(X(1,:)) - P.b*cos(X(1,:) + X(2,:));
end
