P = params();
if ~exist('figures', 'dir'), mkdir('figures'); end
[A, B] = linearize_eq(pi, 0, P);
[K, S] = lqr(A, B, diag([10 10 1 1]), 1);
xs = [pi; 0; 0; 0];

rng(0);
Ns = 4000;
lo = [-0.5; -1.2; -3; -6];  hi = -lo;
E  = lo + (hi - lo).*rand(4, Ns);
ok = closed_loop_batch(xs, K, xs + E, 8, P);
V  = sum(E .* (S*E), 1);

fprintf('\n=========== PHASE 4: HANDOVER THRESHOLD ===========\n');
fprintf('%d samples, %.1f%% recover. Smallest V among failures = %.1f\n', Ns, 100*mean(ok), min(V(~ok)));
for r = [2 5 10 15 20 50]
    in = V < r;
    fprintf('  V < %-3g : %4d samples, all recover = %d\n', r, nnz(in), all(ok(in)));
end
rho = 10;
fprintf('Chosen handover level rho = %g (below the first failure).\n', rho);
save('p4_lqr.mat', 'K', 'S', 'rho');

figure('Name', 'Handover threshold', 'Position', [100 100 700 420]);
semilogx(V(ok), ones(1, nnz(ok)) + 0.05*randn(1, nnz(ok)), 'g.', ...
         V(~ok), zeros(1, nnz(~ok)) + 0.05*randn(1, nnz(~ok)), 'r.');
hold on; grid on; xline(rho, 'k--', sprintf('\\rho = %g', rho));
yticks([0 1]); yticklabels({'fails', 'recovers'}); ylim([-0.5 1.5]);
xlabel('LQR cost-to-go V = e^T S e at the start');
title('Saturated upright LQR: outcome vs starting V (random samples)');
exportgraphics(gcf, fullfile('figures', 'p4_rho.png'), 'Resolution', 200);
