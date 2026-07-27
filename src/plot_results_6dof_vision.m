% PLOT_RESULTS_6DOF_VISION.M
% Generate result figures for the 6-DOF + vision + re-inspection simulation.
%
% INPUT:
%   r_cascade  - result from the 6DOF cascade controller
%   r_distcomp - result from the 6DOF disturbance-compensation controller
%   M_cascade  - metrics for cascade controller
%   M_distcomp - metrics for disturbance-compensation controller
%   sp         - simulation parameters
%   vp         - vision parameters

function plot_results_6dof_vision(r_cascade, r_distcomp, M_cascade, M_distcomp, sp, vp)
    fprintf('[Plot 6DOF] Generating figures...\n');

    font_name = 'Microsoft YaHei';
    if ~exist(fullfile(pwd, 'results'), 'dir')
        mkdir(fullfile(pwd, 'results'));
    end

    %% Figure 1: 6-DOF trajectory
    fig1 = figure('Name', '六自由度巡检轨迹', 'Position', [50, 50, 1200, 800]);
    hold on; grid on; axis equal;
    [cx, cy, cz] = cylinder(sp.R, 80);
    cz = cz * sp.H;
    surf(cx, cy, cz, 'FaceAlpha', 0.12, 'EdgeColor', [0.5 0.5 0.5], ...
         'FaceColor', [0.7 0.7 0.7], 'DisplayName', '巡检结构');
    plot3(r_distcomp.ref.pos(1,:), r_distcomp.ref.pos(2,:), r_distcomp.ref.pos(3,:), ...
          'k--', 'LineWidth', 1.5, 'DisplayName', '参考轨迹');
    plot3(r_cascade.state(1,:), r_cascade.state(2,:), r_cascade.state(3,:), ...
          'Color', [0.85 0.33 0.10], 'LineWidth', 1.0, 'DisplayName', '普通串级控制');
    plot3(r_distcomp.state(1,:), r_distcomp.state(2,:), r_distcomp.state(3,:), ...
          'Color', [0.00 0.45 0.74], 'LineWidth', 1.2, 'DisplayName', '扰动补偿控制');

    wp = r_distcomp.revisit_waypoints;
    if ~isempty(wp)
        wp_pos = reshape([wp.pos], 3, []);
        scatter3(wp_pos(1,:), wp_pos(2,:), wp_pos(3,:), 80, 'm', 'filled', ...
                 'DisplayName', '自主补拍航点');
    end

    if ~isempty(r_distcomp.surface_grid_before)
        grid_b = r_distcomp.surface_grid_before;
        defect_pos = [];
        for i = 1:length(grid_b)
            if grid_b{i}.has_defect
                defect_pos(:, end+1) = grid_b{i}.center; %#ok<AGROW>
            end
        end
        if ~isempty(defect_pos)
            scatter3(defect_pos(1,:), defect_pos(2,:), defect_pos(3,:), 24, ...
                     'r', 'filled', 'DisplayName', '真实缺陷区域');
        end
    end

    xlabel('X方向位置 (m)', 'FontName', font_name);
    ylabel('Y方向位置 (m)', 'FontName', font_name);
    zlabel('高度 Z (m)', 'FontName', font_name);
    title('六自由度无人机近海结构巡检轨迹', 'FontName', font_name);
    legend('Location', 'best', 'FontName', font_name);
    set(gca, 'FontName', font_name);
    view(45, 25);
    saveas(fig1, fullfile('results', 'fig_6dof_trajectory.png'));

    %% Figure 2: Attitude angles
    fig2 = figure('Name', '六自由度姿态角', 'Position', [50, 50, 1200, 600]);
    t_vec = r_distcomp.t;
    subplot(1,2,1);
    plot(t_vec, rad2deg(r_cascade.state(7,:)), 'r-', 'LineWidth', 1); hold on;
    plot(t_vec, rad2deg(r_cascade.state(8,:)), 'g-', 'LineWidth', 1);
    plot(t_vec, rad2deg(r_cascade.state(9,:)), 'b-', 'LineWidth', 1);
    yline(30, 'k--'); yline(-30, 'k--');
    xlabel('时间 (s)', 'FontName', font_name);
    ylabel('姿态角 (deg)', 'FontName', font_name);
    title('普通串级控制', 'FontName', font_name);
    legend({'滚转角 \phi', '俯仰角 \theta', '偏航角 \psi', '姿态限制'}, 'FontName', font_name);
    grid on; set(gca, 'FontName', font_name);

    subplot(1,2,2);
    plot(t_vec, rad2deg(r_distcomp.state(7,:)), 'r-', 'LineWidth', 1); hold on;
    plot(t_vec, rad2deg(r_distcomp.state(8,:)), 'g-', 'LineWidth', 1);
    plot(t_vec, rad2deg(r_distcomp.state(9,:)), 'b-', 'LineWidth', 1);
    yline(30, 'k--'); yline(-30, 'k--');
    xlabel('时间 (s)', 'FontName', font_name);
    ylabel('姿态角 (deg)', 'FontName', font_name);
    title('扰动补偿控制', 'FontName', font_name);
    legend({'滚转角 \phi', '俯仰角 \theta', '偏航角 \psi', '姿态限制'}, 'FontName', font_name);
    grid on; set(gca, 'FontName', font_name);
    sgtitle('六自由度姿态角随时间变化', 'FontName', font_name);
    saveas(fig2, fullfile('results', 'fig_6dof_attitude.png'));

    %% Figure 3: Tracking error
    fig3 = figure('Name', '六自由度轨迹误差', 'Position', [50, 50, 1000, 500]);
    err_c = sqrt(sum((r_cascade.state(1:3,:) - r_cascade.ref.pos).^2, 1));
    err_d = sqrt(sum((r_distcomp.state(1:3,:) - r_distcomp.ref.pos).^2, 1));
    plot(t_vec, err_c, 'Color', [0.85 0.33 0.10], 'LineWidth', 1.2); hold on;
    plot(t_vec, err_d, 'Color', [0.00 0.45 0.74], 'LineWidth', 1.2);
    xlabel('时间 (s)', 'FontName', font_name);
    ylabel('位置跟踪误差 (m)', 'FontName', font_name);
    title('六自由度模型轨迹误差对比', 'FontName', font_name);
    legend({'普通串级控制', '扰动补偿控制'}, 'FontName', font_name);
    grid on; set(gca, 'FontName', font_name);
    saveas(fig3, fullfile('results', 'fig_6dof_tracking_error.png'));

    if isempty(r_distcomp.surface_grid_before)
        fprintf('[Plot 6DOF] No vision data, skipping surface plots.\n');
        return;
    end

    gb = r_distcomp.surface_grid_before;
    ga = r_distcomp.surface_grid_after;
    nt = vp.theta_bins;
    nz = vp.z_bins;
    theta_axis = linspace(0, 360, nt);
    z_axis = linspace(0, sp.H, nz);

    true_map = zeros(nt, nz);
    before_map = zeros(nt, nz);
    after_map = zeros(nt, nz);
    coverage_map = zeros(nt, nz);
    quality_map = zeros(nt, nz);
    prob_map = zeros(nt, nz);

    for iz = 1:nz
        for it = 1:nt
            idx = (iz-1)*nt + it;
            true_map(it,iz) = gb{idx}.has_defect;
            before_map(it,iz) = gb{idx}.detected;
            after_map(it,iz) = ga{idx}.detected;
            coverage_map(it,iz) = gb{idx}.observed_count > 0;
            quality_map(it,iz) = gb{idx}.best_quality;
            prob_map(it,iz) = gb{idx}.defect_probability;
        end
    end

    %% Figure 4: Surface recognition before and after revisit
    fig4 = figure('Name', '重巡检前后识别结果', 'Position', [50, 50, 1400, 800]);
    subplot(2,3,1);
    imagesc(theta_axis, z_axis, true_map'); axis xy; colormap(gca, 'hot'); colorbar;
    title('真实缺陷分布', 'FontName', font_name);
    xlabel('圆柱周向角度 (deg)', 'FontName', font_name); ylabel('高度 Z (m)', 'FontName', font_name);

    subplot(2,3,2);
    imagesc(theta_axis, z_axis, before_map'); axis xy; colormap(gca, 'hot'); colorbar;
    title(sprintf('第一轮识别结果：召回率 %.1f%%', M_distcomp.defect_recall_before*100), 'FontName', font_name);
    xlabel('圆柱周向角度 (deg)', 'FontName', font_name); ylabel('高度 Z (m)', 'FontName', font_name);

    subplot(2,3,3);
    imagesc(theta_axis, z_axis, after_map'); axis xy; colormap(gca, 'hot'); colorbar;
    title(sprintf('补拍后识别结果：召回率 %.1f%%', M_distcomp.defect_recall_after*100), 'FontName', font_name);
    xlabel('圆柱周向角度 (deg)', 'FontName', font_name); ylabel('高度 Z (m)', 'FontName', font_name);

    subplot(2,3,4);
    imagesc(theta_axis, z_axis, coverage_map'); axis xy; colormap(gca, [1 1 1; 0.5 0.7 1]);
    title(sprintf('第一轮覆盖区域：覆盖率 %.1f%%', M_distcomp.coverage_before*100), 'FontName', font_name);
    xlabel('圆柱周向角度 (deg)', 'FontName', font_name); ylabel('高度 Z (m)', 'FontName', font_name);

    subplot(2,3,5);
    imagesc(theta_axis, z_axis, max(after_map - before_map, 0)'); axis xy; colormap(gca, 'cool'); colorbar;
    title('补拍新增识别区域', 'FontName', font_name);
    xlabel('圆柱周向角度 (deg)', 'FontName', font_name); ylabel('高度 Z (m)', 'FontName', font_name);

    subplot(2,3,6);
    missed_map = true_map & ~after_map;
    imagesc(theta_axis, z_axis, missed_map'); axis xy; colormap(gca, 'hot'); colorbar;
    title(sprintf('补拍后漏检缺陷：%d 个网格', M_distcomp.missed_defect_count_after), 'FontName', font_name);
    xlabel('圆柱周向角度 (deg)', 'FontName', font_name); ylabel('高度 Z (m)', 'FontName', font_name);
    sgtitle('重巡检前后结构表面识别结果对比', 'FontName', font_name);
    saveas(fig4, fullfile('results', 'fig_vision_surface_map_before_after.png'));

    %% Figure 5: Image quality map
    fig5 = figure('Name', '图像质量分布', 'Position', [100, 100, 900, 520]);
    imagesc(theta_axis, z_axis, quality_map'); axis xy; colorbar; colormap(gca, 'parula'); caxis([0 1]);
    title('结构表面图像质量分布', 'FontName', font_name);
    xlabel('圆柱周向角度 (deg)', 'FontName', font_name);
    ylabel('高度 Z (m)', 'FontName', font_name);
    set(gca, 'FontName', font_name);
    saveas(fig5, fullfile('results', 'fig_image_quality_map.png'));

    %% Figure 6: Re-inspection decision
    fig6 = figure('Name', '自主重巡检决策', 'Position', [100, 100, 1000, 500]);
    subplot(1,2,1);
    imagesc(theta_axis, z_axis, prob_map'); axis xy; colorbar; colormap(gca, 'hot'); hold on;
    title('缺陷置信度与补拍航点', 'FontName', font_name);
    xlabel('圆柱周向角度 (deg)', 'FontName', font_name);
    ylabel('高度 Z (m)', 'FontName', font_name);
    if ~isempty(r_distcomp.revisit_waypoints)
        wpl = r_distcomp.revisit_waypoints;
        for w = 1:length(wpl)
            cell_i = gb{wpl(w).cell_idx};
            plot(rad2deg(cell_i.theta), cell_i.z, 'go', 'MarkerSize', 10, 'LineWidth', 2);
        end
    else
        text(20, sp.H/2, '未生成补拍航点', 'FontName', font_name);
    end

    subplot(1,2,2);
    if ~isempty(r_distcomp.revisit_waypoints)
        wpl = r_distcomp.revisit_waypoints;
        wp_prob = zeros(length(wpl),1);
        for w = 1:length(wpl)
            wp_prob(w) = gb{wpl(w).cell_idx}.defect_probability;
        end
        bar(wp_prob);
        ylim([0 1]);
        xlabel('补拍航点编号', 'FontName', font_name);
        ylabel('缺陷置信度', 'FontName', font_name);
        title('补拍航点对应缺陷置信度', 'FontName', font_name);
    else
        axis off;
        text(0.1, 0.5, '未触发自主重巡检', 'FontName', font_name);
    end
    grid on; set(gca, 'FontName', font_name);
    sgtitle('自主重巡检航点决策结果', 'FontName', font_name);
    saveas(fig6, fullfile('results', 'fig_reinspection_decision.png'));

    %% Figure 7: Vision metrics
    fig7 = figure('Name', '视觉识别指标', 'Position', [100, 100, 1200, 520]);
    cv_percent = [M_cascade.coverage_before*100, M_cascade.defect_recall_before*100, M_cascade.defect_recall_after*100];
    dv_percent = [M_distcomp.coverage_before*100, M_distcomp.defect_recall_before*100, M_distcomp.defect_recall_after*100];
    cv_count = [M_cascade.missed_defect_count_before, M_cascade.missed_defect_count_after, ...
                M_cascade.false_positive_count_before, M_cascade.false_positive_count_after];
    dv_count = [M_distcomp.missed_defect_count_before, M_distcomp.missed_defect_count_after, ...
                M_distcomp.false_positive_count_before, M_distcomp.false_positive_count_after];

    subplot(1,2,1);
    b1 = bar([cv_percent; dv_percent]');
    b1(1).FaceColor = [0.85 0.33 0.10];
    b1(2).FaceColor = [0.00 0.45 0.74];
    set(gca, 'XTickLabel', {'覆盖率', '补拍前召回率', '补拍后召回率'}, 'FontName', font_name);
    ylabel('百分比 (%)', 'FontName', font_name);
    legend({'普通串级控制', '扰动补偿控制'}, 'FontName', font_name);
    title('覆盖率与缺陷召回率', 'FontName', font_name);
    grid on;

    subplot(1,2,2);
    b2 = bar([cv_count; dv_count]');
    b2(1).FaceColor = [0.85 0.33 0.10];
    b2(2).FaceColor = [0.00 0.45 0.74];
    set(gca, 'XTickLabel', {'补拍前漏检', '补拍后漏检', '补拍前误检', '补拍后误检'}, 'FontName', font_name);
    ylabel('网格数量', 'FontName', font_name);
    legend({'普通串级控制', '扰动补偿控制'}, 'FontName', font_name);
    title('漏检与误检数量', 'FontName', font_name);
    grid on;

    sgtitle('视觉识别与自主重巡检性能指标', 'FontName', font_name);
    saveas(fig7, fullfile('results', 'fig_vision_metrics_bar.png'));

    fprintf('[Plot 6DOF] All figures saved to results/.\n');
end
