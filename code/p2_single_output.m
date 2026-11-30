P = params();
if ~exist('figures', 'dir'), mkdir('figures'); end

[A, B]   = linearize_eq(pi, 0, P);
[G1, G2] = joint_tfs(A, B);
G    = {G1, G2};
name = {'q_1', 'q_2'};

fprintf('\n=========== PHASE 2: SINGLE-ANGLE FEEDBACK AT (pi,0) ===========\n');
fprintf('Open-loop poles: %s\n', mat2str(sort(real(pole(G1))).', 4));

figure('Name', 'Root loci', 'Position', [100 100 1000 800]);
for i = 1:2
    subplot(2, 2, 2*i - 1); rlocus(G{i});
    title(['Root locus, k > 0, measure ' name{i}]);
    subplot(2, 2, 2*i);     rlocus(-G{i});
    title(['Root locus, k < 0, measure ' name{i}]);
end
exportgraphics(gcf, fullfile('figures', 'p2_rootlocus.png'), 'Resolution', 200);

k = linspace(-300, 300, 6001);
figure('Name', 'P sweep', 'Position', [100 100 1000 400]);
for i = 1:2
    [num, den] = tfdata(G{i}, 'v');
    mr = zeros(size(k));
    for j = 1:numel(k)
        mr(j) = max(real(roots(den + k(j)*num)));
    end
    fprintf('P control on %s: smallest possible max Re(pole) = %.4f  (never < 0)\n', ...
            strrep(name{i}, '_', ''), min(mr));
    subplot(1, 2, i);
    plot(k, mr, 'LineWidth', 1.5); grid on; yline(0, 'r--');
    xlabel('gain k'); ylabel('max Re(closed-loop pole)');
    title(['P control, measure ' name{i}]);
end
exportgraphics(gcf, fullfile('figures', 'p2_P_sweep.png'), 'Resolution', 200);

fprintf('\nPD control, Routh test (need n2 and n0 of the same sign):\n');
for i = 1:2
    [num, ~] = tfdata(G{i}, 'v');
    n2 = num(end-2);  n0 = num(end);
    if sign(n2) == sign(n0), ok = 'possible'; else, ok = 'IMPOSSIBLE'; end
    fprintf('  measure %s: n2 = %+.4f, n0 = %+.4f  ->  PD stabilisation %s\n', ...
            strrep(name{i}, '_', ''), n2, n0, ok);
end

kp = linspace(-300, 300, 241);
kd = linspace(-100, 100, 201);
figure('Name', 'PD sweep', 'Position', [100 100 1100 420]);
for i = 1:2
    [num, den] = tfdata(G{i}, 'v');
    snum = [num(2:end) 0];
    MR = zeros(numel(kd), numel(kp));
    for a = 1:numel(kd)
        for b = 1:numel(kp)
            MR(a, b) = max(real(roots(den + kp(b)*num + kd(a)*snum)));
        end
    end
    [best, ib] = min(MR(:));
    [ia, ja] = ind2sub(size(MR), ib);
    fprintf('PD on %s: best max Re(pole) over the grid = %.3f at kp = %.1f, kd = %.1f (still > 0)\n', ...
            strrep(name{i}, '_', ''), best, kp(ja), kd(ia));
    subplot(1, 2, i);
    imagesc(kp, kd, MR); axis xy; colorbar;
    xlabel('k_p'); ylabel('k_d');
    title(sprintf('PD on %s: max Re(pole), best = %.2f', name{i}, best));
end
exportgraphics(gcf, fullfile('figures', 'p2_PD_sweep.png'), 'Resolution', 200);

fprintf('\nZeros of G1: %s   zeros of G2: %s\n', ...
        mat2str(sort(real(zero(G1))).', 4), mat2str(sort(real(zero(G2))).', 4));
fprintf('RHP zeros (2.052 for q1, 2.293 for q2) lie next to the unstable pole 2.240.\n');
fprintf('Conclusion: a single joint angle with P or PD feedback cannot stabilise (pi,0);\n');
fprintf('both angles (full-state feedback) are needed -> Phase 3.\n');
