% MAIN_6DOF_VISION.M
% 6-DOF UAV Near-Structure Inspection with Vision & Autonomous Re-Inspection
%
% One-click entry point for the upgraded simulation:
%   - 6-DOF quadrotor dynamics with attitude, thrust, torque constraints
%   - Cascade controller vs Disturbance Compensation controller
%   - Vision-based surface inspection (geometric-probabilistic proxy model)
%   - Autonomous re-inspection decision and path generation
%
% Platform: MATLAB (tested on R2020b+)
% Toolbox dependencies: none
%
% Usage:
%   >> main_6dof_vision

clear; clc; close all;

fprintf('=============================================================\n');
fprintf(' 6-DOF UAV Inspection with Vision & Autonomous Re-Inspection\n');
fprintf('=============================================================\n\n');

% Add paths
addpath(fullfile(pwd, 'config'));
addpath(fullfile(pwd, 'src'));

% Ensure results directory
if ~exist(fullfile(pwd, 'results'), 'dir')
    mkdir(fullfile(pwd, 'results'));
end

%% Load parameters
fprintf('[Init] Loading 6-DOF UAV parameters...\n');
uav_p = uav_m350_params();

fprintf('[Init] Loading simulation parameters...\n');
sp = sim_params();

fprintf('[Init] Loading vision parameters...\n');
vp = vision_params();

fprintf('[Init] Loading decision parameters...\n');
dp = decision_params();

%% Run 6-DOF simulations (Scenario C: full disturbance)
scenario = 'C';
do_vision_flag = true;

fprintf('\n=============================================================\n');
fprintf(' Experiment 1: 6DOF Cascade Controller (Scenario C)\n');
fprintf('=============================================================\n');
r_cascade = simulate_uav_6dof_vision('Cascade', do_vision_flag, scenario, uav_p, sp, vp, dp);

fprintf('\n=============================================================\n');
fprintf(' Experiment 2: 6DOF DistComp Controller (Scenario C)\n');
fprintf('=============================================================\n');
r_distcomp = simulate_uav_6dof_vision('DistComp', do_vision_flag, scenario, uav_p, sp, vp, dp);

%% Compute metrics
fprintf('\n\n[Metrics] Computing 6-DOF performance metrics...\n');
M_cascade  = compute_metrics_6dof_vision(r_cascade, sp, uav_p);
M_distcomp = compute_metrics_6dof_vision(r_distcomp, sp, uav_p);

% Print control metrics comparison
fprintf('\n--- Control Metrics ---\n');
fprintf('%-20s %15s %15s\n', 'Metric', 'Cascade', 'DistComp');
fprintf('%s\n', repmat('-', 1, 52));
fprintf('%-20s %15.3f %15.3f\n', 'Mean Track Err (m)', M_cascade.mean_tracking_error, M_distcomp.mean_tracking_error);
fprintf('%-20s %15.3f %15.3f\n', 'Max Track Err (m)', M_cascade.max_tracking_error, M_distcomp.max_tracking_error);
fprintf('%-20s %15.3f %15.3f\n', 'RMS Track Err (m)', M_cascade.rms_tracking_error, M_distcomp.rms_tracking_error);
fprintf('%-20s %15.3f %15.3f\n', 'Min Surf Dist (m)', M_cascade.min_surface_distance, M_distcomp.min_surface_distance);
fprintf('%-20s %15d %15d\n', 'Safety Violations', M_cascade.safety_violation_count, M_distcomp.safety_violation_count);
fprintf('%-20s %15.1f %15.1f\n', 'Ctrl Effort', M_cascade.control_effort, M_distcomp.control_effort);
fprintf('%-20s %15.1f %15.1f\n', 'Max Roll (deg)', M_cascade.max_roll_deg, M_distcomp.max_roll_deg);
fprintf('%-20s %15.1f %15.1f\n', 'Max Pitch (deg)', M_cascade.max_pitch_deg, M_distcomp.max_pitch_deg);
fprintf('%-20s %15d %15d\n', 'Thrust Sat Count', M_cascade.thrust_saturation_count, M_distcomp.thrust_saturation_count);
fprintf('%-20s %15d %15d\n', 'Unstable?', M_cascade.has_instability, M_distcomp.has_instability);

% Print vision metrics
if ~isempty(r_distcomp.surface_grid_before)
    fprintf('\n--- Vision & Decision Metrics ---\n');
    fprintf('%-25s %15s %15s\n', 'Metric', 'Cascade', 'DistComp');
    fprintf('%s\n', repmat('-', 1, 57));
    fprintf('%-25s %15.1f %15.1f\n', 'Coverage (%)', M_cascade.coverage_before*100, M_distcomp.coverage_before*100);
    fprintf('%-25s %15.1f %15.1f\n', 'Mean Quality', M_cascade.mean_quality, M_distcomp.mean_quality);
    fprintf('%-25s %15.1f %15.1f\n', 'Recall Before (%)', M_cascade.defect_recall_before*100, M_distcomp.defect_recall_before*100);
    fprintf('%-25s %15.1f %15.1f\n', 'Recall After (%)', M_cascade.defect_recall_after*100, M_distcomp.defect_recall_after*100);
    fprintf('%-25s %15.1f %15.1f\n', 'Recall Improvement', M_cascade.recall_improvement*100, M_distcomp.recall_improvement*100);
    fprintf('%-25s %15d %15d\n', 'Missed Before', M_cascade.missed_defect_count_before, M_distcomp.missed_defect_count_before);
    fprintf('%-25s %15d %15d\n', 'Missed After', M_cascade.missed_defect_count_after, M_distcomp.missed_defect_count_after);
    fprintf('%-25s %15d %15d\n', 'FP Before', M_cascade.false_positive_count_before, M_distcomp.false_positive_count_before);
    fprintf('%-25s %15d %15d\n', 'FP After', M_cascade.false_positive_count_after, M_distcomp.false_positive_count_after);
    fprintf('%-25s %15d %15d\n', 'Revisit WPs', M_cascade.n_revisit_waypoints, M_distcomp.n_revisit_waypoints);
    fprintf('%-25s %15d %15d\n', 'Total Defects', M_cascade.n_total_defects, M_distcomp.n_total_defects);
end

%% Generate plots
fprintf('\n[Plot] Generating 6-DOF + Vision result figures...\n');
plot_results_6dof_vision(r_cascade, r_distcomp, M_cascade, M_distcomp, sp, vp);

%% Done
fprintf('\n=============================================================\n');
fprintf(' 6-DOF + Vision simulation complete.\n');
fprintf(' Results saved in: %s\n', fullfile(pwd, 'results'));
fprintf('=============================================================\n');
