function create_ppt_algorithm_diagrams()
%CREATE_PPT_ALGORITHM_DIAGRAMS Generate PPT-ready algorithm flow diagrams.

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
theme.gray = [0.40, 0.40, 0.40];
theme.lightGray = [0.95, 0.95, 0.95];

make_algorithm_overview(out_dir, theme);
make_research_status(out_dir, theme);
make_shortcomings(out_dir, theme);
make_reinspection_loop(out_dir, theme);

fprintf('PPT algorithm diagrams generated in: %s\n', out_dir);
end

function make_algorithm_overview(out_dir, theme)
fig = new_slide('2.1 算法总体流程', '研究内容与方法', theme);

boxes = {
    [0.255, 0.68, 0.145, 0.105], {'巡检对象建模', '圆柱结构表面网格'}
    [0.445, 0.68, 0.145, 0.105], {'六自由度无人机', '质量/惯量/姿态限制'}
    [0.635, 0.68, 0.145, 0.105], {'近结构扰动', '海风/阵风/壁面效应'}
    [0.825, 0.68, 0.145, 0.105], {'扰动补偿控制', '稳定绕飞跟踪'}
    [0.825, 0.39, 0.145, 0.105], {'相机观测模型', '距离/视角/运动模糊'}
    [0.635, 0.39, 0.145, 0.105], {'SDNET2018模型', '裂缝概率输出'}
    [0.445, 0.39, 0.145, 0.105], {'自主重巡检', '效用函数/TopK航点'}
    [0.255, 0.39, 0.145, 0.105], {'指标评价', '误差/覆盖率/召回率'}
};

for i = 1:size(boxes, 1)
    draw_round_box(boxes{i, 1}, boxes{i, 2}, theme.lightBlue, theme.lineBlue, theme.navy, 13);
end

for x = [0.400, 0.590, 0.780]
    draw_arrow([x, 0.735], [x + 0.045, 0.735], theme.navy, 1.8);
end
draw_arrow([0.895, 0.68], [0.895, 0.495], theme.navy, 1.8);
for x = [0.825, 0.635, 0.445]
    draw_arrow([x, 0.445], [x - 0.045, 0.445], theme.navy, 1.8);
end

draw_label([0.420, 0.545, 0.430, 0.052], '补拍航点反馈到路径与控制模块，形成“控制-感知-决策”闭环', ...
    theme.orange, 14, true);

draw_note([0.245, 0.205, 0.730, 0.110], { ...
    '本项目流程：先建立近海圆柱类结构与六自由度无人机模型，再加入近结构扰动；', ...
    '通过扰动补偿控制保证稳定绕飞，通过视觉模型输出缺陷概率，最后由自主重巡检模块选择补拍区域。'}, theme);

exportgraphics(fig, fullfile(out_dir, 'ppt_diagram_algorithm_overview.png'), 'Resolution', 220);
close(fig);
end

function make_research_status(out_dir, theme)
fig = new_slide('1.2 相关研究现状', '研究背景与意义', theme);

root = [0.245, 0.520, 0.145, 0.080];
draw_round_box(root, {'近海基础设施', '无人机巡检'}, [1, 1, 1], theme.lineBlue, theme.navy, 13);

items = {
    [0.495, 0.690, 0.420, 0.080], '路径规划研究', 'A*、RRT、覆盖路径、螺旋绕飞等'
    [0.495, 0.560, 0.420, 0.080], '飞行控制研究', 'PID、LQR、MPC、鲁棒控制、扰动观测等'
    [0.495, 0.430, 0.420, 0.080], '视觉识别研究', 'CNN、目标检测、裂缝分类、语义分割等'
    [0.495, 0.300, 0.420, 0.080], '自主决策研究', 'Next-Best-View、重规划、风险评分等'
};

for i = 1:size(items, 1)
    draw_status_item(items{i, 1}, items{i, 2}, items{i, 3}, theme);
    draw_arrow([0.390, 0.560], [0.495, items{i, 1}(2) + 0.040], theme.navy, 1.5);
end

draw_label([0.272, 0.690, 0.080, 0.040], '研究对象', theme.navy, 12, true);
draw_label([0.630, 0.800, 0.150, 0.040], '已有研究通常聚焦单一模块优化', theme.orange, 14, true);

draw_note([0.260, 0.145, 0.690, 0.095], { ...
    '现有研究为本项目提供了路径规划、飞行控制、视觉识别和自主决策基础。', ...
    '但近海结构巡检场景中，还需要把近结构扰动、裂缝概率识别和补拍决策联合起来考虑。'}, theme);

exportgraphics(fig, fullfile(out_dir, 'ppt_diagram_research_status.png'), 'Resolution', 220);
close(fig);
end

function make_shortcomings(out_dir, theme)
fig = new_slide('1.3 现有不足与本项目切入点', '研究背景与意义', theme);

cards = {
    [0.235, 0.500, 0.170, 0.245], '不足一', {'巡检环境理想化', '较少考虑海风、阵风、', '近壁面扰动等影响'}, {'本项目：加入近结构', '扰动模型与补偿控制'}
    [0.440, 0.500, 0.170, 0.245], '不足二', {'无人机模型过简化', '仅用质点模型时难以反映', '姿态、推力和惯量约束'}, {'本项目：建立六自由度', '工业无人机参考模型'}
    [0.645, 0.500, 0.170, 0.245], '不足三', {'识别与飞行割裂', '缺陷识别结果往往没有', '反馈到后续航点选择'}, {'本项目：裂缝概率接入', '自主重巡检决策'}
    [0.850, 0.500, 0.130, 0.245], '不足四', {'缺少闭环验证', '多停留在检测准确率', '或单次巡检结果'}, {'本项目：评价补拍前后', '召回率和漏检数量'}
};

for i = 1:size(cards, 1)
    draw_shortcoming_card(cards{i, 1}, cards{i, 2}, cards{i, 3}, cards{i, 4}, theme);
end

draw_label([0.315, 0.335, 0.575, 0.055], '本项目切入点：近结构稳定控制 + 真实裂缝数据识别 + 自主补拍决策闭环', ...
    theme.orange, 16, true);

draw_note([0.245, 0.180, 0.720, 0.095], { ...
    '研究意义：面向桥墩、海上风电塔筒/基础桩、平台立柱等近海结构，', ...
    '提高无人机在复杂环境中的巡检稳定性、缺陷发现能力和任务自主性。'}, theme);

exportgraphics(fig, fullfile(out_dir, 'ppt_diagram_shortcomings.png'), 'Resolution', 220);
close(fig);
end

function make_reinspection_loop(out_dir, theme)
fig = new_slide('2.2 视觉识别与自主重巡检闭环', '研究内容与方法', theme);

nodes = {
    [0.270, 0.630, 0.145, 0.085], {'图像采集', '相机视场/距离'}
    [0.485, 0.630, 0.145, 0.085], {'图像质量评估', 'Q_i'}
    [0.700, 0.630, 0.145, 0.085], {'裂缝分类模型', 'P_{crack,i}'}
    [0.700, 0.385, 0.145, 0.085], {'综合效用评分', 'U_i'}
    [0.485, 0.385, 0.145, 0.085], {'TopK补拍航点', '候选区域筛选'}
    [0.270, 0.385, 0.145, 0.085], {'表面地图更新', '召回率/漏检'}
};

for i = 1:size(nodes, 1)
    draw_round_box(nodes{i, 1}, nodes{i, 2}, theme.lightBlue, theme.lineBlue, theme.navy, 13);
end

draw_arrow([0.415, 0.672], [0.485, 0.672], theme.navy, 1.8);
draw_arrow([0.630, 0.672], [0.700, 0.672], theme.navy, 1.8);
draw_arrow([0.772, 0.630], [0.772, 0.470], theme.navy, 1.8);
draw_arrow([0.700, 0.427], [0.630, 0.427], theme.navy, 1.8);
draw_arrow([0.485, 0.427], [0.415, 0.427], theme.navy, 1.8);
draw_arrow([0.270, 0.427], [0.270, 0.630], theme.orange, 1.8);

draw_label([0.325, 0.765, 0.480, 0.045], '从“拍摄”到“识别”再到“补拍”，形成自主重巡检闭环', ...
    theme.orange, 15, true);

draw_formula([0.300, 0.225, 0.510, 0.075], ...
    'U_i = w_1P_{crack,i}+w_2\sigma_i+w_3(1-Q_i)-w_4D_i-w_5R_i', theme);
draw_label([0.825, 0.225, 0.125, 0.075], {'仿真结果', '召回率 63.2%→67.5%', '漏检 42→37'}, ...
    theme.navy, 12, true);

draw_note([0.250, 0.115, 0.720, 0.075], { ...
    '决策依据不是直接读取真实缺陷标签，而是综合裂缝概率、图像质量、不确定性、路径代价和飞行风险。'}, theme);

exportgraphics(fig, fullfile(out_dir, 'ppt_diagram_reinspection_loop.png'), 'Resolution', 220);
close(fig);
end

function fig = new_slide(title_text, active, theme)
fig = figure('Visible', 'off', 'Position', [100, 100, 1366, 768], 'Color', 'w');
axis off;
annotation('rectangle', [0.000, 0.000, 0.175, 1.000], 'FaceColor', theme.navy, 'EdgeColor', 'none');
annotation('rectangle', [0.175, 0.000, 0.825, 1.000], 'FaceColor', [1, 1, 1], 'EdgeColor', [0.78, 0.78, 0.78]);
annotation('line', [0.205, 0.970], [0.915, 0.915], 'Color', theme.navy, 'LineWidth', 1.1);
annotation('textbox', [0.200, 0.915, 0.600, 0.060], 'String', title_text, ...
    'EdgeColor', 'none', 'FontSize', 21, 'FontWeight', 'bold', 'Color', [0, 0, 0]);
annotation('ellipse', [0.050, 0.735, 0.085, 0.150], 'FaceColor', 'w', 'EdgeColor', [0.80, 0.12, 0.10], 'LineWidth', 2);
annotation('textbox', [0.050, 0.775, 0.085, 0.060], 'String', {'SCU', 'UAV'}, ...
    'EdgeColor', 'none', 'HorizontalAlignment', 'center', 'FontSize', 17, 'FontWeight', 'bold', 'Color', [0.80, 0.12, 0.10]);
draw_nav(active, theme);
annotation('ellipse', [0.965, 0.902, 0.020, 0.036], 'FaceColor', 'none', 'EdgeColor', theme.navy, 'LineWidth', 1.2);
annotation('rectangle', [0.970, 0.000, 0.025, 0.055], 'FaceColor', theme.navy, 'EdgeColor', 'none');
end

function draw_nav(active, theme)
items = {'研究背景与意义', '研究内容与方法', '研究实验与结果', '结论与展望'};
ys = [0.515, 0.415, 0.315, 0.215];
for i = 1:numel(items)
    is_active = strcmp(items{i}, active);
    face = [1, 1, 1] * is_active + theme.navy * (~is_active);
    edge = [1, 1, 1];
    col = theme.navy * is_active + [0.72, 0.78, 0.92] * (~is_active);
    annotation('rectangle', [0.025, ys(i), 0.130, 0.048], 'FaceColor', face, 'EdgeColor', edge, 'LineWidth', 0.8);
    annotation('textbox', [0.025, ys(i) + 0.006, 0.130, 0.035], 'String', items{i}, ...
        'EdgeColor', 'none', 'HorizontalAlignment', 'center', ...
        'FontSize', 13, 'FontWeight', 'bold', 'Color', col);
end
annotation('ellipse', [0.010, ys(strcmp(items, active)) + 0.012, 0.016, 0.026], ...
    'FaceColor', 'w', 'EdgeColor', theme.navy, 'LineWidth', 2);
end

function draw_round_box(pos, lines, face, edge, color, font_size)
annotation('rectangle', pos, 'FaceColor', face, 'EdgeColor', edge, 'LineWidth', 1.4);
annotation('textbox', [pos(1) + 0.006, pos(2) + 0.010, pos(3) - 0.012, pos(4) - 0.020], ...
    'String', lines, 'EdgeColor', 'none', 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'middle', 'FontSize', font_size, 'FontWeight', 'bold', 'Color', color);
end

function draw_status_item(pos, title_text, detail_text, theme)
annotation('rectangle', pos, 'FaceColor', [1, 1, 1], 'EdgeColor', theme.lineBlue, 'LineWidth', 1.4);
annotation('textbox', [pos(1) + 0.015, pos(2) + 0.042, pos(3) - 0.030, 0.030], ...
    'String', title_text, 'EdgeColor', 'none', 'HorizontalAlignment', 'left', ...
    'FontSize', 13, 'FontWeight', 'bold', 'Color', theme.navy);
annotation('textbox', [pos(1) + 0.015, pos(2) + 0.010, pos(3) - 0.030, 0.032], ...
    'String', detail_text, 'EdgeColor', 'none', 'HorizontalAlignment', 'left', ...
    'FontSize', 12, 'Color', [0.10, 0.10, 0.10]);
end

function draw_shortcoming_card(pos, title_text, lack_lines, project_lines, theme)
annotation('rectangle', pos, 'FaceColor', [1, 1, 1], 'EdgeColor', [0.75, 0.75, 0.75], 'LineWidth', 1.0);
annotation('rectangle', [pos(1) + 0.018, pos(2) + pos(4) - 0.040, pos(3) - 0.036, 0.060], ...
    'FaceColor', theme.navy, 'EdgeColor', 'none');
annotation('textbox', [pos(1) + 0.018, pos(2) + pos(4) - 0.030, pos(3) - 0.036, 0.035], ...
    'String', title_text, 'EdgeColor', 'none', 'HorizontalAlignment', 'center', ...
    'FontSize', 14, 'FontWeight', 'bold', 'Color', 'w');
annotation('textbox', [pos(1) + 0.015, pos(2) + 0.105, pos(3) - 0.030, 0.095], ...
    'String', lack_lines, 'EdgeColor', 'none', 'HorizontalAlignment', 'left', ...
    'FontSize', 12.5, 'Color', [0, 0, 0], 'LineStyle', 'none');
annotation('line', [pos(1) + 0.018, pos(1) + pos(3) - 0.018], [pos(2) + 0.095, pos(2) + 0.095], ...
    'Color', theme.lineBlue, 'LineWidth', 1);
annotation('textbox', [pos(1) + 0.015, pos(2) + 0.025, pos(3) - 0.030, 0.065], ...
    'String', project_lines, 'EdgeColor', 'none', 'HorizontalAlignment', 'left', ...
    'FontSize', 11.5, 'FontWeight', 'bold', 'Color', theme.orange);
end

function draw_note(pos, lines, theme)
annotation('rectangle', pos, 'FaceColor', [1, 1, 1], 'EdgeColor', 'none');
annotation('line', [pos(1), pos(1)], [pos(2), pos(2) + pos(4)], 'Color', theme.lineBlue, 'LineWidth', 2);
annotation('textbox', [pos(1) + 0.012, pos(2), pos(3) - 0.012, pos(4)], ...
    'String', lines, 'EdgeColor', 'none', 'HorizontalAlignment', 'left', ...
    'VerticalAlignment', 'middle', 'FontSize', 13.5, 'Color', [0, 0, 0]);
end

function draw_formula(pos, str, theme)
annotation('rectangle', pos, 'FaceColor', theme.lightGray, 'EdgeColor', theme.lineBlue, 'LineWidth', 1.3);
annotation('textbox', [pos(1) + 0.010, pos(2) + 0.010, pos(3) - 0.020, pos(4) - 0.020], ...
    'String', str, 'Interpreter', 'tex', 'EdgeColor', 'none', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
    'FontSize', 14, 'FontWeight', 'bold', 'Color', theme.navy);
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
