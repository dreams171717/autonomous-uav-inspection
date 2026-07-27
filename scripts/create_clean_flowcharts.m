function create_clean_flowcharts()
%CREATE_CLEAN_FLOWCHARTS Generate standalone flowcharts without slide chrome.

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
theme.lightGray = [0.96, 0.96, 0.96];

make_algorithm_overview(out_dir, theme);
make_research_status(out_dir, theme);
make_shortcomings(out_dir, theme);
make_reinspection_loop(out_dir, theme);

fprintf('Clean PPT flowcharts generated in: %s\n', out_dir);
end

function make_algorithm_overview(out_dir, theme)
fig = new_canvas();

boxes = {
    [0.060, 0.650, 0.165, 0.135], {'巡检对象建模', '圆柱结构表面网格'}
    [0.295, 0.650, 0.165, 0.135], {'六自由度无人机', '质量/惯量/姿态限制'}
    [0.530, 0.650, 0.165, 0.135], {'近结构扰动', '海风/阵风/壁面效应'}
    [0.765, 0.650, 0.165, 0.135], {'扰动补偿控制', '稳定绕飞跟踪'}
    [0.765, 0.305, 0.165, 0.135], {'相机观测模型', '距离/视角/运动模糊'}
    [0.530, 0.305, 0.165, 0.135], {'裂缝识别模型', 'SDNET2018概率输出'}
    [0.295, 0.305, 0.165, 0.135], {'自主重巡检', '效用函数/TopK航点'}
    [0.060, 0.305, 0.165, 0.135], {'指标评价', '误差/覆盖率/召回率'}
};

for i = 1:size(boxes, 1)
    draw_box(boxes{i, 1}, boxes{i, 2}, theme);
end

for x = [0.225, 0.460, 0.695]
    draw_arrow([x, 0.718], [x + 0.070, 0.718], theme.navy, 2.0);
end
draw_arrow([0.848, 0.650], [0.848, 0.440], theme.navy, 2.0);
for x = [0.765, 0.530, 0.295]
    draw_arrow([x, 0.373], [x - 0.070, 0.373], theme.navy, 2.0);
end

draw_label([0.245, 0.510, 0.510, 0.070], ...
    '补拍航点反馈到路径与控制模块，形成“控制-感知-决策”闭环', theme.orange, 17, true);

exportgraphics(fig, fullfile(out_dir, 'ppt_flow_algorithm_overview_clean.png'), 'Resolution', 240);
close(fig);
end

function make_research_status(out_dir, theme)
fig = new_canvas();

draw_box([0.070, 0.455, 0.180, 0.125], {'近海基础设施', '无人机巡检'}, theme);

items = {
    [0.430, 0.705, 0.480, 0.105], '路径规划研究', 'A*、RRT、覆盖路径、螺旋绕飞等'
    [0.430, 0.535, 0.480, 0.105], '飞行控制研究', 'PID、LQR、MPC、鲁棒控制、扰动观测等'
    [0.430, 0.365, 0.480, 0.105], '视觉识别研究', 'CNN、目标检测、裂缝分类、语义分割等'
    [0.430, 0.195, 0.480, 0.105], '自主决策研究', 'Next-Best-View、重规划、风险评估等'
};

for i = 1:size(items, 1)
    draw_status_item(items{i, 1}, items{i, 2}, items{i, 3}, theme);
    draw_arrow([0.250, 0.518], [0.430, items{i, 1}(2) + 0.052], theme.navy, 1.8);
end

draw_label([0.475, 0.855, 0.380, 0.060], '已有研究通常聚焦单一模块优化', theme.orange, 18, true);

exportgraphics(fig, fullfile(out_dir, 'ppt_flow_research_status_clean.png'), 'Resolution', 240);
close(fig);
end

function make_shortcomings(out_dir, theme)
fig = new_canvas();

cards = {
    [0.055, 0.360, 0.205, 0.365], '不足一', {'巡检环境理想化', '较少考虑海风、阵风、', '近壁面扰动等影响'}, {'本项目：加入近结构', '扰动模型与补偿控制'}
    [0.290, 0.360, 0.205, 0.365], '不足二', {'无人机模型过简化', '质点模型难以反映', '姿态、推力和惯量约束'}, {'本项目：建立六自由度', '工业无人机参考模型'}
    [0.525, 0.360, 0.205, 0.365], '不足三', {'识别与飞行割裂', '缺陷识别结果没有反馈', '到后续航点选择'}, {'本项目：裂缝概率接入', '自主重巡检决策'}
    [0.760, 0.360, 0.185, 0.365], '不足四', {'缺少闭环验证', '多停留在检测准确率', '或单次巡检结果'}, {'本项目：评价补拍前后', '召回率和漏检数量'}
};

for i = 1:size(cards, 1)
    draw_shortcoming_card(cards{i, 1}, cards{i, 2}, cards{i, 3}, cards{i, 4}, theme);
end

draw_label([0.160, 0.165, 0.680, 0.080], ...
    '本项目切入点：近结构稳定控制 + 真实裂缝数据识别 + 自主补拍决策闭环', theme.orange, 20, true);

exportgraphics(fig, fullfile(out_dir, 'ppt_flow_shortcomings_clean.png'), 'Resolution', 240);
close(fig);
end

function make_reinspection_loop(out_dir, theme)
fig = new_canvas();

nodes = {
    [0.080, 0.575, 0.180, 0.130], {'图像采集', '相机视场/距离'}
    [0.365, 0.575, 0.180, 0.130], {'图像质量评估', 'Q_i'}
    [0.650, 0.575, 0.180, 0.130], {'裂缝分类模型', 'P_{crack,i}'}
    [0.650, 0.255, 0.180, 0.130], {'综合效用评分', 'U_i'}
    [0.365, 0.255, 0.180, 0.130], {'TopK补拍航点', '候选区域筛选'}
    [0.080, 0.255, 0.180, 0.130], {'表面地图更新', '召回率/漏检'}
};

for i = 1:size(nodes, 1)
    draw_box(nodes{i, 1}, nodes{i, 2}, theme);
end

draw_arrow([0.260, 0.640], [0.365, 0.640], theme.navy, 2.0);
draw_arrow([0.545, 0.640], [0.650, 0.640], theme.navy, 2.0);
draw_arrow([0.740, 0.575], [0.740, 0.385], theme.navy, 2.0);
draw_arrow([0.650, 0.320], [0.545, 0.320], theme.navy, 2.0);
draw_arrow([0.365, 0.320], [0.260, 0.320], theme.navy, 2.0);
draw_arrow([0.080, 0.320], [0.080, 0.575], theme.orange, 2.0);

draw_label([0.200, 0.820, 0.600, 0.065], ...
    '从“拍摄”到“识别”再到“补拍”，形成自主重巡检闭环', theme.orange, 19, true);

exportgraphics(fig, fullfile(out_dir, 'ppt_flow_reinspection_loop_clean.png'), 'Resolution', 240);
close(fig);
end

function fig = new_canvas()
fig = figure('Visible', 'off', 'Position', [100, 100, 1366, 768], 'Color', 'w');
axis off;
annotation('rectangle', [0.005, 0.005, 0.990, 0.990], ...
    'FaceColor', 'w', 'EdgeColor', [0.86, 0.86, 0.86], 'LineWidth', 0.7);
end

function draw_box(pos, lines, theme)
annotation('rectangle', pos, 'FaceColor', theme.lightBlue, 'EdgeColor', theme.lineBlue, 'LineWidth', 1.8);
annotation('textbox', [pos(1) + 0.010, pos(2) + 0.012, pos(3) - 0.020, pos(4) - 0.024], ...
    'String', lines, 'EdgeColor', 'none', 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'middle', 'FontSize', 15, 'FontWeight', 'bold', 'Color', theme.navy);
end

function draw_status_item(pos, title_text, detail_text, theme)
annotation('rectangle', pos, 'FaceColor', [1, 1, 1], 'EdgeColor', theme.lineBlue, 'LineWidth', 1.8);
annotation('textbox', [pos(1) + 0.025, pos(2) + 0.055, pos(3) - 0.050, 0.036], ...
    'String', title_text, 'EdgeColor', 'none', 'HorizontalAlignment', 'left', ...
    'FontSize', 15, 'FontWeight', 'bold', 'Color', theme.navy);
annotation('textbox', [pos(1) + 0.025, pos(2) + 0.018, pos(3) - 0.050, 0.034], ...
    'String', detail_text, 'EdgeColor', 'none', 'HorizontalAlignment', 'left', ...
    'FontSize', 14, 'Color', [0.10, 0.10, 0.10]);
end

function draw_shortcoming_card(pos, title_text, lack_lines, project_lines, theme)
annotation('rectangle', pos, 'FaceColor', [1, 1, 1], 'EdgeColor', [0.75, 0.75, 0.75], 'LineWidth', 1.2);
annotation('rectangle', [pos(1) + 0.022, pos(2) + pos(4) - 0.055, pos(3) - 0.044, 0.075], ...
    'FaceColor', theme.navy, 'EdgeColor', 'none');
annotation('textbox', [pos(1) + 0.022, pos(2) + pos(4) - 0.044, pos(3) - 0.044, 0.044], ...
    'String', title_text, 'EdgeColor', 'none', 'HorizontalAlignment', 'center', ...
    'FontSize', 16, 'FontWeight', 'bold', 'Color', 'w');
annotation('textbox', [pos(1) + 0.025, pos(2) + 0.160, pos(3) - 0.050, 0.120], ...
    'String', lack_lines, 'EdgeColor', 'none', 'HorizontalAlignment', 'left', ...
    'FontSize', 14, 'Color', [0, 0, 0]);
annotation('line', [pos(1) + 0.025, pos(1) + pos(3) - 0.025], [pos(2) + 0.135, pos(2) + 0.135], ...
    'Color', theme.lineBlue, 'LineWidth', 1.2);
annotation('textbox', [pos(1) + 0.025, pos(2) + 0.045, pos(3) - 0.050, 0.085], ...
    'String', project_lines, 'EdgeColor', 'none', 'HorizontalAlignment', 'left', ...
    'FontSize', 13.5, 'FontWeight', 'bold', 'Color', theme.orange);
end

function draw_formula(pos, str, theme)
annotation('rectangle', pos, 'FaceColor', theme.lightGray, 'EdgeColor', theme.lineBlue, 'LineWidth', 1.5);
annotation('textbox', [pos(1) + 0.010, pos(2) + 0.012, pos(3) - 0.020, pos(4) - 0.024], ...
    'String', str, 'Interpreter', 'tex', 'EdgeColor', 'none', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
    'FontSize', 17, 'FontWeight', 'bold', 'Color', theme.navy);
end

function draw_label(pos, str, color, font_size, bold)
weight = 'normal';
if bold
    weight = 'bold';
end
annotation('textbox', pos, 'String', str, 'EdgeColor', 'none', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
    'FontSize', font_size, 'FontWeight', weight, 'Color', color);
end

function draw_arrow(p1, p2, color, width)
annotation('arrow', [p1(1), p2(1)], [p1(2), p2(2)], 'Color', color, 'LineWidth', width);
end
