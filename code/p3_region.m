P = params();
if ~exist('figures', 'dir'), mkdir('figures'); end
load('p3_gains.mat', 'D');
n = 41;
span = [0.4, pi, pi];

fprintf('\n=========== PHASE 3: REGION OF ATTRACTION (|tau| <= 20 N m) ===========\n');
figure('Name', 'Region of attraction', 'Position', [50 50 1400 430]);
for i = 1:numel(D)
    [ok, gr, T, peak] = roa_grid(D(i), D(i).K, span(i), n, P);
    [rs, ax1, ax2] = roa_summary(ok, gr);
    fprintf('%-8s T = %4.1f s  works for %5.1f%% of grid   r_safe = %.3f rad   |dq1| <= %.3f   |dq2| <= %.3f   max |tau| used = %.1f N m\n', ...
            D(i).name, T, 100*mean(ok(:)), rs, ax1, ax2, max(peak(ok)));

    subplot(1, 3, i);
    imagesc(gr, gr, ok.'); axis xy equal tight; colormap([0.85 0.3 0.3; 0.3 0.7 0.4]);
    hold on;
    if isfinite(rs)
        th = linspace(0, 2*pi, 200);
        plot(rs*cos(th), rs*sin(th), 'k--', 'LineWidth', 1.5);
    end
    xlabel('\deltaq_1(0) [rad]'); ylabel('\deltaq_2(0) [rad]');
    title(sprintf('%s: green = recovers, r_{safe} = %.2f rad', D(i).title, rs));
end
exportgraphics(gcf, fullfile('figures', 'p3_roa_angles.png'), 'Resolution', 200);

fprintf('\nUpright (pi,0): region vs R\n');
[A, B] = linearize_eq(pi, 0, P);
for R = [0.1 1 10]
    K = lqr(A, B, D(1).Q, R);
    [ok, gr] = roa_grid(D(1), K, 0.4, n, P);
    [rs, ax1, ax2] = roa_summary(ok, gr);
    fprintf('  R = %-5g |K1| = %6.1f   works for %5.1f%%   r_safe = %.3f   |dq1| <= %.3f   |dq2| <= %.3f\n', ...
            R, abs(K(1)), 100*mean(ok(:)), rs, ax1, ax2);
end

xs = [D(1).eq.'; 0; 0];
g1 = linspace(-0.4, 0.4, n);   g3 = linspace(-2, 2, n);
[G1, G3] = ndgrid(g1, g3);
X0 = xs + [G1(:).'; zeros(1, n^2); G3(:).'; zeros(1, n^2)];
ok = reshape(closed_loop_batch(xs, D(1).K, X0, 10, P), n, n);
fprintf('\nUpright, shoulder angle + shoulder velocity: works for %.1f%% of the grid\n', 100*mean(ok(:)));
fprintf('  with dq1 = 0: |dq1dot| <= %.2f rad/s\n', contiguous(ok((n+1)/2, :), g3, (n+1)/2));
figure('Name', 'Upright, angle-velocity', 'Position', [100 100 520 430]);
imagesc(g1, g3, ok.'); axis xy; colormap([0.85 0.3 0.3; 0.3 0.7 0.4]);
xlabel('\deltaq_1(0) [rad]'); ylabel('initial shoulder velocity [rad/s]');
title('(\pi,0): recovers (green) from shoulder angle + velocity');
exportgraphics(gcf, fullfile('figures', 'p3_roa_upright_velocity.png'), 'Resolution', 200);
fprintf('Saved figures/p3_roa_angles.png and p3_roa_upright_velocity.png\n');

function [ok, gr, T, peak] = roa_grid(Di, K, span, n, P)
xs = [Di.eq.'; 0; 0];
[A, B] = linearize_eq(Di.eq(1), Di.eq(2), P);
slow = -max(real(eig(A - B*K)));
T  = max(10, 10/slow);
gr = linspace(-span, span, n);
[G1, G2] = ndgrid(gr, gr);
X0 = xs + [G1(:).'; G2(:).'; zeros(2, n^2)];
[ok, ~, peak] = closed_loop_batch(xs, K, X0, T, P);
ok = reshape(ok, n, n);
end

function [rs, ax1, ax2] = roa_summary(ok, gr)
[G1, G2] = ndgrid(gr, gr);
d  = hypot(G1, G2);
rs = min(d(~ok));  if isempty(rs), rs = inf; end
c  = (numel(gr) + 1)/2;
ax1 = contiguous(ok(:, c).', gr, c);
ax2 = contiguous(ok(c, :),   gr, c);
end

function a = contiguous(line, gr, c)
if ~line(c), a = 0; return; end
up = c;   while up < numel(gr) && line(up+1), up = up + 1; end
dn = c;   while dn > 1 && line(dn-1), dn = dn - 1; end
a = min(gr(up), -gr(dn));
end
