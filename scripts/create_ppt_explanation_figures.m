function create_ppt_explanation_figures()
%CREATE_PPT_EXPLANATION_FIGURES Generate standalone explanation figures for PPT.

out_dir = fullfile(pwd, 'results');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

set(groot, 'defaultAxesFontName', 'Microsoft YaHei');
set(groot, 'defaultTextFontName', 'Microsoft YaHei');
set(groot, 'defaultFigureColor', 'w');

theme.navy = [32, 52, 137] / 255;
theme.blue = [66, 113, 198] / 255;
theme.lightBlue = [227, 238, 250] / 255;
theme.lineBlue = [112, 151, 224] / 255;
theme.orange = [242, 126, 37] / 255;
theme.green = [46, 150, 95] / 255;
theme.red = [210, 58, 48] / 255;
theme.gray = [0.45, 0.45, 0.45];
theme.lightGray = [0.96, 0.96, 0.96];

make_simulation_scene(out_dir, theme);
make_control_flow(out_dir, theme);
make_training_pipeline(out_dir, theme);
make_decision_inputs(out_dir, theme);
make_result_dashboard(out_dir, theme);

fprintf('PPT explanation figures generated in: %s\n', out_dir);
end

function make_simulation_scene(out_dir, theme)
fig = new_canvas();

ax = axes('Position', [0.035, 0.065, 0.625, 0.850]);
hold(ax, 'on');
axis(ax, 'equal');
axis(ax, [-11.5, 12.5, -10.5, 12.0]);
axis(ax, 'off');

theta = linspace(0, 2*pi, 220);
cx = 0;
cy = 0;
R = 4.0;
fill(ax, cx + R*cos(theta), cy + R*sin(theta), [0.92, 0.92, 0.92], ...
    'EdgeColor', theme.gray, 'LineWidth', 1.5);
for a = 0:15:345
    rr = [0, R];
    plot(ax, rr*cosd(a), rr*sind(a), 'Color', [0.80, 0.80, 0.80], 'LineWidth', 0.5);
end

orbitR = 7.2;
plot(ax, orbitR*cos(theta), orbitR*sin(theta), '--', 'Color', theme.navy, 'LineWidth', 2);
plot(ax, (orbitR+0.9)*cos(theta), (orbitR+0.9)*sin(theta), ':', 'Color', theme.lineBlue, 'LineWidth', 1.4);

uav_angle = 35;
uav = orbitR * [cosd(uav_angle), sind(uav_angle)];
plot(ax, uav(1), uav(2), 'o', 'MarkerFaceColor', theme.blue, 'MarkerEdgeColor', 'w', 'MarkerSize', 13);
plot(ax, [uav(1)-0.8, uav(1)+0.8], [uav(2), uav(2)], 'Color', theme.navy, 'LineWidth', 2);
plot(ax, [uav(1), uav(1)], [uav(2)-0.8, uav(2)+0.8], 'Color', theme.navy, 'LineWidth', 2);
text(ax, uav(1)+0.7, uav(2)+0.8, '无人机', 'FontSize', 13, 'FontWeight', 'bold', 'Color', theme.navy);

surf_point = R * [cosd(uav_angle), sind(uav_angle)];
plot(ax, [uav(1), surf_point(1)], [uav(2), surf_point(2)], '-', 'Color', theme.orange, 'LineWidth', 2);
text(ax, 5.6, 1.6, '相机视线', 'FontSize', 12, 'FontWeight', 'bold', 'Color', theme.orange);

def_angles = [105, 190, 260, 315];
for k = 1:numel(def_angles)
    p = R * [cosd(def_angles(k)), sind(def_angles(k))];
    plot(ax, p(1), p(2), 's', 'MarkerFaceColor', theme.red, 'MarkerEdgeColor', 'w', 'MarkerSize', 8);
end
text(ax, -2.4, -0.2, {'圆柱类结构', '桥墩/塔筒/基础桩'}, ...
    'HorizontalAlignment', 'center', 'FontSize', 12, 'FontWeight', 'bold', 'Color', theme.gray);

for y = [-7.5, -5.7, -3.9]
    quiver(ax, -10.8, y, 3.0, 0, 0, 'Color', theme.orange, 'LineWidth', 2.4, 'MaxHeadSize', 0.75);
end
text(ax, -11.0, -2.7, '海风/阵风扰动', 'FontSize', 15, 'FontWeight', 'bold', 'Color', theme.orange);

draw_label([0.690, 0.785, 0.260, 0.075], '仿真对象', theme.navy, 21, true);
draw_small_box([0.685, 0.660, 0.250, 0.105], {'圆柱结构：桥墩/塔筒/平台立柱'}, theme);
draw_small_box([0.685, 0.530, 0.250, 0.105], {'巡检路径：定距绕飞 + 垂直上升'}, theme);
draw_small_box([0.685, 0.400, 0.250, 0.105], {'扰动环境：海风 + 阵风 + 近壁面效应'}, theme);
draw_small_box([0.685, 0.270, 0.250, 0.105], {'输出结果：轨迹误差 + 覆盖率 + 召回率'}, theme);
draw_label([0.590, 0.135, 0.390, 0.070], '用于说明：为什么圆柱体可以代表多类近海设施', theme.orange, 14, true);

exportgraphics(fig, fullfile(out_dir, 'ppt_explain_simulation_scene.png'), 'Resolution', 240);
close(fig);
end

function make_control_flow(out_dir, theme)
fig = new_canvas();

draw_label([0.285, 0.845, 0.430, 0.055], '扰动补偿轨迹跟踪控制流程', theme.orange, 20, true);

draw_block([0.055, 0.590, 0.145, 0.095], {'参考轨迹', 'p_d, v_d, a_d'}, theme.lightBlue, theme);
draw_block([0.250, 0.590, 0.145, 0.095], {'误差计算', 'e_p, e_v'}, theme.lightBlue, theme);
draw_block([0.445, 0.590, 0.150, 0.095], {'串级控制器', 'K_p e_p + K_d e_v'}, theme.lightBlue, theme);
draw_block([0.650, 0.590, 0.145, 0.095], {'推力/力矩', 'T, \tau'}, theme.lightBlue, theme);
draw_block([0.835, 0.590, 0.120, 0.095], {'六自由度', '无人机'}, theme.lightBlue, theme);

draw_arrow([0.200, 0.637], [0.250, 0.637], theme.navy, 2);
draw_arrow([0.395, 0.637], [0.445, 0.637], theme.navy, 2);
draw_arrow([0.595, 0.637], [0.650, 0.637], theme.navy, 2);
draw_arrow([0.795, 0.637], [0.835, 0.637], theme.navy, 2);

draw_block([0.445, 0.335, 0.150, 0.095], {'扰动估计器', 'a_{actual}-a_{model}'}, [1.00, 0.93, 0.86], theme);
draw_block([0.650, 0.335, 0.145, 0.095], {'外部扰动', '风场/壁面效应'}, [1.00, 0.93, 0.86], theme);

draw_arrow([0.895, 0.590], [0.895, 0.470], theme.navy, 2);
draw_arrow([0.895, 0.470], [0.520, 0.470], theme.navy, 2);
draw_arrow([0.520, 0.470], [0.520, 0.430], theme.navy, 2);
draw_arrow([0.595, 0.383], [0.650, 0.383], theme.orange, 2);
draw_arrow([0.722, 0.430], [0.722, 0.590], theme.orange, 2);
draw_arrow([0.520, 0.335], [0.520, 0.590], theme.orange, 2);

draw_label([0.090, 0.230, 0.810, 0.070], ...
    '核心思想：用实际加速度与模型加速度的偏差估计扰动，再在控制律中反向补偿，降低近结构绕飞误差。', ...
    theme.navy, 16, true);

exportgraphics(fig, fullfile(out_dir, 'ppt_explain_control_flow.png'), 'Resolution', 240);
close(fig);
end

function make_training_pipeline(out_dir, theme)
fig = new_canvas();

draw_label([0.270, 0.845, 0.460, 0.055], '裂缝识别模型训练与接入流程', theme.orange, 20, true);

xs = [0.040, 0.230, 0.420, 0.610, 0.800];
labels = {
    {'SDNET2018', '裂缝/正常图像'}
    {'数据划分', '训练/验证/测试'}
    {'图像预处理', '尺寸统一/增强'}
    {'轻量级CNN', 'SqueezeNet迁移学习'}
    {'裂缝概率', 'P_{crack}'}
};

for i = 1:numel(xs)
    draw_block([xs(i), 0.535, 0.155, 0.145], labels{i}, theme.lightBlue, theme);
    if i < numel(xs)
        draw_arrow([xs(i)+0.155, 0.608], [xs(i+1), 0.608], theme.navy, 2);
    end
end

draw_block([0.180, 0.285, 0.210, 0.120], {'训练评价', '准确率/召回率/F1'}, [1.00, 0.93, 0.86], theme);
draw_block([0.610, 0.285, 0.210, 0.120], {'巡检决策接入', '概率进入效用函数'}, [1.00, 0.93, 0.86], theme);
draw_arrow([0.688, 0.535], [0.285, 0.405], theme.orange, 2);
draw_arrow([0.878, 0.535], [0.715, 0.405], theme.orange, 2);

draw_label([0.100, 0.145, 0.800, 0.085], ...
    '用于说明：项目中的缺陷识别不是规则假设，而是利用真实裂缝数据训练模型，再把概率输出接入自主补拍。', ...
    theme.navy, 16, true);

exportgraphics(fig, fullfile(out_dir, 'ppt_explain_training_pipeline.png'), 'Resolution', 240);
close(fig);
end

function make_decision_inputs(out_dir, theme)
fig = new_canvas();

draw_label([0.260, 0.845, 0.480, 0.055], '自主重巡检决策输入与输出', theme.orange, 20, true);

center = [0.400, 0.430, 0.220, 0.160];
draw_block(center, {'综合效用评分', 'U_i'}, theme.lightBlue, theme);

inputs = {
    [0.055, 0.670, 0.215, 0.115], {'裂缝概率', 'P_{crack,i}'}
    [0.055, 0.430, 0.215, 0.115], {'识别不确定性', '\sigma_i'}
    [0.055, 0.190, 0.215, 0.115], {'图像质量', 'Q_i'}
    [0.735, 0.670, 0.215, 0.115], {'路径代价', 'D_i'}
    [0.735, 0.430, 0.215, 0.115], {'飞行风险', 'R_i'}
};

for i = 1:size(inputs, 1)
    draw_block(inputs{i, 1}, inputs{i, 2}, [1, 1, 1], theme);
    if inputs{i, 1}(1) < 0.5
        draw_arrow([inputs{i, 1}(1)+inputs{i, 1}(3), inputs{i, 1}(2)+0.057], ...
            [center(1), center(2)+center(4)/2], theme.navy, 1.8);
    else
        draw_arrow([inputs{i, 1}(1), inputs{i, 1}(2)+0.057], ...
            [center(1)+center(3), center(2)+center(4)/2], theme.navy, 1.8);
    end
end

draw_block([0.385, 0.150, 0.250, 0.125], {'TopK候选区域', '生成补拍航点'}, [1.00, 0.93, 0.86], theme);
draw_arrow([0.510, 0.430], [0.510, 0.275], theme.orange, 2.2);

draw_label([0.105, 0.055, 0.790, 0.075], ...
    '决策目标：有限时间内优先补拍高风险、高不确定、低质量区域，从而减少漏检。', ...
    theme.navy, 16, true);

exportgraphics(fig, fullfile(out_dir, 'ppt_explain_decision_inputs.png'), 'Resolution', 240);
close(fig);
end

function make_result_dashboard(out_dir, theme)
fig = new_canvas();

draw_label([0.280, 0.850, 0.440, 0.055], '项目关键仿真结果总览', theme.orange, 20, true);

cards = {
    [0.045, 0.620, 0.215, 0.170], {'平均跟踪误差', '1.164 m → 0.615 m', '扰动补偿后降低'}
    [0.285, 0.620, 0.215, 0.170], {'最大跟踪误差', '4.282 m → 1.990 m', '峰值偏差降低'}
    [0.525, 0.620, 0.215, 0.170], {'缺陷召回率', '63.2% → 67.5%', '补拍后提升'}
    [0.765, 0.620, 0.190, 0.170], {'漏检数量', '42 → 37', '漏检减少'}
};

for i = 1:size(cards, 1)
    draw_metric_card(cards{i, 1}, cards{i, 2}, theme);
end

ax1 = axes('Position', [0.075, 0.175, 0.395, 0.335]);
bar(ax1, [1.164, 0.615], 0.55, 'FaceColor', theme.blue, 'EdgeColor', 'none');
set(ax1, 'XTickLabel', {'普通控制', '扰动补偿'}, 'FontName', 'Microsoft YaHei', 'FontSize', 15);
ylabel(ax1, '平均跟踪误差(m)');
title(ax1, '控制效果对比', 'FontWeight', 'bold', 'FontSize', 17);
grid(ax1, 'on');
ylim(ax1, [0, 1.35]);
text(ax1, 1:2, [1.164, 0.615]+0.06, {'1.164', '0.615'}, 'HorizontalAlignment', 'center', ...
    'FontWeight', 'bold', 'Color', theme.navy);

ax2 = axes('Position', [0.545, 0.175, 0.395, 0.335]);
bar(ax2, [63.2, 67.5], 0.55, 'FaceColor', theme.green, 'EdgeColor', 'none');
set(ax2, 'XTickLabel', {'补拍前', '补拍后'}, 'FontName', 'Microsoft YaHei', 'FontSize', 15);
ylabel(ax2, '召回率(%)');
title(ax2, '视觉重巡检效果', 'FontWeight', 'bold', 'FontSize', 17);
grid(ax2, 'on');
ylim(ax2, [55, 72]);
text(ax2, 1:2, [63.2, 67.5]+0.8, {'63.2%', '67.5%'}, 'HorizontalAlignment', 'center', ...
    'FontWeight', 'bold', 'Color', theme.navy);

draw_label([0.095, 0.060, 0.810, 0.070], ...
    '用于总结：控制算法降低绕飞误差，重巡检策略提高缺陷召回并减少漏检，验证完整闭环有效。', ...
    theme.navy, 15, true);

exportgraphics(fig, fullfile(out_dir, 'ppt_explain_result_dashboard.png'), 'Resolution', 240);
close(fig);
end

function fig = new_canvas()
fig = figure('Visible', 'off', 'Position', [100, 100, 1366, 768], 'Color', 'w');
axis off;
annotation('rectangle', [0.005, 0.005, 0.990, 0.990], ...
    'FaceColor', 'none', 'EdgeColor', [0.86, 0.86, 0.86], 'LineWidth', 0.7);
end

function draw_block(pos, lines, face, theme)
annotation('rectangle', pos, 'FaceColor', face, 'EdgeColor', theme.lineBlue, 'LineWidth', 2.3);
annotation('textbox', [pos(1)+0.010, pos(2)+0.012, pos(3)-0.020, pos(4)-0.024], ...
    'String', lines, 'EdgeColor', 'none', 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'middle', 'FontSize', 17, 'FontWeight', 'bold', 'Color', theme.navy);
end

function draw_small_box(pos, lines, theme)
annotation('rectangle', pos, 'FaceColor', theme.lightBlue, 'EdgeColor', theme.lineBlue, 'LineWidth', 2.1);
annotation('textbox', [pos(1)+0.010, pos(2)+0.010, pos(3)-0.020, pos(4)-0.020], ...
    'String', lines, 'EdgeColor', 'none', 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'middle', 'FontSize', 15, 'FontWeight', 'bold', 'Color', theme.navy);
end

function draw_metric_card(pos, lines, theme)
annotation('rectangle', pos, 'FaceColor', theme.lightBlue, 'EdgeColor', theme.lineBlue, 'LineWidth', 2.2);
annotation('textbox', [pos(1)+0.010, pos(2)+0.112, pos(3)-0.020, 0.045], ...
    'String', lines{1}, 'EdgeColor', 'none', 'HorizontalAlignment', 'center', ...
    'FontSize', 15, 'FontWeight', 'bold', 'Color', theme.navy);
annotation('textbox', [pos(1)+0.010, pos(2)+0.062, pos(3)-0.020, 0.045], ...
    'String', lines{2}, 'EdgeColor', 'none', 'HorizontalAlignment', 'center', ...
    'FontSize', 18, 'FontWeight', 'bold', 'Color', theme.orange);
annotation('textbox', [pos(1)+0.010, pos(2)+0.022, pos(3)-0.020, 0.035], ...
    'String', lines{3}, 'EdgeColor', 'none', 'HorizontalAlignment', 'center', ...
    'FontSize', 13, 'FontWeight', 'bold', 'Color', theme.gray);
end

function draw_label(pos, str, color, font_size, bold)
weight = 'normal';
if bold
    weight = 'bold';
end
annotation('textbox', pos, 'String', str, 'EdgeColor', 'none', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
    'FontSize', font_size + 3, 'FontWeight', weight, 'Color', color);
end

function draw_arrow(p1, p2, color, width)
annotation('arrow', [p1(1), p2(1)], [p1(2), p2(2)], 'Color', color, 'LineWidth', width + 0.8);
end
