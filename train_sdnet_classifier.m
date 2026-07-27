% TRAIN_SDNET_CLASSIFIER.M
% Train a lightweight binary crack classifier on SDNET2018-compatible data.
%
% Usage:
%   Place SDNET2018 under ./SDNET2018 or ./data/SDNET2018, then run:
%   >> train_sdnet_classifier
%
% Outputs:
%   models/sdnet_lightweight_cnn.mat
%   models/sdnet_patch_library.mat
%   results/fig_sdnet_training_confusion.png

clear; clc; close all;

addpath(fullfile(pwd, 'config'));
addpath(fullfile(pwd, 'src'));

p = ml_classifier_params();
if ~exist(p.output_dir, 'dir')
    mkdir(p.output_dir);
end
if ~exist(fullfile(pwd, 'results'), 'dir')
    mkdir(fullfile(pwd, 'results'));
end

fprintf('=============================================================\n');
fprintf(' Training lightweight defect classifier on %s\n', p.dataset_name);
fprintf('=============================================================\n');

rng(p.random_seed);
imds = prepare_sdnet_datastore(p.dataset_root, p.max_images_per_class);

[imdsTrain, imdsRest] = splitEachLabel(imds, p.train_ratio, 'randomized');
remaining_ratio = p.val_ratio + p.test_ratio;
val_fraction_of_rest = p.val_ratio / remaining_ratio;
[imdsVal, imdsTest] = splitEachLabel(imdsRest, val_fraction_of_rest, 'randomized');

augTrain = augmentedImageDatastore(p.input_size, imdsTrain, ...
    'ColorPreprocessing', 'gray2rgb', ...
    'DataAugmentation', imageDataAugmenter( ...
        'RandRotation', [-8 8], ...
        'RandXReflection', true, ...
        'RandYReflection', true, ...
        'RandXTranslation', [-4 4], ...
        'RandYTranslation', [-4 4], ...
        'RandScale', [0.9 1.1]));
augVal = augmentedImageDatastore(p.input_size, imdsVal, 'ColorPreprocessing', 'gray2rgb');
augTest = augmentedImageDatastore(p.input_size, imdsTest, 'ColorPreprocessing', 'gray2rgb');

layers = build_sdnet_classifier_layers(p);

options = trainingOptions('adam', ...
    'MaxEpochs', p.max_epochs, ...
    'MiniBatchSize', p.mini_batch_size, ...
    'InitialLearnRate', p.initial_learn_rate, ...
    'Shuffle', 'every-epoch', ...
    'ValidationData', augVal, ...
    'ValidationFrequency', 50, ...
    'Verbose', true, ...
    'Plots', 'none');

net = trainNetwork(augTrain, layers, options);

YPred = classify(net, augTest);
YTest = imdsTest.Labels;
test_accuracy = mean(YPred == YTest);

scores = predict(net, augTest);
class_names = string(net.Layers(end).Classes);
crack_col = find(class_names == "crack", 1);
if isempty(crack_col)
    crack_col = find(contains(lower(class_names), "crack"), 1);
end
if isempty(crack_col)
    error('Could not find crack class in trained network classes.');
end
P_crack = scores(:, crack_col);

tp = sum(YPred == 'crack' & YTest == 'crack');
fp = sum(YPred == 'crack' & YTest == 'noncrack');
fn = sum(YPred == 'noncrack' & YTest == 'crack');
precision = tp / max(tp + fp, 1);
recall = tp / max(tp + fn, 1);
f1 = 2 * precision * recall / max(precision + recall, eps);

metrics = struct();
metrics.dataset_name = p.dataset_name;
metrics.test_accuracy = test_accuracy;
metrics.precision = precision;
metrics.recall = recall;
metrics.f1 = f1;
metrics.class_names = class_names;
metrics.crack_col = crack_col;
metrics.input_size = p.input_size;
metrics.trained_at = char(datetime('now'));

save(p.model_path, 'net', 'metrics', 'p', '-v7.3');
fprintf('[Model] Saved classifier to %s\n', p.model_path);
fprintf('[Metrics] Accuracy=%.3f Precision=%.3f Recall=%.3f F1=%.3f\n', ...
        test_accuracy, precision, recall, f1);

% Save a small image patch library for optional sampled-image simulation.
patch_library = struct();
patch_library.crack_files = imdsTest.Files(YTest == 'crack');
patch_library.noncrack_files = imdsTest.Files(YTest == 'noncrack');
patch_library.max_files_per_class = min(500, min(numel(patch_library.crack_files), numel(patch_library.noncrack_files)));
patch_library.crack_files = patch_library.crack_files(1:patch_library.max_files_per_class);
patch_library.noncrack_files = patch_library.noncrack_files(1:patch_library.max_files_per_class);
save(p.patch_library_path, 'patch_library');
fprintf('[Patch Library] Saved sampled patch file lists to %s\n', p.patch_library_path);

fig = figure('Name', 'SDNET Confusion Matrix', 'Position', [100, 100, 700, 600]);
confusionchart(localize_defect_labels(YTest), localize_defect_labels(YPred));
title(sprintf('SDNET2018 裂缝分类混淆矩阵 | 准确率 %.1f%%', test_accuracy*100));
saveas(fig, fullfile('results', 'fig_sdnet_training_confusion.png'));

fprintf('Training complete.\n');

function layers = build_sdnet_classifier_layers(p)
    switch p.network_type
        case 'squeezenet_transfer'
            base_net = squeezenet;
            layers = layerGraph(base_net);
            layers = replaceLayer(layers, 'conv10', ...
                convolution2dLayer(1, 2, ...
                    'Name', 'conv10', ...
                    'WeightLearnRateFactor', 10, ...
                    'BiasLearnRateFactor', 10));
            layers = replaceLayer(layers, 'ClassificationLayer_predictions', ...
                classificationLayer('Name', 'classoutput'));

        case 'custom_cnn'
            layers = [
                imageInputLayer(p.input_size, 'Name', 'input', 'Normalization', 'zerocenter')

                convolution2dLayer(3, 16, 'Padding', 'same', 'Name', 'conv1')
                batchNormalizationLayer('Name', 'bn1')
                reluLayer('Name', 'relu1')
                maxPooling2dLayer(2, 'Stride', 2, 'Name', 'pool1')

                convolution2dLayer(3, 32, 'Padding', 'same', 'Name', 'conv2')
                batchNormalizationLayer('Name', 'bn2')
                reluLayer('Name', 'relu2')
                maxPooling2dLayer(2, 'Stride', 2, 'Name', 'pool2')

                convolution2dLayer(3, 64, 'Padding', 'same', 'Name', 'conv3')
                batchNormalizationLayer('Name', 'bn3')
                reluLayer('Name', 'relu3')
                maxPooling2dLayer(2, 'Stride', 2, 'Name', 'pool3')

                convolution2dLayer(3, 96, 'Padding', 'same', 'Name', 'conv4')
                batchNormalizationLayer('Name', 'bn4')
                reluLayer('Name', 'relu4')
                globalAveragePooling2dLayer('Name', 'gap')

                dropoutLayer(0.25, 'Name', 'dropout')
                fullyConnectedLayer(2, 'Name', 'fc')
                softmaxLayer('Name', 'softmax')
                classificationLayer('Name', 'classoutput')];

        otherwise
            error('Unsupported network_type: %s', p.network_type);
    end
end

function labels_cn = localize_defect_labels(labels)
    label_strings = string(labels);
    label_strings(label_strings == "crack") = "裂缝";
    label_strings(label_strings == "noncrack") = "正常";
    labels_cn = categorical(label_strings, ["裂缝", "正常"]);
end
