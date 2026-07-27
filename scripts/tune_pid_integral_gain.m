% Sweep the 6-DOF outer-loop integral gain without vision to find a stable
% PID setting. This validates control performance before running the full
% vision/re-inspection simulation.

clear; clc; close all;

repo_root = fileparts(fileparts(mfilename('fullpath')));
cd(repo_root);
addpath(fullfile(repo_root, 'config'));
addpath(fullfile(repo_root, 'src'));

uav_p = uav_m350_params();
sp0 = sim_params();
vp = vision_params();
dp = decision_params();

ki_values = [0, 0.005, 0.01, 0.02, 0.03, 0.05, 0.08, 0.10];
int_limits = [0.4, 0.6, 0.8, 1.0];

rows = [];
for lim = int_limits
    for ki = ki_values
        sp = sp0;
        sp.Ki = ki;
        sp.int_limit = lim;
        sp.int_leak = 0.995;

        r_c = simulate_uav_6dof_vision('Cascade', false, 'C', uav_p, sp, vp, dp);
        r_d = simulate_uav_6dof_vision('DistComp', false, 'C', uav_p, sp, vp, dp);
        M_c = compute_metrics_6dof_vision(r_c, sp, uav_p);
        M_d = compute_metrics_6dof_vision(r_d, sp, uav_p);

        rows = [rows; {ki, lim, "Cascade", M_c.mean_tracking_error, M_c.rms_tracking_error, M_c.max_tracking_error, M_c.min_surface_distance, M_c.safety_violation_count}]; %#ok<AGROW>
        rows = [rows; {ki, lim, "DistComp", M_d.mean_tracking_error, M_d.rms_tracking_error, M_d.max_tracking_error, M_d.min_surface_distance, M_d.safety_violation_count}]; %#ok<AGROW>

        fprintf('Ki=%.3f lim=%.1f | Cascade mean=%.3f rms=%.3f max=%.3f | DistComp mean=%.3f rms=%.3f max=%.3f\n', ...
            ki, lim, M_c.mean_tracking_error, M_c.rms_tracking_error, M_c.max_tracking_error, ...
            M_d.mean_tracking_error, M_d.rms_tracking_error, M_d.max_tracking_error);
    end
end

tbl = cell2table(rows, 'VariableNames', { ...
    'Ki', 'int_limit', 'controller', 'mean_error_m', 'rms_error_m', ...
    'max_error_m', 'min_surface_distance_m', 'safety_violations'});

out_file = fullfile(repo_root, 'results', 'pid_integral_gain_sweep.csv');
writetable(tbl, out_file);
fprintf('Sweep results saved: %s\n', out_file);
