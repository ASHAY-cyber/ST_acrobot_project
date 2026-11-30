P = params();
if ~exist('figures', 'dir'), mkdir('figures'); end
load('p4_lqr.mat', 'K', 'S', 'rho');
gains = [20; 10; 10];
x0 = [1e-3; 0; 0; 0];
Edes = P.a + P.b;

A_ = swingup_batch(P, K, S, gains, rho, x0, 20, 10);
B_ = swingup_batch(P, K, S, gains, -1,  x0, 20, 10);

fprintf('\n=========== PHASE 4: SWING-UP ===========\n');
fprintf('Gains k1 = %g, k2 = %g, k3 = %g, handover at V < %g\n', gains, rho);
fprintf('Run A (pump + LQR): reached upright = %d, handover at t = %.2f s, torque at limit %.0f%% of the time\n', ...
        A_.ok, A_.tsw, 100*A_.satFrac);
fprintf('Run B (pump only) : reached upright = %d, energy in last 5 s = %.2f +/- %.2f J (target %.2f J)\n', ...
        B_.ok, mean(B_.E(B_.t > 15)), std(B_.E(B_.t > 15)), Edes);
fprintf('Run B closest approach to the upright: min V = %.1f\n', min(B_.V));

t = A_.t;  X = squeeze(A_.X);  ts = A_.tsw;
figure('Name', 'Swing-up', 'Position', [50 50 1200 850]);
subplot(4, 1, 1);
plot(t, mod(X(1,:), 2*pi), 'b', t, mod(X(2,:) + pi, 2*pi) - pi, 'r', 'LineWidth', 1.3); hold on; grid on;
yline(pi, 'b:'); yline(0, 'r:'); xline(ts, 'k--', 'LQR on');
ylabel('angle [rad]'); legend('q_1 mod 2\pi (target \pi)', 'q_2 wrapped (target 0)', 'Location', 'best');
title(sprintf('Swing-up from hanging: k = [%g %g %g], handover at V < %g', gains, rho));
subplot(4, 1, 2);
plot(t, A_.E, 'k', 'LineWidth', 1.3); hold on; grid on;
yline(Edes, 'g--', 'E_{des} (upright)'); xline(ts, 'k--');
ylabel('energy [J]');
subplot(4, 1, 3);
plot(t, A_.tau, 'k'); hold on; grid on;
yline([-P.tau_max P.tau_max], 'r--'); xline(ts, 'k--'); ylim([-25 25]);
ylabel('\tau [N m]');
subplot(4, 1, 4);
semilogy(t, A_.V, 'm', 'LineWidth', 1.2); hold on; grid on;
yline(rho, 'k--', '\rho'); xline(ts, 'k--');
ylabel('V = e^T S e'); xlabel('t [s]');
exportgraphics(gcf, fullfile('figures', 'p4_swingup.png'), 'Resolution', 200);

figure('Name', 'Pumping only', 'Position', [100 100 1100 500]);
XB = squeeze(B_.X);
subplot(2, 1, 1);
plot(B_.t, B_.E, 'k', 'LineWidth', 1.2); hold on; grid on;
yline(Edes, 'g--', 'E_{des}'); ylabel('energy [J]');
title('Pumping only (no LQR): energy is regulated, but the acrobot never stays up');
subplot(2, 1, 2);
plot(B_.t, mod(XB(1,:), 2*pi), 'b', 'LineWidth', 1.2); hold on; grid on;
yline(pi, 'b:', 'upright'); ylabel('q_1 mod 2\pi [rad]'); xlabel('t [s]');
exportgraphics(gcf, fullfile('figures', 'p4_pump_only.png'), 'Resolution', 200);
fprintf('Saved figures/p4_swingup.png and p4_pump_only.png\n');
