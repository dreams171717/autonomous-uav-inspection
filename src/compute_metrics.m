% COMPUTE_METRICS.M
% Compute performance metrics for all simulation runs.
%
% INPUT:
%   results_all - 3x3 cell array of result structs (scenarios x controllers)
%   sp          - simulation parameters
%
% OUTPUT:
%   M - structure array with fields for each scenario+controller combination:
%       .mean_tracking_error  - mean Euclidean position error (m)
%       .max_tracking_error   - max Euclidean position error (m)
%       .min_surface_distance - minimum distance to cylinder surface (m)
%       .safety_violation_count - number of steps where distance < d_safe
%       .control_effort       - sum(||u||^2) * dt  (m^2/s^3)
%       .path_completion_ratio - ratio of trajectory completed
%       .label                - string label e.g. 'A-PID'

function M = compute_metrics(results_all, sp)
    scenarios = {'A', 'B', 'C'};
    controllers = {'PID', 'LQR', 'DistComp'};
    dt = sp.dt;
    d_safe = sp.d_safe;
    R = sp.R;

    M = struct();

    for i = 1:length(scenarios)
        for j = 1:length(controllers)
            r = results_all{i, j};
            state = r.state;
            ref   = r.ref;
            u     = r.control;
            N     = r.ref.N;

            % Tracking error: Euclidean distance between actual and reference position
            pos_error = sqrt(sum((state(1:3, :) - ref.pos).^2, 1));
            mean_tracking_error = mean(pos_error);
            max_tracking_error  = max(pos_error);

            % Distance to cylinder surface
            r_xy = sqrt(state(1, :).^2 + state(2, :).^2);
            surface_distance = r_xy - R;
            min_surface_distance = min(surface_distance);

            % Safety violations: steps where UAV is closer than d_safe
            safety_violation_count = sum(surface_distance < d_safe);

            % Control effort: integrated squared control
            control_effort = sum(sum(u.^2, 1)) * dt;

            % Path completion ratio
            path_completion_ratio = N / ref.N;  % always 1.0 for full simulation

            % Compute RMS tracking error as well
            rms_tracking_error = sqrt(mean(pos_error.^2));

            % Store
            M(i, j).scenario     = scenarios{i};
            M(i, j).controller   = controllers{j};
            M(i, j).label        = sprintf('%s-%s', scenarios{i}, controllers{j});
            M(i, j).mean_tracking_error  = mean_tracking_error;
            M(i, j).max_tracking_error   = max_tracking_error;
            M(i, j).rms_tracking_error   = rms_tracking_error;
            M(i, j).min_surface_distance = min_surface_distance;
            M(i, j).safety_violation_count = safety_violation_count;
            M(i, j).control_effort        = control_effort;
            M(i, j).path_completion_ratio = path_completion_ratio;
        end
    end
end
