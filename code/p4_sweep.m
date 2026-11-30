P = params();
if ~exist('figures', 'dir'), mkdir('figures'); end
load('p4_lqr.mat', 'K', 'S', 'rho');
Edes = P.a + P.b;

[k1, k2, k3] = ndgrid([20 50 100], [5 10], [1 3 10]);
G = [k1(:).'; k2(:).'; k3(:).'];
n = size(G, 2);
X0 = repmat([1e-3; 0; 0; 0], 1, n);
out = swingup_batch(P, K, S, G, rho, X0, 40, 50);
Elast = mean(out.E(out.t > 30, :), 1);

fprintf('\n=========== PHASE 4: GAIN SWEEP (40 s each) ===========\n');
fprintf('   k1   k2   k3   success  handover[s]  time at limit  mean E (last 10 s)\n');
for j = 1:n
    fprintf('%5g %4g %4g %8d %12.2f %13.0f%% %12.1f J\n', G(:,j), out.ok(j), out.tsw(j), ...
            100*out.satFrac(j), Elast(j));
end
fprintf('Target energy E_des = %.2f J\n', Edes);

figure('Name', 'Gain sweep', 'Position', [100 100 700 450]);
scatter(100*out.satFrac(out.ok), Elast(out.ok), 60, 'g', 'filled'); hold on;
scatter(100*out.satFrac(~out.ok), Elast(~out.ok), 60, 'r', 'filled');
yline(Edes, 'k--', 'E_{des}'); grid on;
xlabel('share of time at the torque limit [%]');
ylabel('mean energy, last 10 s [J]');
legend('swing-up succeeds', 'fails', 'Location', 'southwest');
title('Saturation prevents the energy from reaching E_{des}');
exportgraphics(gcf, fullfile('figures', 'p4_sweep.png'), 'Resolution', 200);

rng(1);
gains = [20; 10; 10];
X0 = 0.05*randn(4, 20);
r = swingup_batch(P, K, S, repmat(gains, 1, 20), rho, X0, 40, 0);
fprintf('\nChosen gains [%g %g %g] from 20 random small starts: %d/20 succeed, handover median %.1f s (range %.1f-%.1f s)\n', ...
        gains, nnz(r.ok), median(r.tsw(r.ok)), min(r.tsw(r.ok)), max(r.tsw(r.ok)));
gains2 = [50; 5; 10];
r2 = swingup_batch(P, K, S, repmat(gains2, 1, 20), rho, X0, 40, 0);
fprintf('Faster gains  [%g %g %g] from the same starts:   %d/20 succeed, handover median %.1f s\n', ...
        gains2, nnz(r2.ok), median(r2.tsw(r2.ok)));
