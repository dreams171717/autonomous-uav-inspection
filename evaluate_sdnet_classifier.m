% EVALUATE_SDNET_CLASSIFIER.M
% Quick check for the saved SDNET2018 defect classifier.
%
% Usage:
%   >> evaluate_sdnet_classifier

clear; clc; close all;
addpath(fullfile(pwd, 'config'));
addpath(fullfile(pwd, 'src'));

mlp = ml_classifier_params();
ctx = initialize_defect_classifier(mlp);
if ~ctx.available
    error('No trained classifier is available. Run train_sdnet_classifier first.');
end

fprintf('Loaded model: %s\n', mlp.model_path);
fprintf('Accuracy: %.2f%%\n', ctx.metrics.test_accuracy * 100);
fprintf('Precision: %.2f%%\n', ctx.metrics.precision * 100);
fprintf('Recall: %.2f%%\n', ctx.metrics.recall * 100);
fprintf('F1: %.2f%%\n', ctx.metrics.f1 * 100);

if exist(mlp.dataset_root, 'dir')
    rng(mlp.random_seed);
    imds = prepare_sdnet_datastore(mlp.dataset_root, mlp.max_images_per_class);
    [~, imdsRest] = splitEachLabel(imds, mlp.train_ratio, 'randomized');
    remaining_ratio = mlp.val_ratio + mlp.test_ratio;
    val_fraction_of_rest = mlp.val_ratio / remaining_ratio;
    [~, imdsTest] = splitEachLabel(imdsRest, val_fraction_of_rest, 'randomized');
    augTest = augmentedImageDatastore(ctx.input_size, imdsTest, 'ColorPreprocessing', 'gray2rgb');
    YPred = classify(ctx.net, augTest);
    YTest = imdsTest.Labels;

    fig_cm = figure('Name', 'SDNET Confusion Matrix', 'Position', [100, 100, 700, 600]);
    confusionchart(localize_defect_labels(YTest), localize_defect_labels(YPred));
    title(sprintf('SDNET2018 裂缝分类混淆矩阵 | 准确率 %.1f%%', mean(YPred == YTest) * 100));
    saveas(fig_cm, fullfile('results', 'fig_sdnet_training_confusion.png'));
end

if ~isempty(ctx.patch_library)
    n_show = min(8, min(numel(ctx.patch_library.crack_files), numel(ctx.patch_library.noncrack_files)));
    fig = figure('Name', 'SDNET Classifier Samples', 'Position', [100, 100, 1200, 600]);
    tiledlayout(2, n_show, 'Padding', 'compact');
    for i = 1:n_show
        f = ctx.patch_library.crack_files{i};
        p = predict_defect_probability(f, ctx);
        nexttile; imshow(f); title(sprintf('裂缝 %.2f', p));
    end
    for i = 1:n_show
        f = ctx.patch_library.noncrack_files{i};
        p = predict_defect_probability(f, ctx);
        nexttile; imshow(f); title(sprintf('正常 %.2f', p));
    end
    saveas(fig, fullfile('results', 'fig_sdnet_classifier_samples.png'));
end

function labels_cn = localize_defect_labels(labels)
    label_strings = string(labels);
    label_strings(label_strings == "crack") = "裂缝";
    label_strings(label_strings == "noncrack") = "正常";
    labels_cn = categorical(label_strings, ["裂缝", "正常"]);
end
