% DECISION_PARAMS.M
% Autonomous re-inspection decision parameters.
%
% INPUT:  none
% OUTPUT: dp - structure with decision-making parameters

function dp = decision_params()
    % ---- Re-inspection thresholds ----
    dp.defect_prob_threshold = 0.65;     % above this -> likely defect, needs revisit
    dp.uncertainty_low       = 0.35;     % below this -> likely clean
    dp.uncertainty_high      = 0.65;     % above this -> ambiguous, needs revisit
    dp.min_quality_required  = 0.55;     % below this -> poor image, needs retake

    % ---- Revisit limits ----
    dp.max_revisit_points    = 8;        % max number of revisit waypoints
    dp.revisit_hover_time    = 2.0;      % s, hover time at each revisit point
    dp.revisit_distance      = 5.5;      % m, standoff distance for re-inspection

    % ---- Utility function weights ----
    dp.w_defect      = 0.35;             % defect probability weight
    dp.w_uncertainty = 0.20;             % uncertainty weight
    dp.w_quality     = 0.12;             % low first-pass image quality weight
    dp.w_quality_gain = 0.12;            % expected quality improvement weight
    dp.w_view_angle  = 0.05;             % expected view-angle improvement weight
    dp.w_severity    = 0.10;             % probability-derived severity prior weight
    dp.w_path        = 0.03;             % path cost weight
    dp.w_risk        = 0.03;             % safety risk weight

    % ---- Revisit image-quality planning ----
    dp.min_view_alignment_required = 0.65; % below this -> oblique view, needs retake
    dp.quality_optimal_distance = 5.5;     % m, planned high-quality revisit distance
    dp.quality_sigma_distance = 5.0;       % m, distance quality decay width
    dp.quality_gamma_angle = 1.5;          % angle quality exponent
    dp.quality_salt_fog = 0.015;           % per-meter salt fog attenuation

    % ---- Neighbourhood inclusion ----
    dp.include_neighbors     = true;
    dp.neighbor_radius       = 2;        % cells, radius for neighbour inclusion
end
