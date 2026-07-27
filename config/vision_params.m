% VISION_PARAMS.M
% Vision system parameters for UAV inspection camera model.
%
% INPUT:  none
% OUTPUT: vp - structure with camera and vision detection parameters
%
% Models a Zenmuse L2-equivalent RGB camera for surface inspection.
% This is a geometric-probabilistic proxy model, NOT a trained neural network.

function vp = vision_params()
    % ---- Camera specifications ----
    vp.camera_fov_h_deg      = 70;       % deg, horizontal field of view
    vp.camera_fov_v_deg      = 55;       % deg, vertical field of view
    vp.camera_fov_h_rad      = deg2rad(vp.camera_fov_h_deg);
    vp.camera_fov_v_rad      = deg2rad(vp.camera_fov_v_deg);
    vp.camera_max_range      = 20;       % m, maximum detection range
    vp.camera_min_range      = 2;        % m, minimum focus distance
    vp.camera_optimal_distance = 5.5;    % m, best imaging distance near the new standoff
    vp.image_resolution      = [1920, 1080]; % pixels

    % ---- Image quality model parameters ----
    vp.sigma_distance        = 5.0;      % m, distance quality decay width
    vp.gamma_angle           = 1.5;      % angle quality exponent
    vp.k_motion_blur         = 0.08;     % motion blur coefficient
    vp.k_salt_fog            = 0.015;    % salt fog attenuation (per meter)

    % ---- Detection probability model ----
    vp.min_quality_for_detection = 0.45; % minimum quality to attempt detection
    vp.detection_threshold   = 0.65;     % quality threshold for confident detection
    vp.a_sigmoid             = 8.0;      % sigmoid steepness
    vp.q0_sigmoid            = 0.55;     % sigmoid midpoint quality
    vp.b_severity            = 2.0;      % severity boost coefficient
    vp.fp_max                = 0.01;     % maximum false positive rate

    % ---- Surface grid resolution ----
    vp.theta_bins            = 72;       % angular resolution (5 deg)
    vp.z_bins                = 30;       % vertical resolution (~1 m)

    % ---- Observation timing ----
    vp.observation_interval  = 10;       % steps between camera observations
end
