P = params();
if ~exist('figures', 'dir')
    mkdir('figures');
end
load('p4_lqr.mat', 'K', 'S', 'rho');

gains = [20; 10; 10];
x0 = [1e-3; 0; 0; 0];
Edes = P.a + P.b;

runA = swingup_batch(P, K, S, gains, rho, x0, 20, 10);
runB = swingup_batch(P, K, S, gains, -1, x0, 20, 10);

last5 = runB.t > 15;

fprintf('\nPHASE 4: SWING-UP\n');
fprintf('Gains k1 = %g, k2 = %g, k3 = %g, handover at V < %g\n', gains, rho);
fprintf('Run A (pump + LQR): reached upright = %d, handover at t = %.2f s, torque at limit %.0f%% of the time\n', ...
        runA.ok, runA.tsw, 100*runA.satFrac);
fprintf('Run B (pump only): reached upright = %d, energy in last 5 s = %.2f +/- %.2f J (target %.2f J)\n', ...
        runB.ok, mean(runB.E(last5)), std(runB.E(last5)), Edes);
fprintf('Run B closest approach to the upright: min V = %.1f\n', min(runB.V));

t = runA.t;
X = squeeze(runA.X);
ts = runA.tsw;

figure('Name', 'Swing-up', 'Position', [50 50 1200 850]);
subplot(4, 1, 1);
plot(t, mod(X(1,:), 2*pi), 'b', 'LineWidth', 1.3);
hold on;
plot(t, mod(X(2,:) + pi, 2*pi) - pi, 'r', 'LineWidth', 1.3);
yline(pi, 'b:');
yline(0, 'r:');
xline(ts, 'k--');
grid on;
ylabel('angle [rad]');
legend('q1 (target pi)', 'q2 (target 0)', 'Location', 'best');
title(sprintf('Swing-up from hanging: k = [%g %g %g], handover at V < %g', gains, rho));

subplot(4, 1, 2);
plot(t, runA.E, 'k', 'LineWidth', 1.3);
hold on;
yline(Edes, 'g--');
xline(ts, 'k--');
grid on;
ylabel('energy [J]');

subplot(4, 1, 3);
plot(t, runA.tau, 'k');
hold on;
yline(P.tau_max, 'r--');
yline(-P.tau_max, 'r--');
xline(ts, 'k--');
grid on;
ylim([-25 25]);
ylabel('tau [N m]');

subplot(4, 1, 4);
semilogy(t, runA.V, 'm', 'LineWidth', 1.2);
hold on;
yline(rho, 'k--');
xline(ts, 'k--');
grid on;
ylabel('V = e^T S e');
xlabel('t [s]');
exportgraphics(gcf, 'figures/p4_swingup.png', 'Resolution', 200);

XB = squeeze(runB.X);
figure('Name', 'Pumping only', 'Position', [100 100 1100 500]);
subplot(2, 1, 1);
plot(runB.t, runB.E, 'k', 'LineWidth', 1.2);
hold on;
yline(Edes, 'g--');
grid on;
ylabel('energy [J]');
title('Pumping only (no LQR): energy is regulated, but the acrobot never stays up');

subplot(2, 1, 2);
plot(runB.t, mod(XB(1,:), 2*pi), 'b', 'LineWidth', 1.2);
hold on;
yline(pi, 'b:');
grid on;
ylabel('q1 [rad]');
xlabel('t [s]');
exportgraphics(gcf, 'figures/p4_pump_only.png', 'Resolution', 200);
fprintf('Saved figures/p4_swingup.png and p4_pump_only.png\n');
