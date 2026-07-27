% VISION_DETECTION_MODEL.M
% For visible surface cells, compute defect detection probabilities and
% update the grid's accumulated detection statistics.
%
% This is a geometric-probabilistic proxy model, NOT a neural network.
% It models the detection pipeline as:
%   1. Image quality affected by distance, angle, motion blur, fog
%   2. Detection probability as sigmoid of quality and defect severity
%   3. False positives when quality is low on non-defect cells
%
% INPUT:
%   grid            - surface grid cell array (updated in place)
%   visible_indices - indices of cells visible in this observation
%   quality_scores  - quality scores for visible cells
%   vp              - vision parameters
%   classifier_ctx  - optional trained classifier context
%   observation_info - optional camera geometry info from camera_observation_model
%
% OUTPUT:
%   grid            - updated grid with new observations
%   detections      - structure with this frame's detection results
%       .new_detected    - indices of newly detected defects
%       .new_false_pos   - indices of new false positives
%       .n_visible       - number of visible cells

function [grid, detections] = vision_detection_model(grid, visible_indices, quality_scores, vp, classifier_ctx, observation_info)
    if nargin < 5
        classifier_ctx = [];
    end
    if nargin < 6
        observation_info = [];
    end

    detections = struct();
    detections.new_detected  = [];
    detections.new_false_pos = [];
    detections.n_visible     = length(visible_indices);

    for k = 1:length(visible_indices)
        idx = visible_indices(k);
        Q   = quality_scores(k);
        [grid, normal_align, obs_distance] = update_observation_geometry(grid, idx, k, Q, observation_info);

        % Below minimum quality -> no detection possible
        if Q < vp.min_quality_for_detection
            grid{idx}.observed_count = grid{idx}.observed_count + 1;
            grid{idx}.best_quality = max(grid{idx}.best_quality, Q);
            continue;
        end

        % Update observation statistics
        grid{idx}.observed_count = grid{idx}.observed_count + 1;
        grid{idx}.best_quality = max(grid{idx}.best_quality, Q);

        if grid{idx}.has_defect
            P_detect = compute_defect_detection_probability(grid{idx}, Q, vp, classifier_ctx);

            % Update accumulated probability
            % Using Bayesian-like update: 1 - prod(1 - P_i)
            prev_p = grid{idx}.defect_probability;
            grid{idx}.defect_probability = 1 - (1 - prev_p) * (1 - P_detect * 0.3);
            % The 0.3 factor accounts for diminishing returns of repeated observations

            % Bernoulli trial for this observation
            if rand() < P_detect
                grid{idx}.detected = true;
                detections.new_detected(end+1) = idx;
            end
        else
            P_fp = compute_false_positive_probability(Q, vp, classifier_ctx);
            prev_p = grid{idx}.defect_probability;
            grid{idx}.defect_probability = 1 - (1 - prev_p) * (1 - P_fp * 0.2);
            if rand() < P_fp
                grid{idx}.detected = true;
                detections.new_false_pos(end+1) = idx;
            end
        end
    end
end

function [grid, normal_align, obs_distance] = update_observation_geometry(grid, idx, k, Q, observation_info)
    normal_align = 0;
    obs_distance = inf;
    if ~isempty(observation_info)
        if isfield(observation_info, 'normal_align') && numel(observation_info.normal_align) >= k
            normal_align = observation_info.normal_align(k);
            if ~isfield(grid{idx}, 'best_view_alignment')
                grid{idx}.best_view_alignment = 0;
            end
            grid{idx}.best_view_alignment = max(grid{idx}.best_view_alignment, normal_align);
        end
        if isfield(observation_info, 'distance') && numel(observation_info.distance) >= k
            obs_distance = observation_info.distance(k);
            if ~isfield(grid{idx}, 'best_observation_distance')
                grid{idx}.best_observation_distance = inf;
            end
            if Q >= grid{idx}.best_quality
                grid{idx}.best_observation_distance = obs_distance;
            end
        end
    end
end

function P_detect = compute_defect_detection_probability(cell_data, Q, vp, classifier_ctx)
    % Base geometric-probabilistic proxy.
    severity = cell_data.defect_severity;
    logit = vp.a_sigmoid * (Q - vp.q0_sigmoid) + vp.b_severity * severity;
    P_proxy = 1 / (1 + exp(-logit));

    if is_classifier_available(classifier_ctx)
        switch classifier_ctx.mode
            case 'calibrated_proxy'
                % Use the real model's validation recall as a calibration term.
                % This keeps the 6-DOF simulation fast while grounding the
                % probability scale in the trained classifier.
                model_recall = classifier_ctx.metrics.recall;
                model_f1 = classifier_ctx.metrics.f1;
                P_detect = P_proxy * (0.65 + 0.35 * model_recall) * (0.80 + 0.20 * model_f1);
            case 'sampled_image_classifier'
                P_img = sampled_image_probability(true, Q, classifier_ctx);
                P_detect = 0.45 * P_proxy + 0.55 * P_img;
            otherwise
                P_detect = P_proxy;
        end
    else
        P_detect = P_proxy;
    end

    P_detect = max(0, min(1, P_detect));
end

function P_fp = compute_false_positive_probability(Q, vp, classifier_ctx)
    P_proxy = vp.fp_max * (1 - Q);

    if is_classifier_available(classifier_ctx)
        switch classifier_ctx.mode
            case 'calibrated_proxy'
                precision = classifier_ctx.metrics.precision;
                fp_scale = max(0.10, 1 - precision);
                P_fp = P_proxy * (0.5 + fp_scale);
            case 'sampled_image_classifier'
                P_img = sampled_image_probability(false, Q, classifier_ctx);
                P_fp = 0.5 * P_proxy + 0.5 * P_img;
            otherwise
                P_fp = P_proxy;
        end
    else
        P_fp = P_proxy;
    end

    P_fp = max(0, min(1, P_fp));
end

function ok = is_classifier_available(classifier_ctx)
    ok = ~isempty(classifier_ctx) && isfield(classifier_ctx, 'available') && classifier_ctx.available;
end

function P_img = sampled_image_probability(has_defect, Q, classifier_ctx)
    if isempty(classifier_ctx.patch_library)
        P_img = Q * double(has_defect) + 0.02 * double(~has_defect);
        return;
    end

    if has_defect
        files = classifier_ctx.patch_library.crack_files;
    else
        files = classifier_ctx.patch_library.noncrack_files;
    end

    if isempty(files)
        P_img = Q * double(has_defect) + 0.02 * double(~has_defect);
        return;
    end

    idx = randi(numel(files));
    img = imread(files{idx});
    img = degrade_image_by_quality(img, Q);
    P_img = predict_defect_probability(img, classifier_ctx);
end

function img_out = degrade_image_by_quality(img, Q)
    img_out = im2single(img);
    if size(img_out, 3) == 1
        img_out = repmat(img_out, 1, 1, 3);
    end

    % Low quality corresponds to darker, noisier, lower-contrast imagery,
    % approximating salt fog, low light and motion blur.
    contrast = 0.45 + 0.55 * Q;
    brightness = -0.15 * (1 - Q);
    img_out = img_out * contrast + brightness;
    noise_sigma = 0.03 * (1 - Q);
    img_out = img_out + noise_sigma * randn(size(img_out), 'single');
    img_out = max(0, min(1, img_out));
end
