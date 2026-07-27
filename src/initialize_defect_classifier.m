% INITIALIZE_DEFECT_CLASSIFIER.M
% Load the optional trained defect classifier for simulation integration.
%
% INPUT:
%   mlp - configuration from ml_classifier_params
%
% OUTPUT:
%   ctx - classifier context. ctx.available=false means fallback to the
%         original geometric-probabilistic proxy model.

function ctx = initialize_defect_classifier(mlp)
    ctx = struct();
    ctx.available = false;
    ctx.mode = mlp.classifier_mode;
    ctx.model_path = mlp.model_path;
    ctx.patch_library_path = mlp.patch_library_path;
    ctx.metrics = [];
    ctx.net = [];
    ctx.patch_library = [];
    ctx.input_size = mlp.input_size;
    ctx.max_classifier_cells_per_observation = mlp.max_classifier_cells_per_observation;

    if ~mlp.enable_in_simulation
        fprintf('[Classifier] Disabled by configuration. Using proxy vision model.\n');
        return;
    end

    if ~exist(mlp.model_path, 'file')
        fprintf('[Classifier] No trained model found at %s. Using proxy vision model.\n', mlp.model_path);
        return;
    end

    S = load(mlp.model_path, 'net', 'metrics');
    ctx.net = S.net;
    ctx.metrics = S.metrics;
    ctx.input_size = S.metrics.input_size;
    ctx.available = true;

    if exist(mlp.patch_library_path, 'file')
        P = load(mlp.patch_library_path, 'patch_library');
        ctx.patch_library = P.patch_library;
    end

    fprintf('[Classifier] Loaded trained defect classifier: Accuracy %.1f%%, F1 %.1f%%\n', ...
            ctx.metrics.test_accuracy*100, ctx.metrics.f1*100);
end
