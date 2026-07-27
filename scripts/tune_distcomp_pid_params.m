% Sweep disturbance-compensation parameters for the 6-DOF PID controller.

clear; clc; close all;

repo_root = fileparts(fileparts(mfilename('fullpath')));
cd(repo_root);
addpath(fullfile(repo_root, 'config'));
addpath(fullfile(repo_root, 'src'));

uav_p = uav_m350_params();
sp0 = sim_params();
vp = vision_params();
dp = decision_params();

alpha_values = [0.88, 0.92, 0.96, 0.98];
beta_values = [0.00, 0.20, 0.40, 0.60, 0.80, 0.95, 1.10];

rows = [];
for alpha = alpha_values
    for beta = beta_values
        sp = sp0;
        sp.dc_alpha = alpha;
        sp.dc_beta = beta;

        r = simulate_uav_6dof_vision('DistComp', false, 'C', uav_p, sp, vp, dp);
        M = compute_metrics_6dof_vision(r, sp, uav_p);

        rows = [rows; {alpha, beta, M.mean_tracking_error, M.rms_tracking_error, ...
            M.max_tracking_error, M.min_surface_distance, M.safety_violation_count, M.control_effort}]; %#ok<AGROW>

        fprintf('alpha=%.2f beta=%.2f | mean=%.3f rms=%.3f max=%.3f minDist=%.3f violations=%d effort=%.2f\n', ...
            alpha, beta, M.mean_tracking_error, M.rms_tracking_error, M.max_tracking_error, ...
            M.min_surface_distance, M.safety_violation_count, M.control_effort);
    end
end

tbl = cell2table(rows, 'VariableNames', { ...
    'dc_alpha', 'dc_beta', 'mean_error_m', 'rms_error_m', 'max_error_m', ...
    'min_surface_distance_m', 'safety_violations', 'control_effort'});

out_file = fullfile(repo_root, 'results', 'distcomp_pid_param_sweep.csv');
writetable(tbl, out_file);
fprintf('Sweep results saved: %s\n', out_file);
