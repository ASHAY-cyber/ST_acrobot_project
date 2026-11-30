function out = swingup_batch(P, K, S, G, rho, X0, T, logEvery)
dt = 1e-3;
N = round(T/dt);
n = size(X0, 2);
xs = [pi; 0; 0; 0];
Edes = P.a + P.b;

X = X0;
caught = false(1, n);
tsw = nan(1, n);
nsat = zeros(1, n);

nl = floor((N-1)/logEvery) + 1;
out.t = zeros(nl, 1);
out.X = zeros(4, n, nl);
out.tau = zeros(nl, n);
out.E = zeros(nl, n);
out.V = zeros(nl, n);
il = 0;

for k = 0:N-1
    e = angle_err(X, xs);
    V = sum(e .* (S*e), 1);
    newly = ~caught & V < rho;
    tsw(newly) = k*dt;
    caught = caught | newly;

    [M11, M12, M22, h1, h2] = parts(X, P);
    E = 0.5*(M11.*X(3,:).^2 + 2*M12.*X(3,:).*X(4,:) + M22.*X(4,:).^2) ...
        - P.a*cos(X(1,:)) - P.b*cos(X(1,:) + X(2,:));

    q2 = mod(X(2,:) + pi, 2*pi) - pi;
    v = -G(1,:).*q2 - G(2,:).*X(4,:) + G(3,:).*X(3,:).*(E - Edes);
    tau = (M22 - M12.^2./M11).*v + M12.*h1./M11 - h2;

    tau(caught) = -K * e(:, caught);
    tau = max(min(tau, P.tau_max), -P.tau_max);
    nsat = nsat + (abs(tau) >= P.tau_max);

    if mod(k, logEvery) == 0
        il = il + 1;
        out.t(il) = k*dt;
        out.X(:, :, il) = X;
        out.tau(il, :) = tau;
        out.E(il, :) = E;
        out.V(il, :) = V;
    end

    k1 = fdyn(X, tau, P);
    k2 = fdyn(X + dt/2*k1, tau, P);
    k3 = fdyn(X + dt/2*k2, tau, P);
    k4 = fdyn(X + dt*k3, tau, P);
    X = X + dt/6*(k1 + 2*k2 + 2*k3 + k4);
end

err = vecnorm(angle_err(X, xs), 2, 1);
out.ok = err < 0.02;
out.tsw = tsw;
out.satFrac = nsat / N;
end

function [M11, M12, M22, h1, h2] = parts(X, P)
q1 = X(1,:);
q2 = X(2,:);
d1 = X(3,:);
d2 = X(4,:);

M11 = P.I1 + P.I2 + P.m1*P.lc1^2 + P.m2*(P.l1^2 + P.lc2^2 + P.l1*P.l2*cos(q2));
M12 = P.I2 + P.m2*(P.lc2^2 + P.l1*P.lc2*cos(q2));
M22 = P.I2 + P.m2*P.lc2^2;

h = P.m2*P.l1*P.lc2*sin(q2);
h1 = -P.a*sin(q1) - P.b*sin(q1+q2) + h.*(2*d1.*d2 + d2.^2);
h2 = -P.b*sin(q1+q2) - h.*d1.^2;
end

function dX = fdyn(X, tau, P)
[M11, M12, M22, h1, h2] = parts(X, P);
r2 = h2 + tau;
detM = M11.*M22 - M12.^2;
dd1 = (M22.*h1 - M12.*r2) ./ detM;
dd2 = (-M12.*h1 + M11.*r2) ./ detM;
dX = [X(3,:); X(4,:); dd1; dd2];
end
