% Reconstruct SDNET2018 training split and evaluate on never-selected images.
% This script does not retrain the model. It exports the original split lists,
% samples an external balanced test set from images that were not used in the
% original 3000+3000 balanced subset, and evaluates the saved classifier.

clear; clc; close all;

repo_root = fileparts(fileparts(mfilename('fullpath')));
cd(repo_root);
addpath(fullfile(repo_root, 'config'));
addpath(fullfile(repo_root, 'src'));

out_dir = fullfile(repo_root, 'results');
model_file = fullfile(repo_root, 'models', 'sdnet_lightweight_cnn.mat');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

cfg = ml_classifier_params();
n_external_per_class = 500;
external_seed = 19;

fprintf('Reconstructing original SDNET2018 split...\n');
rng(cfg.random_seed);
used_imds = prepare_sdnet_datastore(cfg.dataset_root, cfg.max_images_per_class);
[imds_train, imds_rest] = splitEachLabel(used_imds, cfg.train_ratio, 'randomized');
val_fraction = cfg.val_ratio / (cfg.val_ratio + cfg.test_ratio);
[imds_val, imds_test] = splitEachLabel(imds_rest, val_fraction, 'randomized');

internal_tbl = [
    make_split_table(imds_train, "train");
    make_split_table(imds_val, "validation");
    make_split_table(imds_test, "internal_test")
];
internal_manifest = fullfile(out_dir, 'sdnet_internal_split_manifest.csv');
writetable(internal_tbl, internal_manifest);

fprintf('Collecting all labelled SDNET2018 images...\n');
full_tbl = collect_all_sdnet_images(cfg.dataset_root);
full_files = string(full_tbl.file);
used_files = string(used_imds.Files);

external_mask = ~ismember(full_files, used_files);
external_candidates = table( ...
    full_files(external_mask), ...
    string(full_tbl.label(external_mask)), ...
    'VariableNames', {'file', 'label'});

candidate_manifest = fullfile(out_dir, 'sdnet_external_candidate_files.csv');
writetable(external_candidates, candidate_manifest);

labels = categories(categorical(external_candidates.label));
selected_files = strings(0, 1);
selected_labels = strings(0, 1);
rng(external_seed);
for i = 1:numel(labels)
    label = string(labels{i});
    idx = find(external_candidates.label == label);
    n_take = min(n_external_per_class, numel(idx));
    idx = idx(randperm(numel(idx), n_take));
    selected_files = [selected_files; external_candidates.file(idx)]; %#ok<AGROW>
    selected_labels = [selected_labels; external_candidates.label(idx)]; %#ok<AGROW>
end

selected_tbl = table( ...
    selected_files, selected_labels, repmat("external_test", numel(selected_files), 1), ...
    'VariableNames', {'file', 'label', 'split'});
selected_manifest = fullfile(out_dir, 'sdnet_external_test_selected_files.csv');
writetable(selected_tbl, selected_manifest);

fprintf('Internal split saved: %s\n', internal_manifest);
fprintf('External candidates saved: %s\n', candidate_manifest);
fprintf('External selected test set saved: %s\n', selected_manifest);

if ~exist(model_file, 'file')
    warning('Model not found: %s. Split manifests were exported, but evaluation was skipped.', model_file);
    return;
end

fprintf('Loading classifier and evaluating external test set...\n');
model_data = load(model_file, 'net', 'metrics', 'p');
net = model_data.net;
input_size = cfg.input_size;
if isfield(model_data, 'p') && isfield(model_data.p, 'input_size')
    input_size = model_data.p.input_size;
elseif isfield(model_data, 'metrics') && isfield(model_data.metrics, 'input_size')
    input_size = model_data.metrics.input_size;
end

external_imds = imageDatastore(cellstr(selected_files), ...
    'Labels', categorical(cellstr(selected_labels)));
aug_external = augmentedImageDatastore(input_size(1:2), external_imds, ...
    'ColorPreprocessing', 'gray2rgb');

[pred_labels, scores] = classify(net, aug_external);
true_labels = external_imds.Labels;

[accuracy, precision, recall, f1, confusion_mat] = compute_metrics(true_labels, pred_labels);
class_names = categories(true_labels);

metrics_tbl = table( ...
    height(selected_tbl), ...
    sum(true_labels == 'crack'), ...
    sum(true_labels == 'noncrack'), ...
    accuracy, precision, recall, f1, ...
    confusion_mat(1, 1), confusion_mat(1, 2), confusion_mat(2, 1), confusion_mat(2, 2), ...
    'VariableNames', { ...
        'num_images', 'num_crack', 'num_noncrack', ...
        'accuracy', 'precision_crack', 'recall_crack', 'f1_crack', ...
        'true_crack_pred_crack', 'true_crack_pred_noncrack', ...
        'true_noncrack_pred_crack', 'true_noncrack_pred_noncrack'});

metrics_file = fullfile(out_dir, 'sdnet_external_test_metrics.csv');
writetable(metrics_tbl, metrics_file);

score_tbl = table( ...
    selected_files, string(true_labels), string(pred_labels), ...
    scores(:, strcmp(class_names, 'crack')), ...
    'VariableNames', {'file', 'true_label', 'pred_label', 'prob_crack'});
score_file = fullfile(out_dir, 'sdnet_external_test_predictions.csv');
writetable(score_tbl, score_file);

fig = figure('Color', 'w', 'Position', [100 100 820 650]);
cm = confusionchart(true_labels, pred_labels);
cm.Title = sprintf('SDNET2018 外部测试集混淆矩阵  准确率 %.1f%%  F1 %.1f%%', accuracy * 100, f1 * 100);
cm.RowSummary = 'row-normalized';
cm.ColumnSummary = 'column-normalized';
cm.FontName = 'Microsoft YaHei';
cm.FontSize = 14;
exportgraphics(fig, fullfile(out_dir, 'fig_sdnet_external_test_confusion.png'), 'Resolution', 200);

fprintf('\nExternal test metrics:\n');
fprintf('Images: %d, crack: %d, noncrack: %d\n', height(selected_tbl), ...
    sum(true_labels == 'crack'), sum(true_labels == 'noncrack'));
fprintf('Accuracy: %.2f%%\n', accuracy * 100);
fprintf('Precision(crack): %.2f%%\n', precision * 100);
fprintf('Recall(crack): %.2f%%\n', recall * 100);
fprintf('F1(crack): %.2f%%\n', f1 * 100);
fprintf('Metrics saved: %s\n', metrics_file);

function tbl = make_split_table(imds, split_name)
tbl = table( ...
    string(imds.Files), ...
    string(imds.Labels), ...
    repmat(string(split_name), numel(imds.Files), 1), ...
    'VariableNames', {'file', 'label', 'split'});
end

function tbl = collect_all_sdnet_images(dataset_root)
if ~exist(dataset_root, 'dir')
    error('Dataset root not found: %s', dataset_root);
end

exts = {'.jpg', '.jpeg', '.png', '.bmp', '.tif', '.tiff'};
files = strings(0, 1);
for i = 1:numel(exts)
    listing = dir(fullfile(dataset_root, '**', ['*' exts{i}]));
    files = [files; string(fullfile({listing.folder}', {listing.name}'))]; %#ok<AGROW>
end

labels = strings(numel(files), 1);
keep = false(numel(files), 1);
for i = 1:numel(files)
    label = infer_sdnet_label_local(files(i));
    if label ~= ""
        labels(i) = label;
        keep(i) = true;
    end
end

tbl = table(files(keep), labels(keep), 'VariableNames', {'file', 'label'});
fprintf('[Dataset] Enumerated %d crack and %d non-crack images from %s\n', ...
    sum(tbl.label == "crack"), sum(tbl.label == "noncrack"), dataset_root);
end

function label = infer_sdnet_label_local(file_path)
parts = strsplit(char(file_path), filesep);
folder_names = lower(string(parts(1:end-1)));
leaf = folder_names(end);

crack_names = ["crack", "cracked", "positive", "c", "cd", "cw", "cp"];
clean_names = ["noncrack", "non-crack", "uncracked", "negative", ...
               "u", "ud", "uw", "up", "no_crack", "nocrack"];

if any(leaf == crack_names) || contains(leaf, "crack") && ~contains(leaf, "non")
    label = "crack";
    return;
end
if any(leaf == clean_names) || contains(leaf, "noncrack") || contains(leaf, "uncrack")
    label = "noncrack";
    return;
end

for k = numel(folder_names):-1:1
    name = folder_names(k);
    if any(name == crack_names)
        label = "crack";
        return;
    end
    if any(name == clean_names)
        label = "noncrack";
        return;
    end
end

label = "";
end

function [accuracy, precision, recall, f1, cm] = compute_metrics(y_true, y_pred)
classes = categories(y_true);
cm = confusionmat(y_true, y_pred, 'Order', categorical(classes));
accuracy = sum(diag(cm)) / sum(cm(:));
crack_idx = find(strcmp(classes, 'crack'), 1);
if isempty(crack_idx)
    precision = NaN;
    recall = NaN;
    f1 = NaN;
    return;
end
tp = cm(crack_idx, crack_idx);
fp = sum(cm(:, crack_idx)) - tp;
fn = sum(cm(crack_idx, :)) - tp;
precision = tp / max(tp + fp, 1);
recall = tp / max(tp + fn, 1);
f1 = 2 * precision * recall / max(precision + recall, eps);
end
