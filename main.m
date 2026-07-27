% MAIN.M
% UAV Near-Structure Inspection — Trajectory Planning & Disturbance Compensation
%
% One-click entry point: runs all scenarios with all controllers,
% computes metrics, generates plots, and creates animation.
%
% Platform: MATLAB (tested on R2020b+)
% Toolbox dependencies: none (optional: Control System Toolbox for LQR verification)
%
% Usage:
%   >> main

clear; clc; close all;

fprintf('=============================================================\n');
fprintf(' UAV Near-Structure Inspection Simulation\n');
fprintf(' Trajectory Planning & Disturbance Compensation Control\n');
fprintf('=============================================================\n\n');

% Add source paths
addpath(fullfile(pwd, 'config'));
addpath(fullfile(pwd, 'src'));

% Ensure results directory exists
if ~exist(fullfile(pwd, 'results'), 'dir')
    mkdir(fullfile(pwd, 'results'));
end

%% Load parameters
fprintf('[Init] Loading UAV parameters...\n');
uav_p = uav_params();

fprintf('[Init] Loading simulation parameters...\n');
sp = sim_params();

%% Run all experiments
scenarios   = {'A', 'B', 'C'};
controllers = {'PID', 'LQR', 'DistComp'};

results_all = cell(length(scenarios), length(controllers));

for i = 1:length(scenarios)
    for j = 1:length(controllers)
        fprintf('\n>>> Scenario %s | Controller: %s\n', scenarios{i}, controllers{j});
        results_all{i, j} = simulate_uav(scenarios{i}, controllers{j}, uav_p, sp);
    end
end

%% Compute metrics
fprintf('\n\n[Metrics] Computing performance metrics...\n');
M = compute_metrics(results_all, sp);

% Print metrics table
fprintf('\n%-12s %-12s %10s %10s %12s %10s %12s\n', ...
    'Scenario', 'Controller', 'MeanErr(m)', 'MaxErr(m)', 'MinDist(m)', 'Viol(#)', 'CtrlEffort');
fprintf('%s\n', repmat('-', 1, 82));
for i = 1:3
    for j = 1:3
        fprintf('%-12s %-12s %10.3f %10.3f %12.3f %10d %12.1f\n', ...
            M(i,j).scenario, M(i,j).controller, ...
            M(i,j).mean_tracking_error, M(i,j).max_tracking_error, ...
            M(i,j).min_surface_distance, M(i,j).safety_violation_count, ...
            M(i,j).control_effort);
    end
end

%% Generate plots
fprintf('\n[Plot] Generating result figures...\n');
plot_results(results_all, M, sp);

%% Animate best result (DistComp in Scenario C — hardest case)
fprintf('\n[Animate] Creating 3D animation for Scenario C with DistComp controller...\n');
animate_simulation(results_all{3, 3}, sp, 4);

%% Close all figures
fprintf('\n[Animate] Closing figures...\n');
close all;

fprintf('\n=============================================================\n');
fprintf(' Simulation complete.\n');
fprintf(' Results saved in: %s\n', fullfile(pwd, 'results'));
fprintf('=============================================================\n');
