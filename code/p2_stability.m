P = params();
if ~exist('figures', 'dir'), mkdir('figures'); end

C1 = [1 0 0 0];
C2 = [0 1 0 0];
tol = 1e-9;

fprintf('\n=========== PHASE 2: STABILITY OF THE EQUILIBRIA ===========\n');
figure('Name', 'Pole-zero maps', 'Position', [100 100 900 700]);

for k = 1:4
    q1s = P.eq(k,1);  q2s = P.eq(k,2);
    xs  = [q1s; q2s; 0; 0];

    [A, B] = linearize_eq(q1s, q2s, P);
    Afd = numjac_fd(@(x) acrobot_dyn(0, x, P, []), xs);
    errA = max(abs(A(:) - Afd(:)));

    ev = eig(A);
    rc  = rank(ctrb(A, B));
    ro1 = rank(obsv(A, C1));
    ro2 = rank(obsv(A, C2));

    [G1, G2] = joint_tfs(A, B);
    p  = pole(G1);
    z1 = zero(G1);
    z2 = zero(G2);

    if max(real(ev)) > tol
        verdict = sprintf('UNSTABLE (%d pole(s) in RHP)', sum(real(ev) > tol));
    elseif numel(uniquetol(imag(ev), 1e-6)) == numel(ev)
        verdict = 'MARGINALLY STABLE (distinct poles on imaginary axis)';
    else
        verdict = 'repeated imaginary-axis poles: unstable';
    end

    fprintf('\n--- Equilibrium (q1*, q2*) = %s ---\n', P.eqName{k});
    fprintf('A (linearised):\n');  disp(round(A, 4));
    fprintf('max |A - finite-difference Jacobian| = %.2e\n', errA);
    fprintf('eig(A)          : %s\n', cstr(ev));
    fprintf('rank ctrb(A,B)  : %d   rank obsv(A,C1): %d   rank obsv(A,C2): %d\n', rc, ro1, ro2);
    fprintf('G1(s) = Q1/T :');  G1
    fprintf('G2(s) = Q2/T :');  G2
    fprintf('poles (G1,G2)   : %s\n', cstr(p));
    fprintf('zeros of G1     : %s\n', cstr(z1));
    fprintf('zeros of G2     : %s\n', cstr(z2));
    fprintf('pole(G1) == eig(A)? max difference = %.2e\n', ...
            max(abs(sort_c(p) - sort_c(ev))));
    fprintf('VERDICT         : %s\n', verdict);

    subplot(2, 2, k);
    hold on; grid on;
    plot(real(p),  imag(p),  'kx', 'MarkerSize', 12, 'LineWidth', 2);
    plot(real(z1), imag(z1), 'bo', 'MarkerSize', 9,  'LineWidth', 1.5);
    plot(real(z2), imag(z2), 'rs', 'MarkerSize', 9,  'LineWidth', 1.5);
    xline(0, 'k:');  yline(0, 'k:');
    title(['Equilibrium ' P.eqTitle{k}]);
    xlabel('Re(s)'); ylabel('Im(s)');
    legend('poles', 'zeros of G_1 (q_1)', 'zeros of G_2 (q_2)', 'Location', 'best');
    axis([-7 7 -7 7]);
end

exportgraphics(gcf, fullfile('figures', 'p2_pzmaps.png'), 'Resolution', 200);
fprintf('\nSaved figures/p2_pzmaps.png\n');

function J = numjac_fd(f, x0)
n = numel(x0);  J = zeros(n);  h = 1e-6;
for i = 1:n
    e = zeros(n,1);  e(i) = h;
    J(:,i) = (f(x0 + e) - f(x0 - e)) / (2*h);
end
end

function s = cstr(z)
z = sort_c(z);  s = '';
for i = 1:numel(z)
    if abs(imag(z(i))) < 1e-9
        s = [s sprintf('%+.3f   ', real(z(i)))];
    else
        s = [s sprintf('%+.3f%+.3fj   ', real(z(i)), imag(z(i)))];
    end
end
end

function z = sort_c(z)
z = z(:);
[~, i] = sortrows([round(real(z), 6), round(imag(z), 6)]);
z = z(i);
end
