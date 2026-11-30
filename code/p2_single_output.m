P = params();
if ~exist('figures', 'dir')
    mkdir('figures');
end

[A, B, G1, G2] = linearize_eq(pi, 0, P);
G = {G1, G2};
name = {'q1', 'q2'};

[num1, den] = tfdata(G1, 'v');
[num2, ~] = tfdata(G2, 'v');
num1 = [zeros(1, length(den) - length(num1)) num1];
num2 = [zeros(1, length(den) - length(num2)) num2];
NUM = {num1, num2};

fprintf('\nPHASE 2: SINGLE-ANGLE FEEDBACK AT (pi,0)\n');
fprintf('Open-loop poles: %s\n', mat2str(sort(real(pole(G1)))', 4));


figure('Name', 'Root loci', 'Position', [100 100 1000 800]);
for i = 1:2
    subplot(2, 2, 2*i - 1);
    rlocus(G{i});
    title(['Root locus, k > 0, measure ' name{i}]);

    subplot(2, 2, 2*i);
    rlocus(-G{i});
    title(['Root locus, k < 0, measure ' name{i}]);
end
exportgraphics(gcf, 'figures/p2_rootlocus.png', 'Resolution', 200);


k = linspace(-300, 300, 6001);
figure('Name', 'P sweep', 'Position', [100 100 1000 400]);
for i = 1:2
    num = NUM{i};
    mr = zeros(size(k));
    for j = 1:length(k)
        mr(j) = max(real(roots(den + k(j)*num)));
    end
    fprintf('P control on %s: smallest max Re(pole) = %.4f\n', name{i}, min(mr));

    subplot(1, 2, i);
    plot(k, mr, 'LineWidth', 1.5);
    hold on;
    yline(0, 'r--');
    grid on;
    xlabel('gain k');
    ylabel('max Re(closed-loop pole)');
    title(['P control, measure ' name{i}]);
end
exportgraphics(gcf, 'figures/p2_P_sweep.png', 'Resolution', 200);


fprintf('\nPD control, Routh test (n2 and n0 must have the same sign):\n');
for i = 1:2
    num = NUM{i};
    n2 = num(3);
    n0 = num(5);
    if sign(n2) == sign(n0)
        result = 'possible';
    else
        result = 'IMPOSSIBLE';
    end
    fprintf('measure %s: n2 = %+.4f, n0 = %+.4f, PD stabilisation %s\n', name{i}, n2, n0, result);
end


kp = linspace(-300, 300, 241);
kd = linspace(-100, 100, 201);
figure('Name', 'PD sweep', 'Position', [100 100 1100 420]);
for i = 1:2
    num = NUM{i};
    snum = [num(2:end) 0];
    MR = zeros(length(kd), length(kp));
    best = inf;
    for a = 1:length(kd)
        for b = 1:length(kp)
            MR(a, b) = max(real(roots(den + kp(b)*num + kd(a)*snum)));
            if MR(a, b) < best
                best = MR(a, b);
                bestkp = kp(b);
                bestkd = kd(a);
            end
        end
    end
    fprintf('PD on %s: best max Re(pole) = %.3f at kp = %.1f, kd = %.1f\n', name{i}, best, bestkp, bestkd);

    subplot(1, 2, i);
    imagesc(kp, kd, MR);
    axis xy;
    colorbar;
    xlabel('kp');
    ylabel('kd');
    title(sprintf('PD on %s: max Re(pole), best = %.2f', name{i}, best));
end
exportgraphics(gcf, 'figures/p2_PD_sweep.png', 'Resolution', 200);


fprintf('\nZeros of G1: %s\n', mat2str(sort(real(zero(G1)))', 4));
fprintf('Zeros of G2: %s\n', mat2str(sort(real(zero(G2)))', 4));
fprintf('Conclusion: one joint angle with P or PD feedback cannot stabilise (pi,0).\n');
fprintf('Both angles (full-state feedback) are needed, see Phase 3.\n');
