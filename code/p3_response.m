P = params();
if ~exist('figures', 'dir')
    mkdir('figures');
end
load('p3_gains.mat', 'D');
opts = odeset('RelTol', 1e-8, 'AbsTol', 1e-10, 'MaxStep', 0.01);

eqIdx = [1 1 2 3];
start = [0.07 0; 0.12 0; 0.5 2.5; 0.3 0.3];
tEnd = [6 6 10 10];
label = {'upright, 0.07 rad (recovers)', 'upright, 0.12 rad (falls)', ...
         '(0,pi), large start (recovers)', '(pi,pi), 0.3 rad (recovers)'};

fprintf('\nPHASE 3: CLOSED-LOOP RESPONSES\n');
figure('Name', 'Closed-loop responses', 'Position', [50 50 1300 800]);

for c = 1:4
    i = eqIdx(c);
    xs = [D(i).eq'; 0; 0];
    x0 = xs + [start(c,:)'; 0; 0];
    K = D(i).K;

    tauFun = @(t, x) -K * angle_err(x, xs);
    [t, X] = ode45(@(t, x) acrobot_dyn(t, x, P, tauFun), [0 tEnd(c)], x0, opts);

    E = angle_err(X', xs);
    tau = -K * E;
    tau = max(min(tau, P.tau_max), -P.tau_max);

    atLimit = abs(tau) >= P.tau_max - 1e-6;
    dt = t(2:end)' - t(1:end-1)';
    tLimit = sum(dt .* atLimit(1:end-1));

    fprintf('%s: final error = %.2e, peak tau = %.1f N m, time at limit = %.2f s\n', ...
            label{c}, norm(E(:,end)), max(abs(tau)), tLimit);

    subplot(2, 4, c);
    plot(t, E(1,:), 'b', 'LineWidth', 1.4);
    hold on;
    plot(t, E(2,:), 'r', 'LineWidth', 1.4);
    grid on;
    xlabel('t [s]');
    ylabel('angle error [rad]');
    title(label{c});
    legend('q1 error', 'q2 error', 'Location', 'best');

    subplot(2, 4, c + 4);
    plot(t, tau, 'k', 'LineWidth', 1.2);
    hold on;
    yline(P.tau_max, 'r--');
    yline(-P.tau_max, 'r--');
    grid on;
    ylim([-25 25]);
    xlabel('t [s]');
    ylabel('tau [N m]');
    title('applied torque');
end

exportgraphics(gcf, 'figures/p3_responses.png', 'Resolution', 200);
fprintf('Saved figures/p3_responses.png\n');
