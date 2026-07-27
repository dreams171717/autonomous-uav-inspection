% ML_CLASSIFIER_PARAMS.M
% Configuration for the optional real-image defect classifier.
%
% The default target is SDNET2018 because it is a binary crack/non-crack
% dataset and is practical for a short course project.

function p = ml_classifier_params()
    p.dataset_name = 'SDNET2018';
    root_candidates = {
        fullfile(pwd, 'SDNET2018')
        fullfile(pwd, 'data', 'SDNET2018')
    };
    p.dataset_root = root_candidates{1};
    for i = 1:numel(root_candidates)
        if exist(root_candidates{i}, 'dir')
            p.dataset_root = root_candidates{i};
            break;
        end
    end

    p.output_dir = fullfile(pwd, 'models');
    p.model_path = fullfile(p.output_dir, 'sdnet_lightweight_cnn.mat');
    p.patch_library_path = fullfile(p.output_dir, 'sdnet_patch_library.mat');

    % Lightweight transfer learning is more reliable than training a small
    % CNN from scratch, while still keeping the model practical for UAV use.
    p.network_type = 'squeezenet_transfer';  % squeezenet_transfer | custom_cnn
    p.input_size = [227 227 3];
    p.max_images_per_class = 3000;
    p.train_ratio = 0.70;
    p.val_ratio = 0.15;
    p.test_ratio = 0.15;
    p.random_seed = 7;

    p.max_epochs = 6;
    p.mini_batch_size = 64;
    p.initial_learn_rate = 1e-4;

    % Simulation integration. The default is calibrated_proxy so the 6-DOF
    % simulation remains fast. Set mode to sampled_image_classifier only for
    % smaller debug runs because it reads and classifies real image patches.
    p.enable_in_simulation = true;
    p.classifier_mode = 'calibrated_proxy';  % calibrated_proxy | sampled_image_classifier
    p.max_classifier_cells_per_observation = 24;
end
