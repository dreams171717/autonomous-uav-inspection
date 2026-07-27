% SIMULATE_UAV_6DOF_VISION.M
% Run a full 6-DOF UAV inspection simulation with vision and autonomous
% re-inspection decision-making.
%
% INPUT:
%   controller_type - 'Cascade' or 'DistComp'
%   do_vision       - true/false, whether to run vision & re-inspection
%   scenario_name   - 'A', 'B', or 'C'
%   uav_p           - 6-DOF UAV parameters
%   sp              - simulation parameters
%   vp              - vision parameters
%   dp              - decision parameters
%
% OUTPUT:
%   result - comprehensive structure with all simulation data

function result = simulate_uav_6dof_vision(controller_type, do_vision, scenario_name, uav_p, sp, vp, dp)
    rng(10);  % keep wind, gust, and detection randomness repeatable across controllers

    dt = sp.dt;
    g  = uav_p.g;
    m  = uav_p.m;

    % Select scenario
    switch scenario_name
        case 'A'; scenario = sp.scenario_A;
        case 'B'; scenario = sp.scenario_B;
        case 'C'; scenario = sp.scenario_C;
        otherwise; error('Unknown scenario: %s', scenario_name);
    end

    % ---- Generate reference trajectory ----
    ref = generate_inspection_path_6dof(sp);
    N = ref.N;

    % ---- Initialize 6-DOF state (start at reference, hover attitude) ----
    state = zeros(12, N);
    state(1:3, 1) = ref.pos(:, 1);
    state(4:6, 1) = ref.vel(:, 1);
    state(9, 1)   = ref.yaw(1);   % psi
    % phi, theta, p, q, r remain 0 (starting from hover-like)

    % Storage
    u_hist     = zeros(4, N);
    int_e_hist = zeros(3, N);
    d_trans_hist = zeros(3, N);
    tau_dist_hist = zeros(3, N);
    dbg_hist   = struct();

    % Controller state
    d_hat     = zeros(3, 1);
    int_e     = zeros(3, 1);
    gust_state = zeros(3, 1);

    % ---- Vision initialization ----
    surface_grid_before = [];
    surface_grid_after  = [];
    vision_log = [];
    revisit_waypoints = [];
    if do_vision
        dyn_rng_state = rng;
        rng(2001);
        surface_grid_before = generate_surface_grid(sp, vp);
        [surface_grid_before, ~, ~] = generate_surface_defects(surface_grid_before, sp, vp);
        surface_grid_after = surface_grid_before;  % copy for after-revisit
        vision_log = struct('t', {}, 'n_visible', {}, 'n_detected', {}, 'n_fp', {});
        mlp = ml_classifier_params();
        classifier_ctx = initialize_defect_classifier(mlp);
        rng(dyn_rng_state);
    else
        classifier_ctx = [];
    end

    % ---- First-pass inspection simulation ----
    obs_interval = vp.observation_interval;

    for k = 1:N-1
        xk = state(:, k);

        % Disturbance
        [dk_trans, dk_tau, ~, gust_state] = disturbance_model_6dof(xk, sp, ref.t(k), scenario, gust_state, uav_p);
        d_trans_hist(:, k) = dk_trans;
        tau_dist_hist(:, k) = dk_tau;

        % Reference
        rp = ref.pos(:, k); rv = ref.vel(:, k); ra = ref.acc(:, k); ry = ref.yaw(k);

        % Control
        T_hover = m * g;  % nominal hover thrust
        switch controller_type
            case 'Cascade'
                [uk, int_e, dbg] = controller_6dof_cascade(xk, rp, rv, ra, ry, [], int_e, sp, uav_p);
            case 'DistComp'
                if k == 1
                    [uk, d_hat, int_e, dbg] = controller_6dof_distcomp(xk, rp, rv, ra, ry, ...
                        d_hat, int_e, [T_hover;0;0;0], xk, sp, uav_p);
                else
                    [uk, d_hat, int_e, dbg] = controller_6dof_distcomp(xk, rp, rv, ra, ry, ...
                        d_hat, int_e, u_hist(:,k-1), state(:,k-1), sp, uav_p);
                end
            otherwise
                error('Unknown controller: %s', controller_type);
        end

        % Saturate
        uk = saturate_6dof_control(uk, uav_p);
        u_hist(:, k) = uk;
        int_e_hist(:, k) = int_e;

        % Dynamics
        state(:, k+1) = dynamics_6dof(xk, uk, dk_trans, dk_tau, uav_p, dt);

        % Clamp attitude
        state(7, k+1) = max(-uav_p.max_tilt_rad, min(uav_p.max_tilt_rad, state(7, k+1)));
        state(8, k+1) = max(-uav_p.max_tilt_rad, min(uav_p.max_tilt_rad, state(8, k+1)));

        % Clamp velocity
        vel_norm = norm(state(4:6, k+1));
        if vel_norm > uav_p.max_speed
            state(4:6, k+1) = state(4:6, k+1) * (uav_p.max_speed / vel_norm);
        end

        % ---- Vision observation ----
        if do_vision && mod(k, obs_interval) == 0
            dyn_rng_state = rng;
            rng(30000 + k);
            [vis_idx, qual, obs_info] = camera_observation_model(state(1:3, k+1), state(7:9, k+1), ...
                surface_grid_before, vp, state(4:6, k+1));
            [surface_grid_before, dets] = vision_detection_model(surface_grid_before, vis_idx, qual, vp, classifier_ctx, obs_info);
            rng(dyn_rng_state);

            vlog.t = ref.t(k);
            vlog.n_visible = dets.n_visible;
            vlog.n_detected = length(dets.new_detected);
            vlog.n_fp = length(dets.new_false_pos);
            vision_log(end+1) = vlog;
        end

        if mod(k, 500) == 0
            fprintf('  [%s] Step %d/%d\n', controller_type, k, N);
        end
    end

    % Final step disturbance
    [dk_f, ~] = disturbance_model_6dof(state(:,N), sp, ref.t(N), scenario, gust_state, uav_p);
    d_trans_hist(:, N) = dk_f;

    % ---- Autonomous re-inspection ----
    revisit_executed = false;
    if do_vision
        [sel_cells, ~, dec_log] = autonomous_reinspection_decision(surface_grid_before, state(:,N), dp, sp);
        revisit_waypoints = generate_reinspection_path(sel_cells, surface_grid_before, state(:,N), dp, sp);
        n_wp = length(revisit_waypoints);

        if n_wp > 0
            revisit_executed = true;
            % Copy grid for after-revisit
            surface_grid_after = surface_grid_before;

            % Simple waypoint following for re-inspection
            for w = 1:n_wp
                wp = revisit_waypoints(w);
                % Hover at waypoint. The camera detector runs at the same
                % observation interval as the first-pass inspection, not at
                % every flight-control integration step.
                hover_observations = max(1, round(wp.hover_t / (vp.observation_interval * dt)));
                for hs = 1:hover_observations
                    % Run vision at hover (simplified: UAV at waypoint)
                    rng(40000 + w * 100 + hs);
                    [vis_idx, qual, obs_info] = camera_observation_model(wp.pos, [0;0;wp.yaw], ...
                        surface_grid_after, vp, [0;0;0]);
                    [surface_grid_after, ~] = vision_detection_model(surface_grid_after, vis_idx, qual, vp, classifier_ctx, obs_info);
                end
            end
            fprintf('  [%s] Re-inspection: %d waypoints visited\n', controller_type, n_wp);
        end
    end

    % ---- Package results ----
    result.scenario       = scenario_name;
    result.controller     = controller_type;
    result.t              = ref.t;
    result.state          = state;
    result.control        = u_hist;
    result.int_error      = int_e_hist;
    result.d_trans        = d_trans_hist;
    result.tau_dist       = tau_dist_hist;
    result.ref            = ref;
    result.surface_grid_before = surface_grid_before;
    result.surface_grid_after  = surface_grid_after;
    result.revisit_waypoints   = revisit_waypoints;
    result.vision_log          = vision_log;
    result.revisit_executed    = revisit_executed;
    result.classifier_ctx      = classifier_ctx;
end
