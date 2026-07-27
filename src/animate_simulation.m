% ANIMATE_SIMULATION.M
% Create a 3D animation of the UAV inspection trajectory.
%
% INPUT:
%   result - result struct from simulate_uav (single scenario+controller)
%   sp     - simulation parameters
%   fps    - animation playback speed multiplier (default: 4x real-time)
%
% OUTPUT: (file saved to results/)
%   fig_animation.png - final frame of the animation

function animate_simulation(result, sp, fps)
    if nargin < 3
        fps = 4;  % play 4x faster than real-time
    end

    font_name = 'Microsoft YaHei';
    scenario_labels = struct('A', '场景A：无扰动', ...
                             'B', '场景B：海风 + 阵风', ...
                             'C', '场景C：海风 + 阵风 + 近结构扰动');
    controller_labels = struct('PID', 'PID控制', ...
                               'LQR', 'LQR控制', ...
                               'DistComp', '扰动补偿控制');
    scenario_label = scenario_labels.(result.scenario);
    controller_label = controller_labels.(result.controller);

    state = result.state;
    ref   = result.ref;
    t     = result.t;
    N     = ref.N;
    dt    = sp.dt;

    fig = figure('Name', '无人机巡检动画', 'Position', [100, 100, 900, 700]);
    hold on; grid on; axis equal;

    % Draw cylinder structure
    [cx, cy, cz] = cylinder(sp.R, 80);
    cz = cz * sp.H;
    surf(cx, cy, cz, 'FaceAlpha', 0.2, 'EdgeColor', [0.6 0.6 0.6], ...
         'FaceColor', [0.75 0.75 0.75], 'DisplayName', '巡检结构');

    % Reference trajectory (full path preview, dashed)
    h_ref = plot3(ref.pos(1,:), ref.pos(2,:), ref.pos(3,:), ...
                  'k--', 'LineWidth', 1.0, 'DisplayName', '参考轨迹');

    % Actual trajectory (drawn incrementally)
    h_actual = plot3(NaN, NaN, NaN, 'b-', 'LineWidth', 1.5, 'DisplayName', '实际轨迹');

    % UAV marker (triangle/point)
    h_uav = plot3(NaN, NaN, NaN, 'ro', 'MarkerSize', 8, ...
                  'MarkerFaceColor', 'r', 'DisplayName', '无人机');

    xlabel('X方向位置 (m)', 'FontName', font_name);
    ylabel('Y方向位置 (m)', 'FontName', font_name);
    zlabel('高度 Z (m)', 'FontName', font_name);
    title(sprintf('%s - %s', scenario_label, controller_label), 'FontName', font_name);
    legend('Location', 'best', 'FontName', font_name);
    set(gca, 'FontName', font_name);
    view(40, 30);

    % Animation loop with downsampling for speed
    step = max(1, round(fps));
    for k = 1:step:N
        % Update actual trajectory
        set(h_actual, 'XData', state(1, 1:k), ...
                      'YData', state(2, 1:k), ...
                      'ZData', state(3, 1:k));

        % Update UAV marker position
        set(h_uav, 'XData', state(1, k), ...
                   'YData', state(2, k), ...
                   'ZData', state(3, k));

        % Update title with time
        title(sprintf('%s - %s | 时间 = %.1f s', ...
              scenario_label, controller_label, t(k)), 'FontName', font_name);

        drawnow;
        pause(dt * step / fps);
    end

    % Save final frame
    saveas(fig, fullfile('results', 'fig_animation.png'));
    fprintf('  [Animate] Animation complete, final frame saved.\n');
end
