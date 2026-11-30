P = params();
C1 = [1 0 0 0];
C2 = [0 1 0 0];
if ~exist('figures', 'dir')
    mkdir('figures');
end

fprintf('\nPHASE 2: STABILITY OF THE EQUILIBRIA\n');
figure('Name', 'Pole-zero maps', 'Position', [100 100 900 700]);

for k = 1:4
    q1s = P.eq(k,1);
    q2s = P.eq(k,2);
    xs = [q1s; q2s; 0; 0];

    [A, B, G1, G2] = linearize_eq(q1s, q2s, P);
    ev = eig(A);

    h = 1e-6;
    Afd = zeros(4);
    for i = 1:4
        e = zeros(4,1);
        e(i) = h;
        Afd(:,i) = (acrobot_dyn(0, xs+e, P, []) - acrobot_dyn(0, xs-e, P, [])) / (2*h);
    end
    errA = max(abs(A(:) - Afd(:)));

    p = pole(G1);
    maxd = 0;
    for i = 1:4
        d = min(abs(ev - p(i)));
        if d > maxd
            maxd = d;
        end
    end

    n = sum(real(ev) > 1e-9);
    if n > 0
        verdict = sprintf('UNSTABLE (%d poles in RHP)', n);
    else
        verdict = 'MARGINALLY STABLE (distinct poles on imaginary axis)';
    end

    fprintf('\nEquilibrium %s\n', P.eqName{k});
    disp('A =');
    disp(round(A, 4));
    fprintf('error in A = %.2e\n', errA);
    disp('eig(A) =');
    disp(ev);
    fprintf('rank ctrb = %d\n', rank(ctrb(A, B)));
    fprintf('rank obsv C1 = %d\n', rank(obsv(A, C1)));
    fprintf('rank obsv C2 = %d\n', rank(obsv(A, C2)));
    [n1, d1] = tfdata(G1, 'v');
    [n2, ~] = tfdata(G2, 'v');
    fprintf('G1 = Q1/T numerator: %s\n', mat2str(n1, 4));
    fprintf('G2 = Q2/T numerator: %s\n', mat2str(n2, 4));
    fprintf('G1, G2 denominator: %s\n', mat2str(d1, 4));
    disp('zeros of G1 =');
    disp(zero(G1));
    disp('zeros of G2 =');
    disp(zero(G2));
    fprintf('difference between pole(G1) and eig(A) = %.2e\n', maxd);
    fprintf('verdict: %s\n', verdict);

    subplot(2, 2, k);
    z1 = zero(G1);
    z2 = zero(G2);
    plot(real(p), imag(p), 'kx', 'MarkerSize', 12, 'LineWidth', 2);
    hold on;
    plot(real(z1), imag(z1), 'bo', 'MarkerSize', 9, 'LineWidth', 1.5);
    plot(real(z2), imag(z2), 'rs', 'MarkerSize', 9, 'LineWidth', 1.5);
    grid on;
    title(['Equilibrium ' P.eqTitle{k}]);
    xlabel('Re(s)');
    ylabel('Im(s)');
    legend('poles', 'zeros of G1', 'zeros of G2');
    axis([-7 7 -7 7]);
end

exportgraphics(gcf, 'figures/p2_pzmaps.png', 'Resolution', 200);
fprintf('\nSaved figures/p2_pzmaps.png\n');
