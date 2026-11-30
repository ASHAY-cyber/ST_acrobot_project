P = params();
if ~exist('figures', 'dir'), mkdir('figures'); end

D(1).name = '(pi,0)';  D(1).title = '(\pi,0)';   D(1).eq = [pi 0];
D(1).Q = diag([10 10 1 1]);     D(1).R = 1;
D(2).name = '(0,pi)';  D(2).title = '(0,\pi)';   D(2).eq = [0 pi];
D(2).Q = diag([100 100 10 10]); D(2).R = 1;
D(3).name = '(pi,pi)'; D(3).title = '(\pi,\pi)'; D(3).eq = [pi pi];
D(3).Q = diag([100 100 10 10]); D(3).R = 1;

fprintf('\n=========== PHASE 3: LQR DESIGN ===========\n');
for i = 1:numel(D)
    [A, B] = linearize_eq(D(i).eq(1), D(i).eq(2), P);
    K  = lqr(A, B, D(i).Q, D(i).R);
    cl = eig(A - B*K);
    D(i).A = A;  D(i).B = B;  D(i).K = K;  D(i).cl = cl;
    fprintf('\nEquilibrium %s   Q = diag(%s), R = %g\n', D(i).name, mat2str(diag(D(i).Q).'), D(i).R);
    fprintf('  open-loop poles  : %s\n', mat2str(sort(eig(A)).', 4));
    fprintf('  K                : %s\n', mat2str(K, 4));
    fprintf('  closed-loop poles: %s\n', mat2str(sort(cl).', 4));
    fprintf('  torque for a 0.05 rad error in q1 alone: %.1f N m\n', abs(K(1))*0.05);
end

fprintf('\nUpright (pi,0): effect of the torque weight R (Q = diag([10 10 1 1]))\n');
fprintf('     R        K1        K2        K3        K4     slowest pole   |K1| x 0.05 rad\n');
[A, B] = linearize_eq(pi, 0, P);
for R = [0.01 0.1 1 10 100 1e4]
    K  = lqr(A, B, D(1).Q, R);
    cl = eig(A - B*K);
    fprintf('%8g %9.1f %9.1f %9.1f %9.1f %12.2f %14.1f\n', R, K, max(real(cl)), abs(K(1))*0.05);
end
fprintf('As R grows, K stops shrinking: about 232 N m/rad on q1 is the least any\n');
fprintf('stabilising LQR gain needs (the unstable poles +2.24, +6.10 are mirrored to\n');
fprintf('-2.24, -6.10). So 20 N m is used up by an error of roughly 20/232 = 0.09 rad.\n');

save('p3_gains.mat', 'D');
fprintf('\nSaved gains to p3_gains.mat\n');
