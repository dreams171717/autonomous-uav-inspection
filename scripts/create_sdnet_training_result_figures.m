% Create PPT-ready figures for SDNET2018 crack classifier results.
% Inputs:
%   results/sdnet_internal_split_manifest.csv
%   results/sdnet_external_test_metrics.csv
%   results/sdnet_external_test_predictions.csv
%   models/sdnet_lightweight_cnn.mat
% Outputs:
%   results/ppt_training_figures/*.png

clear; clc; close all;
set(0, 'DefaultFigureVisible', 'off');

repo_root = fileparts(fileparts(mfilename('fullpath')));
cd(repo_root);

out_dir = fullfile(repo_root, 'results', 'ppt_training_figures');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

internal_manifest_file = fullfile(repo_root, 'results', 'sdnet_internal_split_manifest.csv');
external_metrics_file = fullfile(repo_root, 'results', 'sdnet_external_test_metrics.csv');
external_predictions_file = fullfile(repo_root, 'results', 'sdnet_external_test_predictions.csv');
model_file = fullfile(repo_root, 'models', 'sdnet_lightweight_cnn.mat');

assert(exist(internal_manifest_file, 'file') == 2, 'Missing file: %s', internal_manifest_file);
assert(exist(external_metrics_file, 'file') == 2, 'Missing file: %s', external_metrics_file);
assert(exist(external_predictions_file, 'file') == 2, 'Missing file: %s', external_predictions_file);
assert(exist(model_file, 'file') == 2, 'Missing file: %s', model_file);

font_name = 'Microsoft YaHei';
blue = [38 88 168] / 255;
orange = [232 126 40] / 255;
green = [55 150 96] / 255;
red = [205 75 75] / 255;
gray = [105 112 122] / 255;

internal_tbl = readtable(internal_manifest_file, 'TextType', 'string', ...
    'Delimiter', ',', 'VariableNamingRule', 'preserve');
external_metrics = readtable(external_metrics_file, ...
    'Delimiter', ',', 'VariableNamingRule', 'preserve');
pred_tbl = readtable(external_predictions_file, 'TextType', 'string', ...
    'Delimiter', ',', 'VariableNamingRule', 'preserve');
model_data = load(model_file, 'metrics');
internal_metrics = model_data.metrics;

%% 1. Dataset split counts
split_names = ["train", "validation", "internal_test", "external_test"];
split_labels_cn = ["训练集", "验证集", "内部测试集", "外部测试集"];
crack_counts = zeros(size(split_names));
noncrack_counts = zeros(size(split_names));

for i = 1:3
    split_mask = internal_tbl.split == split_names(i);
    crack_counts(i) = sum(split_mask & internal_tbl.label == "crack");
    noncrack_counts(i) = sum(split_mask & internal_tbl.label == "noncrack");
end
crack_counts(4) = external_metrics.num_crack(1);
noncrack_counts(4) = external_metrics.num_noncrack(1);

fig = new_wide_figure();
b = bar(1:numel(split_labels_cn), [crack_counts(:), noncrack_counts(:)], 'grouped');
set(gca, 'XTick', 1:numel(split_labels_cn), 'XTickLabel', cellstr(split_labels_cn));
b(1).FaceColor = red;
b(2).FaceColor = blue;
ylabel('图像数量 / 张');
title('SDNET2018 数据划分：训练样本与独立外部测试样本');
lgd = legend({'裂缝图像', '非裂缝图像'}, 'Location', 'southoutside', 'Orientation', 'horizontal');
style_legend(lgd, font_name);
style_axes(font_name);
add_bar_labels(b);
save_png(fig, fullfile(out_dir, 'fig_sdnet_dataset_split_counts.png'));

%% 2. Internal vs external metric comparison
metric_names = ["准确率", "精确率", "召回率", "F1 值"];
internal_values = [ ...
    internal_metrics.test_accuracy, ...
    internal_metrics.precision, ...
    internal_metrics.recall, ...
    internal_metrics.f1] * 100;
external_values = [ ...
    external_metrics.accuracy(1), ...
    external_metrics.precision_crack(1), ...
    external_metrics.recall_crack(1), ...
    external_metrics.f1_crack(1)] * 100;

fig = new_wide_figure();
b = bar(1:numel(metric_names), [internal_values(:), external_values(:)], 'grouped');
set(gca, 'XTick', 1:numel(metric_names), 'XTickLabel', cellstr(metric_names));
b(1).FaceColor = blue;
b(2).FaceColor = orange;
ylim([0 100]);
ylabel('指标数值 / %');
title('裂缝分类模型：内部测试集与外部测试集指标对比');
lgd = legend({'内部测试集', '外部测试集'}, 'Location', 'southoutside', 'Orientation', 'horizontal');
style_legend(lgd, font_name);
style_axes(font_name);
add_bar_labels(b, '%.1f');
save_png(fig, fullfile(out_dir, 'fig_sdnet_metric_comparison.png'));

%% 3. External confusion count bars
confusion_counts = [ ...
    external_metrics.true_crack_pred_crack(1), external_metrics.true_crack_pred_noncrack(1); ...
    external_metrics.true_noncrack_pred_noncrack(1), external_metrics.true_noncrack_pred_crack(1)];

fig = new_wide_figure();
confusion_xlabels = ["真实裂缝", "真实非裂缝"];
b = bar(1:numel(confusion_xlabels), confusion_counts, 'stacked');
set(gca, 'XTick', 1:numel(confusion_xlabels), 'XTickLabel', cellstr(confusion_xlabels));
b(1).FaceColor = green;
b(2).FaceColor = red;
ylabel('图像数量 / 张');
title('外部测试集识别结果：正确识别与错误样本分布');
ylim([0 600]);
lgd = legend({'正确识别', '错误识别'}, 'Location', 'southoutside', 'Orientation', 'horizontal');
style_legend(lgd, font_name);
style_axes(font_name);
text(1, 545, sprintf('裂缝召回率 %.1f%%', external_metrics.recall_crack(1) * 100), ...
    'HorizontalAlignment', 'center', 'FontName', font_name, 'FontSize', 24, 'FontWeight', 'bold', 'Color', gray);
text(2, 545, sprintf('误报 %d 张', external_metrics.true_noncrack_pred_crack(1)), ...
    'HorizontalAlignment', 'center', 'FontName', font_name, 'FontSize', 24, 'FontWeight', 'bold', 'Color', gray);
text(1, 220, sprintf('正确 %d', external_metrics.true_crack_pred_crack(1)), ...
    'HorizontalAlignment', 'center', 'FontName', font_name, 'FontSize', 24, 'FontWeight', 'bold', 'Color', 'w');
text(1, 468, sprintf('漏检 %d', external_metrics.true_crack_pred_noncrack(1)), ...
    'HorizontalAlignment', 'center', 'FontName', font_name, 'FontSize', 24, 'FontWeight', 'bold', 'Color', 'w');
text(2, 200, sprintf('正确 %d', external_metrics.true_noncrack_pred_noncrack(1)), ...
    'HorizontalAlignment', 'center', 'FontName', font_name, 'FontSize', 24, 'FontWeight', 'bold', 'Color', 'w');
text(2, 442, sprintf('误报 %d', external_metrics.true_noncrack_pred_crack(1)), ...
    'HorizontalAlignment', 'center', 'FontName', font_name, 'FontSize', 24, 'FontWeight', 'bold', 'Color', 'w');
save_png(fig, fullfile(out_dir, 'fig_sdnet_external_confusion_bar.png'));

%% 4. Crack probability distribution
crack_probs = pred_tbl.prob_crack(pred_tbl.true_label == "crack");
noncrack_probs = pred_tbl.prob_crack(pred_tbl.true_label == "noncrack");

fig = new_wide_figure();
hold on;
histogram(noncrack_probs, 0:0.05:1, 'Normalization', 'probability', ...
    'FaceColor', blue, 'FaceAlpha', 0.62, 'EdgeColor', 'none');
histogram(crack_probs, 0:0.05:1, 'Normalization', 'probability', ...
    'FaceColor', red, 'FaceAlpha', 0.62, 'EdgeColor', 'none');
xline(0.5, '--', '判定阈值 0.5', 'LineWidth', 2.4, 'Color', gray, ...
    'FontName', font_name, 'FontSize', 22, 'LabelOrientation', 'horizontal');
xlabel('模型输出的裂缝概率');
ylabel('样本占比');
title('外部测试集裂缝概率分布：模型是否能区分裂缝与非裂缝');
lgd = legend({'真实非裂缝', '真实裂缝'}, 'Location', 'southoutside', 'Orientation', 'horizontal');
style_legend(lgd, font_name);
style_axes(font_name);
save_png(fig, fullfile(out_dir, 'fig_sdnet_probability_distribution.png'));

%% 5. Threshold-performance curve
thresholds = 0:0.02:1;
acc_curve = zeros(size(thresholds));
precision_curve = zeros(size(thresholds));
recall_curve = zeros(size(thresholds));
f1_curve = zeros(size(thresholds));
truth = pred_tbl.true_label == "crack";
prob = pred_tbl.prob_crack;

for i = 1:numel(thresholds)
    pred = prob >= thresholds(i);
    tp = sum(pred & truth);
    tn = sum(~pred & ~truth);
    fp = sum(pred & ~truth);
    fn = sum(~pred & truth);
    acc_curve(i) = (tp + tn) / numel(truth);
    precision_curve(i) = tp / max(tp + fp, 1);
    recall_curve(i) = tp / max(tp + fn, 1);
    f1_curve(i) = 2 * precision_curve(i) * recall_curve(i) / max(precision_curve(i) + recall_curve(i), eps);
end

[best_f1, best_idx] = max(f1_curve);
best_threshold = thresholds(best_idx);

fig = new_wide_figure();
hold on;
plot(thresholds, acc_curve * 100, '-', 'Color', blue, 'LineWidth', 3.0);
plot(thresholds, precision_curve * 100, '-', 'Color', orange, 'LineWidth', 3.0);
plot(thresholds, recall_curve * 100, '-', 'Color', red, 'LineWidth', 3.0);
plot(thresholds, f1_curve * 100, '-', 'Color', green, 'LineWidth', 3.0);
xline(0.5, '--', '当前阈值', 'LineWidth', 2.2, 'Color', gray, ...
    'FontName', font_name, 'FontSize', 22, 'LabelOrientation', 'horizontal');
xline(best_threshold, ':', sprintf('最佳 F1 阈值 %.2f', best_threshold), ...
    'LineWidth', 2.2, 'Color', [0.25 0.25 0.25], ...
    'FontName', font_name, 'FontSize', 22, 'LabelOrientation', 'horizontal');
xlabel('裂缝判定阈值');
ylabel('性能指标 / %');
title(sprintf('阈值变化对模型性能的影响：最高 F1 = %.1f%%', best_f1 * 100));
lgd = legend({'准确率', '精确率', '召回率', 'F1 值'}, 'Location', 'southoutside', 'Orientation', 'horizontal');
style_legend(lgd, font_name);
xlim([0 1]);
ylim([0 100]);
style_axes(font_name);
save_png(fig, fullfile(out_dir, 'fig_sdnet_threshold_performance_curve.png'));

fprintf('PPT-ready training result figures saved to:\n%s\n', out_dir);

function fig = new_wide_figure()
fig = figure('Color', 'w', 'Position', [80 80 1750 980], 'Visible', 'off');
end

function save_png(fig, file_path)
set(fig, 'PaperPositionMode', 'auto');
print(fig, file_path, '-dpng', '-r220');
close(fig);
fprintf('Saved %s\n', file_path);
end

function style_axes(font_name)
ax = gca;
ax.FontName = font_name;
ax.FontSize = 25;
ax.LineWidth = 1.5;
ax.Box = 'off';
grid on;
ax.GridAlpha = 0.25;
ax.Title.FontName = font_name;
ax.Title.FontSize = 34;
ax.Title.FontWeight = 'bold';
ax.XLabel.FontName = font_name;
ax.XLabel.FontSize = 28;
ax.YLabel.FontName = font_name;
ax.YLabel.FontSize = 28;
end

function style_legend(lgd, font_name)
lgd.FontName = font_name;
lgd.FontSize = 24;
lgd.Box = 'on';
end

function add_bar_labels(bars, fmt)
if nargin < 2
    fmt = '%.0f';
end
for i = 1:numel(bars)
    x = bars(i).XEndPoints;
    y = bars(i).YEndPoints;
    labels = compose(fmt, bars(i).YData);
    text(x, y, labels, 'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'bottom', 'FontSize', 23, ...
        'FontWeight', 'bold', 'FontName', 'Microsoft YaHei');
end
end
