% COMPUTE_METRICS_6DOF_VISION.M
% Compute control, vision, and decision metrics for 6-DOF simulation results.
%
% INPUT:
%   result    - result structure from simulate_uav_6dof_vision
%   sp        - simulation parameters
%   uav_p     - UAV parameters
%
% OUTPUT:
%   M - structure with all metrics

function M = compute_metrics_6dof_vision(result, sp, uav_p)
    dt = sp.dt;
    state = result.state;
    ref   = result.ref;
    u     = result.control;

    % ---- Control metrics ----
    pos_error = sqrt(sum((state(1:3, :) - ref.pos).^2, 1));
    M.mean_tracking_error = mean(pos_error);
    M.max_tracking_error  = max(pos_error);
    M.rms_tracking_error  = sqrt(mean(pos_error.^2));

    % Surface distance
    r_xy = sqrt(state(1,:).^2 + state(2,:).^2);
    surf_dist = r_xy - sp.R;
    M.min_surface_distance = min(surf_dist);
    M.safety_violation_count = sum(surf_dist < sp.d_safe);

    % Attitude metrics
    M.mean_attitude_error_deg = mean(rad2deg(abs(state(7,:)) + abs(state(8,:))));
    M.max_roll_deg  = max(rad2deg(abs(state(7,:))));
    M.max_pitch_deg = max(rad2deg(abs(state(8,:))));
    M.max_omega_deg_s = max(rad2deg(vecnorm(state(10:12,:), 2, 1)));

    % Thrust saturation
    M.thrust_saturation_count = sum(u(1,:) >= uav_p.T_max * 0.99);

    % Control effort
    M.control_effort = sum(vecnorm(u(2:4,:), 2, 1).^2) * dt;

    % Stability check
    M.has_instability = any(isnan(state(:))) || M.max_roll_deg > 80 || M.max_pitch_deg > 80;

    % Path completion
    M.path_completion_ratio = 1.0;
    n_defect_cells = 0;

    % ---- Vision metrics (only if vision data exists) ----
    if ~isempty(result.surface_grid_before)
        grid_before = result.surface_grid_before;
        grid_after  = result.surface_grid_after;
        n_cells = length(grid_before);
        n_defect_cells = 0;

        for i = 1:n_cells
            if grid_before{i}.has_defect
                n_defect_cells = n_defect_cells + 1;
            end
        end

        % Coverage
        M.coverage_before = sum(cellfun(@(c) c.observed_count > 0, grid_before)) / n_cells;
        M.coverage_after  = sum(cellfun(@(c) c.observed_count > 0, grid_after)) / n_cells;

        % Image quality
        qualities = cellfun(@(c) c.best_quality, grid_before);
        M.mean_quality = mean(qualities(qualities > 0));
        if isnan(M.mean_quality); M.mean_quality = 0; end
        M.high_quality_coverage = sum(qualities > 0.6) / n_cells;

        % Defect recall
        defect_recall_before = 0;
        defect_recall_after  = 0;
        false_pos_before = 0;
        false_pos_after = 0;
        for i = 1:n_cells
            if grid_before{i}.has_defect
                if grid_before{i}.detected
                    defect_recall_before = defect_recall_before + 1;
                end
            elseif grid_before{i}.detected
                false_pos_before = false_pos_before + 1;
            end
            if grid_after{i}.has_defect
                if grid_after{i}.detected
                    defect_recall_after = defect_recall_after + 1;
                end
            elseif grid_after{i}.detected
                false_pos_after = false_pos_after + 1;
            end
        end
        if n_defect_cells > 0
            M.defect_recall_before = defect_recall_before / n_defect_cells;
            M.defect_recall_after  = defect_recall_after / n_defect_cells;
        else
            M.defect_recall_before = 0;
            M.defect_recall_after = 0;
        end
        M.false_positive_count_before = false_pos_before;
        M.false_positive_count_after  = false_pos_after;
        M.missed_defect_count_before = n_defect_cells - defect_recall_before;
        M.missed_defect_count_after  = n_defect_cells - defect_recall_after;
        M.defect_count = n_defect_cells;

        % Re-inspection improvement
        M.recall_improvement = M.defect_recall_after - M.defect_recall_before;

        % Revisit metrics
        M.n_revisit_waypoints = length(result.revisit_waypoints);
        % Extra path length (approximate)
        extra_dist = 0;
        if M.n_revisit_waypoints > 0
            wp_list = result.revisit_waypoints;
            prev_pos = state(1:3, end);
            for w = 1:length(wp_list)
                extra_dist = extra_dist + norm(wp_list(w).pos - prev_pos);
                prev_pos = wp_list(w).pos;
            end
        end
        M.extra_path_length = extra_dist;
        M.extra_mission_time = M.n_revisit_waypoints * 2.0;  % hover time only
    end

    % ---- Decision metrics ----
    M.n_total_defects = n_defect_cells;
end
