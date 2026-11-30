P = params();
if ~exist('figures', 'dir')
    mkdir('figures');
end
opts = odeset('RelTol', 1e-10, 'AbsTol', 1e-12);
free = @(t, x) acrobot_dyn(t, x, P, []);

fprintf('\nPHASE 2: SIMULATIONS\n');

figA = figure('Name', 'Growth of deviation', 'Position', [100 100 1200 380]);
figB = figure('Name', 'Linear vs nonlinear', 'Position', [100 550 1200 380]);

for j = 1:3
    k = j + 1;
    xs = [P.eq(k,1); P.eq(k,2); 0; 0];
    A = linearize_eq(P.eq(k,1), P.eq(k,2), P);
    lam = max(real(eig(A)));

    d0 = 1e-6;
    T = log(0.5/d0) / lam;
    t = linspace(0, T, 3000)';
    [~, X] = ode45(free, t, xs + [d0; 0; 0; 0], opts);
    [~, XL] = ode45(@(t, x) A*x, t, [d0; 0; 0; 0], opts);
    dev = vecnorm(X - xs', 2, 2);
    devL = vecnorm(XL, 2, 2);

    win = dev > 1e-5 & dev < 1e-2;
    pf = polyfit(t(win), log(dev(win)), 1);
    fprintf('%s: largest eigenvalue = %.3f, fitted growth rate = %.3f\n', P.eqName{k}, lam, pf(1));

    figure(figA);
    subplot(1, 3, j);
    semilogy(t, dev, 'b', 'LineWidth', 1.5);
    hold on;
    semilogy(t, devL, 'r--', 'LineWidth', 1.2);
    semilogy(t(win), exp(polyval(pf, t(win))), 'k:', 'LineWidth', 2);
    grid on;
    title(sprintf('%s: lambda = %.3f, fit = %.3f', P.eqTitle{k}, lam, pf(1)));
    xlabel('t [s]');
    ylabel('||x - x*||');
    legend('nonlinear', 'linear', 'fitted slope', 'Location', 'southeast');

    d0 = 1e-2;
    T = log(2/d0) / lam + 0.5;
    t = linspace(0, T, 2000)';
    [~, X] = ode45(free, t, xs + [d0; 0; 0; 0], opts);
    [~, XL] = ode45(@(t, x) A*x, t, [d0; 0; 0; 0], opts);

    figure(figB);
    subplot(1, 3, j);
    plot(t, X(:,1) - xs(1), 'b', 'LineWidth', 1.5);
    hold on;
    plot(t, X(:,2) - xs(2), 'r', 'LineWidth', 1.5);
    plot(t, XL(:,1), 'b--');
    plot(t, XL(:,2), 'r--');
    grid on;
    ylim([-4 4]);
    title(['Start 0.01 rad from ' P.eqTitle{k}]);
    xlabel('t [s]');
    ylabel('deviation [rad]');
    legend('q1 nonlinear', 'q2 nonlinear', 'q1 linear', 'q2 linear', 'Location', 'northwest');
end

figure(figA);
exportgraphics(gcf, 'figures/p2_unstable_growth.png', 'Resolution', 200);
figure(figB);
exportgraphics(gcf, 'figures/p2_unstable_lin_vs_nonlin.png', 'Resolution', 200);


[A0, B0] = linearize_eq(0, 0, P);
wlin = unique(round(abs(imag(eig(A0))), 4));

dt = 0.01;
t = (0:dt:200)';
x0 = [0.05; 0; 0; 0];
[~, X] = ode45(free, t, x0, opts);
[~, XL] = ode45(@(t, x) A0*x, t, x0, opts);
H = acrobot_energy(X, P);

fprintf('\n(0,0) small nudge, q1 = 0.05 rad\n');
fprintf('max |q1| = %.4f rad, max |q2| = %.4f rad\n', max(abs(X(:,1))), max(abs(X(:,2))));
fprintf('max energy drift = %.2e J\n', max(abs(H - H(1))));

y = X(:,1) - mean(X(:,1));
N = length(y);
Y = abs(fft(y));
Y = Y(1:floor(N/2));
w = 2*pi*(0:floor(N/2)-1)' / (N*dt);

pk = [];
for i = 2:length(Y)-1
    if Y(i) > Y(i-1) && Y(i) > Y(i+1) && Y(i) > 0.05*max(Y)
        pk = [pk; i];
    end
end
[~, order] = sort(Y(pk), 'descend');
pk = pk(order(1:min(2, length(pk))));
wpk = sort(w(pk));

fprintf('FFT peaks: %s rad/s\n', mat2str(wpk', 4));
fprintf('linear model frequencies: %s rad/s\n', mat2str(wlin', 4));
fprintf('FFT resolution = %.3f rad/s\n', 2*pi/(N*dt));

figure('Name', '(0,0) small nudge', 'Position', [100 100 1200 700]);
subplot(2, 2, [1 2]);
m = t <= 15;
plot(t(m), X(m,1), 'b', 'LineWidth', 1.5);
hold on;
plot(t(m), X(m,2), 'r', 'LineWidth', 1.5);
plot(t(m), XL(m,1), 'b--');
plot(t(m), XL(m,2), 'r--');
grid on;
xlabel('t [s]');
ylabel('angle [rad]');
title('(0,0): start q1 = 0.05 rad, no torque');
legend('q1 nonlinear', 'q2 nonlinear', 'q1 linear', 'q2 linear');

subplot(2, 2, 3);
plot(t, H - H(1), 'k');
grid on;
xlabel('t [s]');
ylabel('H(t) - H(0) [J]');
title('Energy is conserved');

subplot(2, 2, 4);
plot(w, Y, 'k');
hold on;
for i = 1:length(wlin)
    xline(wlin(i), 'r--', sprintf('%.3f', wlin(i)));
end
grid on;
xlim([0 10]);
xlabel('omega [rad/s]');
ylabel('|FFT(q1)|');
title('Frequencies in q1 vs linear model');
exportgraphics(gcf, 'figures/p2_hanging_small.png', 'Resolution', 200);


t = (0:0.01:30)';
x0 = [1.0; 0; 0; 0];
[~, X] = ode45(free, t, x0, opts);
[~, XL] = ode45(@(t, x) A0*x, t, x0, opts);
H = acrobot_energy(X, P);

fprintf('\n(0,0) large nudge, q1 = 1 rad\n');
fprintf('max |q1| = %.3f, max |q2| = %.3f, energy drift = %.2e J\n', max(abs(X(:,1))), max(abs(X(:,2))), max(abs(H - H(1))));

figure('Name', '(0,0) large nudge', 'Position', [100 100 1200 450]);
subplot(1, 2, 1);
plot(t, X(:,1), 'b', 'LineWidth', 1.2);
hold on;
plot(t, X(:,2), 'r', 'LineWidth', 1.2);
plot(t, XL(:,1), 'b:');
plot(t, XL(:,2), 'r:');
grid on;
xlabel('t [s]');
ylabel('angle [rad]');
title('(0,0): start q1 = 1 rad');
legend('q1 nonlinear', 'q2 nonlinear', 'q1 linear', 'q2 linear');

subplot(1, 2, 2);
plot(t, H - H(1), 'k');
grid on;
xlabel('t [s]');
ylabel('H(t) - H(0) [J]');
title('Energy still conserved');
exportgraphics(gcf, 'figures/p2_hanging_large.png', 'Resolution', 200);


wr = wlin(1);
amp = 0.5;
tauR = @(t, x) amp*sin(wr*t);
t = (0:0.01:120)';
[~, X] = ode45(@(t, x) acrobot_dyn(t, x, P, tauR), t, zeros(4,1), opts);
[~, XL] = ode45(@(t, x) A0*x + B0*tauR(t, x), t, zeros(4,1), opts);

fprintf('\n(0,0) forcing tau = %.1f sin(%.3f t)\n', amp, wr);
fprintf('max |q1| linear = %.3f, nonlinear = %.3f\n', max(abs(XL(:,1))), max(abs(X(:,1))));

figure('Name', 'Resonance', 'Position', [100 100 1000 420]);
plot(t, XL(:,1), 'r');
hold on;
plot(t, X(:,1), 'b');
grid on;
xlabel('t [s]');
ylabel('q1 [rad]');
title(sprintf('(0,0): input tau = %.1f sin(%.3f t)', amp, wr));
legend('linear model', 'nonlinear model', 'Location', 'northwest');
exportgraphics(gcf, 'figures/p2_hanging_resonance.png', 'Resolution', 200);

fprintf('\nSaved simulation figures in figures/\n');


function H = acrobot_energy(X, P)
N = size(X, 1);
H = zeros(N, 1);
for k = 1:N
    q1 = X(k,1);
    q2 = X(k,2);
    dq = X(k,3:4)';
    KE = 0.5 * dq' * acrobot_M(q2, P) * dq;
    U = -P.a*cos(q1) - P.b*cos(q1+q2);
    H(k) = KE + U;
end
end
