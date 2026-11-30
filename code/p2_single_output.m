P = params();
if ~exist('figures', 'dir')
    mkdir('figures');
end

[A, B, G1, G2] = linearize_eq(pi, 0, P);
name = {'q1', 'q2'};

[num1, den] = tfdata(G1, 'v');
[num2, ~] = tfdata(G2, 'v');
num1 = [zeros(1, length(den) - length(num1)) num1];
num2 = [zeros(1, length(den) - length(num2)) num2];
NUM = {num1, num2};

fprintf('\nPHASE 2: SINGLE-ANGLE FEEDBACK AT (pi,0)\n');
fprintf('Open-loop poles: %s\n', mat2str(sort(real(pole(G1)))', 4));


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


fprintf('\nZeros of G1: %s\n', mat2str(sort(real(zero(G1)))', 4));
fprintf('Zeros of G2: %s\n', mat2str(sort(real(zero(G2)))', 4));
fprintf('Conclusion: one joint angle with P or PD feedback cannot stabilise (pi,0).\n');
fprintf('Both angles (full-state feedback) are needed, see Phase 3.\n');
