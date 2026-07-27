% PLOT_RESULTS.M
% Generate all result figures and save to results/ directory.
%
% INPUT:
%   results_all - 3x3 cell array of result structs
%   M           - metrics structure from compute_metrics
%   sp          - simulation parameters
%
% OUTPUT: (files saved to results/)
%   fig_trajectory_3d.png  - 3D trajectory comparison
%   fig_tracking_error.png - tracking error over time
%   fig_surface_distance.png - distance to structure surface
%   fig_control_input.png  - control input magnitude over time
%   fig_metrics_bar.png    - bar chart comparison of key metrics

function plot_results(results_all, M, sp)
    scenarios = {'A', 'B', 'C'};
    scenario_labels = {'场景A：无扰动', ...
                       '场景B：海风 + 阵风', ...
                       '场景C：海风 + 阵风 + 近结构扰动'};
    controllers = {'PID', 'LQR', 'DistComp'};
    controller_labels = {'PID控制', 'LQR控制', '扰动补偿控制'};
    font_name = 'Microsoft YaHei';
    colors = [0.0000 0.4470 0.7410;   % blue
              0.8500 0.3250 0.0980;   % orange
              0.9290 0.6940 0.1250];  % gold
    line_styles = {'-', '--', ':'};               % PID, LQR, DistComp

    %% Figure 1: 3D trajectory comparison (one subplot per scenario)
    fig1 = figure('Name', '三维巡检轨迹对比', 'Position', [50, 50, 1400, 500]);
    for i = 1:3
        subplot(1, 3, i);
        hold on; grid on; axis equal;

        % Draw cylinder (simplified as wireframe circles)
        [cx, cy, cz] = cylinder(sp.R, 60);
        cz = cz * sp.H;
        surf(cx, cy, cz, 'FaceAlpha', 0.15, 'EdgeColor', [0.5 0.5 0.5], 'FaceColor', [0.7 0.7 0.7]);

        % Reference trajectory
        r = results_all{i, 1};
        plot3(r.ref.pos(1,:), r.ref.pos(2,:), r.ref.pos(3,:), 'k--', 'LineWidth', 1.5);

        % Controller trajectories
        for j = 1:3
            rr = results_all{i, j};
            plot3(rr.state(1,:), rr.state(2,:), rr.state(3,:), ...
                  line_styles{j}, 'Color', colors(j,:), 'LineWidth', 1.2);
        end

        xlabel('X方向位置 (m)', 'FontName', font_name);
        ylabel('Y方向位置 (m)', 'FontName', font_name);
        zlabel('高度 Z (m)', 'FontName', font_name);
        title(scenario_labels{i}, 'FontName', font_name);
        legend([{'巡检结构', '参考轨迹'}, controller_labels], 'Location', 'best', 'FontName', font_name);
        set(gca, 'FontName', font_name);
        view(45, 25);
    end
    sgtitle('近海结构无人机三维环绕巡检轨迹', 'FontName', font_name);
    saveas(fig1, fullfile('results', 'fig_trajectory_3d.png'));

    %% Figure 2: Tracking error over time
    fig2 = figure('Name', '轨迹跟踪误差', 'Position', [50, 50, 1400, 500]);
    for i = 1:3
        subplot(1, 3, i);
        hold on; grid on;
        for j = 1:3
            rr = results_all{i, j};
            pos_error = sqrt(sum((rr.state(1:3,:) - rr.ref.pos).^2, 1));
            plot(rr.t, pos_error, 'Color', colors(j,:), 'LineStyle', line_styles{j}, 'LineWidth', 1.2);
        end
        xlabel('时间 (s)', 'FontName', font_name);
        ylabel('位置跟踪误差 (m)', 'FontName', font_name);
        title(scenario_labels{i}, 'FontName', font_name);
        legend(controller_labels, 'Location', 'best', 'FontName', font_name);
        set(gca, 'FontName', font_name);
    end
    sgtitle('轨迹跟踪误差随时间变化', 'FontName', font_name);
    saveas(fig2, fullfile('results', 'fig_tracking_error.png'));

    %% Figure 3: Distance to structure surface
    fig3 = figure('Name', '结构表面距离', 'Position', [50, 50, 1400, 500]);
    for i = 1:3
        subplot(1, 3, i);
        hold on; grid on;
        for j = 1:3
            rr = results_all{i, j};
            r_xy = sqrt(rr.state(1,:).^2 + rr.state(2,:).^2);
            surf_dist = r_xy - sp.R;
            plot(rr.t, surf_dist, 'Color', colors(j,:), 'LineStyle', line_styles{j}, 'LineWidth', 1.2);
        end
        % Safety threshold
        yline(sp.d_safe, 'r--', 'LineWidth', 1.5);
        xlabel('时间 (s)', 'FontName', font_name);
        ylabel('到结构表面距离 (m)', 'FontName', font_name);
        title(scenario_labels{i}, 'FontName', font_name);
        legend([controller_labels, {'安全距离阈值'}], 'Location', 'best', 'FontName', font_name);
        set(gca, 'FontName', font_name);
    end
    sgtitle('无人机到结构表面距离随时间变化', 'FontName', font_name);
    saveas(fig3, fullfile('results', 'fig_surface_distance.png'));

    %% Figure 4: Control input magnitude over time
    fig4 = figure('Name', '控制输入大小', 'Position', [50, 50, 1400, 500]);
    for i = 1:3
        subplot(1, 3, i);
        hold on; grid on;
        for j = 1:3
            rr = results_all{i, j};
            u_norm = sqrt(sum(rr.control.^2, 1));
            plot(rr.t, u_norm, 'Color', colors(j,:), 'LineStyle', line_styles{j}, 'LineWidth', 1.2);
        end
        yline(sp.lqr_R * 4, 'k--', 'LineWidth', 1);  % approximate max acc reference
        xlabel('时间 (s)', 'FontName', font_name);
        ylabel('控制加速度大小 ||u|| (m/s^2)', 'FontName', font_name);
        title(scenario_labels{i}, 'FontName', font_name);
        legend([controller_labels, {'加速度上限参考'}], 'Location', 'best', 'FontName', font_name);
        set(gca, 'FontName', font_name);
    end
    sgtitle('控制输入大小随时间变化', 'FontName', font_name);
    saveas(fig4, fullfile('results', 'fig_control_input.png'));

    %% Figure 5: Metric bar charts
    fig5 = figure('Name', '综合性能指标', 'Position', [100, 100, 1600, 900]);

    metric_names = {'平均轨迹误差 (m)', '最大轨迹误差 (m)', ...
                    '最小结构表面距离 (m)', '安全距离违规次数', ...
                    '控制能耗指标 (m^2/s^3)'};
    metric_fields = {'mean_tracking_error', 'max_tracking_error', ...
                     'min_surface_distance', 'safety_violation_count', ...
                     'control_effort'};

    for m = 1:5
        subplot(2, 3, m);
        % Build data matrix: 3 scenarios x 3 controllers
        data = zeros(3, 3);
        for i = 1:3
            for j = 1:3
                data(i, j) = M(i, j).(metric_fields{m});
            end
        end
        b = bar(data);
        for j = 1:3
            b(j).FaceColor = colors(j,:);
        end
        set(gca, 'XTickLabel', scenarios);
        xlabel('实验场景', 'FontName', font_name);
        ylabel(metric_names{m}, 'FontName', font_name);
        title(metric_names{m}, 'FontName', font_name);
        legend(controller_labels, 'Location', 'best', 'FontName', font_name);
        set(gca, 'FontName', font_name);
        grid on;
    end

    % Summary text in 6th subplot
    subplot(2, 3, 6);
    axis off;
    text_str = {};
    text_str{end+1} = '=== 综合性能结论 ===';
    text_str{end+1} = ' ';
    for i = 1:3
        text_str{end+1} = scenario_labels{i};
        for j = 1:3
            text_str{end+1} = sprintf('  %s：平均误差=%.3fm，最大误差=%.3fm，违规=%d次', ...
                controller_labels{j}, M(i,j).mean_tracking_error, ...
                M(i,j).max_tracking_error, M(i,j).safety_violation_count);
        end
        text_str{end+1} = ' ';
    end
    text(0.05, 0.95, text_str, 'VerticalAlignment', 'top', 'FontSize', 9, 'FontName', font_name);

    sgtitle('不同控制算法综合性能对比', 'FontName', font_name);
    saveas(fig5, fullfile('results', 'fig_metrics_bar.png'));

    fprintf('  [Plot] All figures saved to results/\n');
end
