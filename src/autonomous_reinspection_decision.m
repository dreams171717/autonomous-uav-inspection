% AUTONOMOUS_REINSPECTION_DECISION.M
% Analyze first-pass inspection results and select cells for re-inspection.
%
% Candidate cells include:
%   1. High defect probability (above threshold)
%   2. Uncertain detection (probability in ambiguous range)
%   3. Poor image quality (below minimum, but observed)
%   4. Neighbourhood of known defects
%   5. Oblique first-pass view angle that can be improved by re-inspection
%
% Utility function per candidate:
%   U = w_defect*P_defect + w_uncertainty*uncertainty + w_quality*(1-Q)
%       + w_quality_gain*(Q_plan-Q) + w_view_angle*(A_plan-A)
%       + w_severity*severity - w_path*distance - w_risk*safety_risk
%
% INPUT:
%   grid       - surface grid after first inspection pass
%   uav_state  - 12x1 UAV state at end of first pass
%   dp         - decision parameters
%   sp         - simulation parameters
%
% OUTPUT:
%   selected_cells  - indices of cells selected for re-inspection
%   utility_scores  - utility scores for selected cells
%   decision_log    - structure with detailed decision info

function [selected_cells, utility_scores, decision_log] = autonomous_reinspection_decision(grid, uav_state, dp, sp)
    n_cells = length(grid);
    uav_pos = uav_state(1:3);

    % ---- Step 1: Identify candidate cells ----
    candidates = [];
    for idx = 1:n_cells
        cell = grid{idx};
        P = cell.defect_probability;
        Q = cell.best_quality;
        A = get_cell_field(cell, 'best_view_alignment', 0);
        is_candidate = false;

        % Criterion 1: High defect probability
        if P > dp.defect_prob_threshold
            is_candidate = true;
        end

        % Criterion 2: Uncertain (ambiguous probability)
        if P > dp.uncertainty_low && P < dp.uncertainty_high
            is_candidate = true;
        end

        % Criterion 3: Poor quality but was observed
        if Q < dp.min_quality_required && cell.observed_count > 0
            is_candidate = true;
        end

        % Criterion 4: observed from an oblique view; a revisit can face the
        % surface more directly and improve crack visibility.
        if A < dp.min_view_alignment_required && cell.observed_count > 0
            is_candidate = true;
        end

        if is_candidate
            candidates(end+1) = idx;
        end
    end

    % ---- Step 2: Include neighbours of defect cells ----
    if dp.include_neighbors
        extra_candidates = [];
        n_theta = 72;  % from vision_params
        n_z     = 30;
        for idx = 1:n_cells
            is_suspect = grid{idx}.detected || grid{idx}.defect_probability > dp.uncertainty_low;
            if is_suspect
                % Get cell coordinates
                theta_i = grid{idx}.theta;
                z_i = grid{idx}.z;
                % Check neighbours
                for jdx = 1:n_cells
                    dtheta = abs(grid{jdx}.theta - theta_i);
                    dtheta = min(dtheta, 2*pi - dtheta);
                    dz_abs = abs(grid{jdx}.z - z_i);
                    dtheta_cells = dtheta / (2*pi/n_theta);
                    dz_cells = dz_abs / (sp.H/n_z);
                    if max(dtheta_cells, dz_cells) <= dp.neighbor_radius
                        if ~ismember(jdx, candidates)
                            extra_candidates(end+1) = jdx;
                        end
                    end
                end
            end
        end
        candidates = union(candidates, extra_candidates);
    end

    % ---- Step 3: Compute utility for each candidate ----
    n_cand = length(candidates);
    if n_cand == 0
        selected_cells = [];
        utility_scores = [];
        decision_log.candidates = [];
        decision_log.n_candidates = 0;
        return;
    end

    U = zeros(n_cand, 1);
    for k = 1:n_cand
        idx = candidates(k);
        cell = grid{idx};
        P = cell.defect_probability;
        Q = cell.best_quality;
        A = get_cell_field(cell, 'best_view_alignment', 0);

        % Uncertainty: 1 - |P - 0.5|*2 (highest at P=0.5, lowest at P=0 or 1)
        uncertainty = 1 - abs(P - 0.5) * 2;

        % Distance cost
        dist = norm(cell.center - uav_pos);
        dist_norm = dist / (sp.traj_radius * 2);  % normalize

        % Safety risk: closer to surface = higher risk
        r_xy = norm(uav_pos(1:2));
        surface_dist = r_xy - sp.R;
        safety_risk = exp(-max(surface_dist, 0) / sp.d_safe);

        % Confidence prior from vision output only. Do not use ground-truth
        % defect severity here; otherwise the decision module would know the
        % answer before re-inspection.
        sev_prior = max(0, P - dp.uncertainty_low);

        % Predicted revisit imaging quality. The planned revisit waypoint
        % faces the surface normal at a controlled standoff, so cells with
        % poor first-pass quality but high planned quality get priority.
        [Q_plan, A_plan] = estimate_revisit_quality(cell, dp);
        quality_gain = max(0, Q_plan - Q);
        view_angle_gain = max(0, A_plan - A);

        % Confirmed regions receive lower priority than uncertain or
        % low-quality regions because they already contributed to recall.
        detected_penalty = 0.35 * double(cell.detected);

        % Composite utility
        U(k) = dp.w_defect * P ...
             + dp.w_uncertainty * uncertainty ...
             + dp.w_quality * (1 - Q) ...
             + dp.w_quality_gain * quality_gain ...
             + dp.w_view_angle * view_angle_gain ...
             + dp.w_severity * sev_prior ...
             - dp.w_path * dist_norm ...
             - dp.w_risk * safety_risk ...
             - detected_penalty;
    end

    % ---- Step 4: Select top N candidates ----
    [U_sorted, sort_idx] = sort(U, 'descend');
    n_select = min(dp.max_revisit_points, n_cand);
    selected_idx = sort_idx(1:n_select);

    selected_cells = candidates(selected_idx);
    utility_scores = U(selected_idx);

    decision_log.candidates   = candidates;
    decision_log.all_utilities = U;
    decision_log.n_candidates  = n_cand;
    decision_log.n_selected    = n_select;

    fprintf('  [Decision] %d candidates -> %d selected for re-inspection\n', n_cand, n_select);
end

function [Q_plan, A_plan] = estimate_revisit_quality(cell, dp)
    revisit_distance = dp.revisit_distance;
    A_plan = 1.0;  % planned waypoint is along the local surface normal
    q_dist = exp(-((revisit_distance - dp.quality_optimal_distance)^2) / ...
        (2 * dp.quality_sigma_distance^2));
    q_angle = A_plan ^ dp.quality_gamma_angle;
    q_motion = 1.0;  % reinspection is modelled as hover observation
    q_fog = exp(-dp.quality_salt_fog * revisit_distance);
    Q_plan = q_dist * q_angle * q_motion * q_fog;
    Q_plan = max(0, min(1, Q_plan));
end

function value = get_cell_field(cell_data, field_name, default_value)
    if isfield(cell_data, field_name)
        value = cell_data.(field_name);
    else
        value = default_value;
    end
end
