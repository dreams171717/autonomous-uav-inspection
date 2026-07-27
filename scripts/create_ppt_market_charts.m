function create_ppt_market_charts()
%CREATE_PPT_MARKET_CHARTS Generate PPT-ready market/background charts.

out_dir = fullfile(pwd, 'results');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

set(groot, 'defaultAxesFontName', 'Microsoft YaHei');
set(groot, 'defaultTextFontName', 'Microsoft YaHei');
set(groot, 'defaultFigureColor', 'w');

blue = [66, 113, 198] / 255;
orange = [242, 126, 37] / 255;
dark_blue = [32, 52, 137] / 255;
gray = [0.35, 0.35, 0.35];

make_uav_market(out_dir, blue, orange, dark_blue);
make_low_altitude(out_dir, blue, orange, dark_blue);
make_offshore_wind(out_dir, blue, orange, dark_blue);
make_bridge_stock(out_dir, blue, orange, dark_blue);
make_project_mapping(out_dir, blue, orange, dark_blue, gray);

fprintf('PPT market charts generated in: %s\n', out_dir);
end

function make_uav_market(out_dir, blue, orange, dark_blue)
years = 2017:2023;
market = [50, 80, 120, 160, 180, 220, 280];       % USD billion
growth = [NaN, 20, 25, 45, 35, 30, 25];           % %

fig = new_fig();
yyaxis left;
b = bar(years, market, 0.55, 'FaceColor', blue, 'EdgeColor', 'none');
ylabel('市场规模（亿美元）');
ylim([0, 320]);
grid on;
for i = 1:numel(years)
    text(years(i), market(i) + 8, sprintf('%g', market(i)), ...
        'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'Color', dark_blue);
end

yyaxis right;
plot(years, growth, '-o', 'Color', orange, 'LineWidth', 2.4, ...
    'MarkerSize', 7, 'MarkerFaceColor', orange);
ylabel('增速（%）');
ylim([0, 55]);
for i = 2:numel(years)
    text(years(i), growth(i) + 2, sprintf('%g%%', growth(i)), ...
        'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'Color', orange);
end

title('2017-2023 年全球民用无人机市场规模及增速', 'FontSize', 20, 'FontWeight', 'bold');
xlabel('年份');
set(gca, 'XTick', years, 'XTickLabel', compose('%d年', years), 'FontSize', 12);
legend({'市场规模', '增速'}, 'Location', 'northwest');
annotation_text('说明：民用无人机市场持续扩大，为桥梁、海上风电、港口设施等工业巡检应用提供硬件与产业基础。');
source_text('资料来源：公开行业研究报告汇编；PPT展示用，单位已统一。');
exportgraphics(fig, fullfile(out_dir, 'ppt_market_uav_global.png'), 'Resolution', 220);
close(fig);
end

function make_low_altitude(out_dir, blue, orange, dark_blue)
years = [2023, 2025, 2035];
scale = [0.506, 1.50, 3.50];       % RMB trillion

fig = new_fig();
bar(years, scale, 0.42, 'FaceColor', blue, 'EdgeColor', 'none');
hold on;
plot(years, scale, '-o', 'Color', orange, 'LineWidth', 2.4, ...
    'MarkerSize', 8, 'MarkerFaceColor', orange);
grid on;
ylim([0, 4.0]);
ylabel('产业规模（万亿元）');
xlabel('年份');
title('中国低空经济规模与政策预期', 'FontSize', 20, 'FontWeight', 'bold');
set(gca, 'XTick', years, 'XTickLabel', {'2023年', '2025年预测', '2035年展望'}, 'FontSize', 12);
for i = 1:numel(years)
    text(years(i), scale(i) + 0.12, sprintf('%.2f', scale(i)), ...
        'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'Color', dark_blue);
end
text(2024, 3.65, '2024 年政府工作报告首次将“低空经济”列为新增长引擎', ...
    'HorizontalAlignment', 'center', 'FontSize', 13, 'Color', orange, 'FontWeight', 'bold');
annotation_text('说明：低空经济政策推动无人机从航拍走向工业巡检、应急监管和基础设施运维，本项目属于低空经济中的“智能巡检”应用。');
source_text('资料来源：中国民航局/赛迪顾问等公开报道口径整理。');
exportgraphics(fig, fullfile(out_dir, 'ppt_market_low_altitude_economy.png'), 'Resolution', 220);
close(fig);
end

function make_offshore_wind(out_dir, blue, orange, dark_blue)
years = 2018:2025;
capacity = [4.59, 6.84, 10.00, 19.75, 26.56, 31.53, 38.28, 42.32]; % GW
growth = [NaN, diff(capacity) ./ capacity(1:end-1) * 100];

fig = new_fig();
yyaxis left;
bar(years, capacity, 0.56, 'FaceColor', blue, 'EdgeColor', 'none');
ylabel('中国海上风电累计装机（GW）');
ylim([0, 48]);
grid on;
for i = 1:numel(years)
    text(years(i), capacity(i) + 1.1, sprintf('%.1f', capacity(i)), ...
        'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'Color', dark_blue, 'FontSize', 10);
end

yyaxis right;
plot(years, growth, '-o', 'Color', orange, 'LineWidth', 2.4, ...
    'MarkerSize', 7, 'MarkerFaceColor', orange);
ylabel('同比增速（%）');
ylim([0, 110]);

title('中国海上风电装机增长带来长期巡检需求', 'FontSize', 20, 'FontWeight', 'bold');
xlabel('年份');
set(gca, 'XTick', years, 'XTickLabel', compose('%d年', years), 'FontSize', 12);
legend({'累计装机', '同比增速'}, 'Location', 'northwest');
annotation_text('说明：海上风机塔筒、基础桩和叶片长期处于高盐高湿环境，装机规模增长意味着无人机近距离视觉巡检需求持续扩大。');
source_text('资料来源：GWEC/公开海上风电装机统计整理。');
exportgraphics(fig, fullfile(out_dir, 'ppt_market_offshore_wind_inspection.png'), 'Resolution', 220);
close(fig);
end

function make_bridge_stock(out_dir, blue, orange, dark_blue)
years = 2019:2023;
bridges = [87.83, 91.28, 96.11, 103.32, 107.93]; % 10k bridges
growth = [NaN, diff(bridges) ./ bridges(1:end-1) * 100];

fig = new_fig();
yyaxis left;
bar(years, bridges, 0.55, 'FaceColor', blue, 'EdgeColor', 'none');
ylabel('全国公路桥梁数量（万座）');
ylim([75, 115]);
grid on;
for i = 1:numel(years)
    text(years(i), bridges(i) + 0.9, sprintf('%.2f', bridges(i)), ...
        'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'Color', dark_blue);
end

yyaxis right;
plot(years, growth, '-o', 'Color', orange, 'LineWidth', 2.4, ...
    'MarkerSize', 7, 'MarkerFaceColor', orange);
ylabel('同比增速（%）');
ylim([0, 9]);

title('中国桥梁存量规模与智能巡检需求', 'FontSize', 20, 'FontWeight', 'bold');
xlabel('年份');
set(gca, 'XTick', years, 'XTickLabel', compose('%d年', years), 'FontSize', 12);
legend({'桥梁数量', '同比增速'}, 'Location', 'northwest');
annotation_text('说明：桥梁数量长期增长，跨海大桥桥墩又面临盐雾、潮汐、人工巡检风险高等问题，适合作为本项目近结构巡检场景。');
source_text('资料来源：交通运输行业发展统计公报公开数据整理。');
exportgraphics(fig, fullfile(out_dir, 'ppt_market_bridge_inspection_need.png'), 'Resolution', 220);
close(fig);
end

function make_project_mapping(out_dir, blue, orange, dark_blue, gray)
labels = {'民用无人机市场', '低空经济政策', '海上风电装机', '桥梁存量规模'};
values = [1174.3, 15000, 42.3, 107.93];
units = {'亿元', '亿元(2025E)', 'GW', '万座'};

fig = new_fig();
barh(1:numel(values), values, 0.55, 'FaceColor', blue, 'EdgeColor', 'none');
set(gca, 'YTick', 1:numel(labels), 'YTickLabel', labels, 'FontSize', 13);
xlabel('指标数值（不同单位，见标注）');
title('本项目的现实应用基础：市场、政策与巡检对象同时增长', 'FontSize', 19, 'FontWeight', 'bold');
grid on;
xlim([0, 16500]);
for i = 1:numel(values)
    text(values(i) + 250, i, sprintf('%.1f %s', values(i), units{i}), ...
        'VerticalAlignment', 'middle', 'FontWeight', 'bold', 'Color', dark_blue);
end
text(6200, 4.45, '项目定位：现成工业无人机 + 近结构控制 + 视觉裂缝识别 + 自主补拍决策', ...
    'HorizontalAlignment', 'center', 'FontSize', 14, 'Color', orange, 'FontWeight', 'bold');
annotation_text('说明：市场和政策提供应用背景，桥梁/海上风电等设施提供具体巡检对象，本项目的算法创新落在“靠近、识别、决策”三个环节。');
source_text('资料来源：行业公开统计与项目仿真需求汇总；横轴单位不同，适合作为背景总览图。');
exportgraphics(fig, fullfile(out_dir, 'ppt_market_project_mapping.png'), 'Resolution', 220);
close(fig);
end

function fig = new_fig()
fig = figure('Visible', 'off', 'Position', [100, 100, 1366, 768]);
axes('Position', [0.105, 0.22, 0.80, 0.64]);
end

function annotation_text(txt)
annotation('textbox', [0.08, 0.075, 0.84, 0.065], 'String', txt, ...
    'EdgeColor', 'none', 'HorizontalAlignment', 'center', ...
    'FontSize', 15, 'FontWeight', 'bold', 'Color', [0.05, 0.05, 0.05]);
end

function source_text(txt)
annotation('textbox', [0.08, 0.025, 0.84, 0.04], 'String', txt, ...
    'EdgeColor', 'none', 'HorizontalAlignment', 'center', ...
    'FontSize', 10, 'Color', [0.35, 0.35, 0.35]);
end
