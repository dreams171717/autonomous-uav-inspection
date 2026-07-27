% UAV_M350_PARAMS.M
% Detailed 6-DOF quadrotor parameters for DJI Matrice 350 RTK class UAV.
%
% INPUT:  none
% OUTPUT: p - structure with all UAV physical parameters
%
% Note: DJI does not publish complete inertia, propeller aero coefficients,
% or motor parameters. This file uses publicly available dimensions and mass
% data to estimate equivalent parameters. The 6-DOF model explicitly
% considers mass, attitude, angular velocity, inertia, thrust and torque limits.

function p = uav_m350_params()
    % ---- Gravity ----
    p.g = 9.81;

    % ---- Mass ----
    p.mass_bare    = 6.5;          % kg
    p.mass_payload = 2.7;          % kg
    p.m            = 9.2;          % kg, total takeoff mass

    % ---- Body dimensions (approximate, m) ----
    p.Lx = 0.81;
    p.Ly = 0.67;
    p.Lz = 0.43;

    % ---- Inertia (cuboid approximation) ----
    p.Ixx = (1/12) * p.m * (p.Ly^2 + p.Lz^2);
    p.Iyy = (1/12) * p.m * (p.Lx^2 + p.Lz^2);
    p.Izz = (1/12) * p.m * (p.Lx^2 + p.Ly^2);
    p.I   = diag([p.Ixx, p.Iyy, p.Izz]);
    p.I_inv = inv(p.I);

    % ---- Flight envelope ----
    p.max_speed     = 15.0;
    p.max_acc       = 4.0;
    p.max_flight_time = 55 * 60;

    % ---- Attitude limits ----
    p.max_tilt_deg  = 30;
    p.max_tilt_rad  = deg2rad(p.max_tilt_deg);
    p.max_yaw_rate_deg = 120;
    p.max_yaw_rate_rad = deg2rad(p.max_yaw_rate_deg);

    % ---- Thrust limits ----
    p.T_max = 2.2 * p.m * p.g;
    p.T_min = 0;

    % ---- Torque limits ----
    p.arm_length = 0.45;
    p.tau_max_phi   = p.T_max * p.Ly / 3;
    p.tau_max_theta = p.T_max * p.Lx / 3;
    p.tau_max_psi   = p.T_max * p.arm_length / 2;

    % ---- Payload ----
    p.payload_desc = 'LiDAR (Zenmuse L2 eqv.) + RGB camera';
end
