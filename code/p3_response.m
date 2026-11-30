P = params();
if ~exist('figures', 'dir'), mkdir('figures'); end
load('p3_gains.mat', 'D');
opts = odeset('RelTol', 1e-8, 'AbsTol', 1e-10, 'MaxStep', 0.01);

cases = { ...
    1, [0.07 0],   6,  'upright, 0.07 rad (recovers)'; ...
    1, [0.12 0],   6,  'upright, 0.12 rad (falls)'; ...
    2, [0.5 2.5], 10,  '(0,\pi), large start (recovers)'; ...
    3, [0.3 0.3], 10,  '(\pi,\pi), 0.3 rad (recovers)'};

fprintf('\n=========== PHASE 3: CLOSED-LOOP RESPONSES ===========\n');
figure('Name', 'Closed-loop responses', 'Position', [50 50 1300 800]);
for c = 1:size(cases, 1)
    i  = cases{c,1};
    xs = [D(i).eq.'; 0; 0];
    x0 = xs + [cases{c,2}.'; 0; 0];
    K  = D(i).K;
    tauFun = @(t, x) -K * angle_err(x, xs);
    [t, X] = ode45(@(t, x) acrobot_dyn(t, x, P, tauFun), [0 cases{c,3}], x0, opts);

    E   = angle_err(X.', xs);
    tau = max(min(-K*E, P.tau_max), -P.tau_max);
    fprintf('%-34s final |error| = %.2e, peak |tau| = %.1f N m, time at limit = %.2f s\n', ...
            strrep(cases{c,4}, '\', ''), norm(E(:,end)), max(abs(tau)), ...
            sum(diff(t).' .* (abs(tau(1:end-1)) >= P.tau_max - 1e-6)));

    subplot(2, 4, c);
    plot(t, E(1,:), 'b', t, E(2,:), 'r', 'LineWidth', 1.4); grid on;
    xlabel('t [s]'); ylabel('angle error [rad]');
    title(cases{c,4}); legend('\deltaq_1', '\deltaq_2', 'Location', 'best');
    subplot(2, 4, c + 4);
    plot(t, tau, 'k', 'LineWidth', 1.2); grid on; hold on;
    yline([-P.tau_max P.tau_max], 'r--');
    ylim([-25 25]); xlabel('t [s]'); ylabel('\tau [N m]');
    title('applied torque');
end
exportgraphics(gcf, fullfile('figures', 'p3_responses.png'), 'Resolution', 200);
fprintf('Saved figures/p3_responses.png\n');
