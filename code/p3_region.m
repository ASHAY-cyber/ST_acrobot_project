P = params();
if ~exist('figures', 'dir')
    mkdir('figures');
end
load('p3_gains.mat', 'D');
n = 41;
c = (n + 1) / 2;

caseEq = [1 2 3 1 1];
caseR = [1 1 1 0.1 10];
span = [0.4 pi pi 0.4 0.4];

fprintf('\nPHASE 3: REGION OF ATTRACTION (|tau| <= 20 N m)\n');
figure('Name', 'Region of attraction', 'Position', [50 50 1400 430]);

for k = 1:5
    i = caseEq(k);
    xs = [D(i).eq'; 0; 0];
    [A, B] = linearize_eq(D(i).eq(1), D(i).eq(2), P);
    K = lqr(A, B, D(i).Q, caseR(k));
    slow = -max(real(eig(A - B*K)));
    T = max(10, 10/slow);

    gr = linspace(-span(k), span(k), n);
    [G1, G2] = ndgrid(gr, gr);
    X0 = xs + [G1(:)'; G2(:)'; zeros(2, n^2)];
    [ok, peak] = closed_loop_batch(xs, K, X0, T, P);
    ok = reshape(ok, n, n);

    d = sqrt(G1.^2 + G2.^2);
    rs = min(d(~ok));
    if isempty(rs)
        rs = inf;
    end

    j = 0;
    while j < c-1 && ok(c+j+1, c) && ok(c-j-1, c)
        j = j + 1;
    end
    ax1 = gr(c+j);

    j = 0;
    while j < c-1 && ok(c, c+j+1) && ok(c, c-j-1)
        j = j + 1;
    end
    ax2 = gr(c+j);

    fprintf('%s, R = %g, |K1| = %.1f, T = %.1f s: works for %.1f%% of grid, r_safe = %.3f rad, along q1 <= %.3f, along q2 <= %.3f, max tau = %.1f N m\n', ...
            D(i).name, caseR(k), abs(K(1)), T, 100*mean(ok(:)), rs, ax1, ax2, max(peak(ok)));

    if k <= 3
        subplot(1, 3, k);
        imagesc(gr, gr, ok');
        axis xy equal tight;
        colormap([0.85 0.3 0.3; 0.3 0.7 0.4]);
        hold on;
        if isfinite(rs)
            th = linspace(0, 2*pi, 200);
            plot(rs*cos(th), rs*sin(th), 'k--', 'LineWidth', 1.5);
        end
        xlabel('q1 error at start [rad]');
        ylabel('q2 error at start [rad]');
        title(sprintf('%s: green = recovers, r_{safe} = %.2f rad', D(i).title, rs));
    end
end
exportgraphics(gcf, 'figures/p3_roa_angles.png', 'Resolution', 200);


xs = [pi; 0; 0; 0];
g1 = linspace(-0.4, 0.4, n);
g3 = linspace(-2, 2, n);
[G1, G3] = ndgrid(g1, g3);
X0 = xs + [G1(:)'; zeros(1, n^2); G3(:)'; zeros(1, n^2)];
ok = closed_loop_batch(xs, D(1).K, X0, 10, P);
ok = reshape(ok, n, n);

j = 0;
while j < c-1 && ok(c, c+j+1) && ok(c, c-j-1)
    j = j + 1;
end
vmax = g3(c+j);

fprintf('\nUpright, shoulder angle + shoulder velocity: works for %.1f%% of the grid\n', 100*mean(ok(:)));
fprintf('with zero angle error: |shoulder velocity| <= %.2f rad/s\n', vmax);

figure('Name', 'Upright, angle-velocity', 'Position', [100 100 520 430]);
imagesc(g1, g3, ok');
axis xy;
colormap([0.85 0.3 0.3; 0.3 0.7 0.4]);
xlabel('q1 error at start [rad]');
ylabel('initial shoulder velocity [rad/s]');
title('(\pi,0): recovers (green) from shoulder angle + velocity');
exportgraphics(gcf, 'figures/p3_roa_upright_velocity.png', 'Resolution', 200);
fprintf('Saved figures/p3_roa_angles.png and p3_roa_upright_velocity.png\n');
