% SIM_PARAMS.M
% Simulation parameters: trajectory, disturbance, controller gains, scenario config.
%
% Called by: main.m, simulate_uav.m, all controller_*.m, disturbance_model.m
% Output: structure sp with all simulation configuration

function sp = sim_params()
    %% Time
    sp.dt       = 0.02;            % s, simulation time step (50 Hz)
    sp.T_total  = 60;              % s, total simulation duration

    %% Structure geometry
    sp.R        = 8.0;             % m, cylinder radius (bridge pier / ship hull)
    sp.H        = 30.0;            % m, cylinder height
    sp.d_safe   = 5.0;             % m, minimum allowed distance from surface
    sp.d_inspect = 5.5;            % m, reference standoff distance for inspection

    %% Inspection trajectory (spiral)
    sp.traj_radius  = sp.R + sp.d_inspect;  % m, orbit radius = 13.5 m
    sp.omega        = 0.30;              % rad/s, base angular rate (~21 s per revolution)
    sp.omega_smooth_start = 0.62;        % fraction of mission time where smooth slowdown begins
    sp.omega_tail_scale = 0.82;          % final omega = omega * scale in late mission
    sp.vz_spiral    = 0.20;              % m/s, vertical climb rate
    sp.z_start      = 5.0;               % m, starting height above ground

    %% Disturbance parameters
    % Constant sea wind (acceleration equivalent, m/s^2)
    sp.wind_const   = [0.25; 0.15; 0.05];

    % Random gust parameters
    sp.gust_sigma   = 0.40;         % m/s^2, gust intensity std
    sp.gust_tau     = 1.5;          % s, gust correlation time (colored noise)

    % Near-structure aerodynamic effect
    sp.k_wall       = 1.8;          % m/s^2, max disturbance gain at surface
    sp.lambda_wall  = 3.0;          % m, decay length constant
    sp.vortex_freq  = 0.6;          % Hz, vortex shedding frequency
    sp.vortex_gain  = 0.15;         % tangential-to-radial ratio

    %% Controller gains
    % PID gains (per-axis, identical for x/y/z)
    sp.Kp           = 2.5;          % position error gain
    sp.Kd           = 1.8;          % velocity error gain
    sp.Ki           = 0.02;         % integral gain
    sp.int_limit    = 0.4;          % m*s, per-axis integral anti-windup limit
    sp.int_leak     = 0.995;        % integral leakage factor for slow bias rejection

    % Directional gain shaping for cylindrical inspection. Radial error is
    % weighted most heavily because standoff distance directly affects safety
    % and image scale.
    sp.radial_kp_scale     = 1.30;
    sp.tangential_kp_scale = 0.92;
    sp.vertical_kp_scale   = 1.00;
    sp.radial_kd_scale     = 1.18;
    sp.tangential_kd_scale = 0.95;
    sp.vertical_kd_scale   = 1.00;
    sp.radial_ki_scale     = 1.15;
    sp.tangential_ki_scale = 0.85;
    sp.vertical_ki_scale   = 1.00;

    % LQR cost weights
    sp.lqr_Q_pos    = 8.0;          % position error weight
    sp.lqr_Q_vel    = 1.5;          % velocity error weight
    sp.lqr_R        = 1.0;          % control effort weight

    % Disturbance compensation
    sp.dc_alpha     = 0.88;         % disturbance observer smoothing factor
    sp.dc_beta      = 0.60;         % compensation gain (< 1 avoids over-compensation)
    sp.dc_beta_min  = 0.45;         % adaptive compensation lower bound
    sp.dc_beta_max  = 0.75;         % adaptive compensation upper bound
    sp.dc_beta_error_gain = 0.10;   % stronger compensation when tracking error grows
    sp.dc_beta_dist_gain  = 0.06;   % stronger compensation when estimated disturbance grows
    sp.dc_error_scale = 1.0;        % m, error scale for adaptive beta
    sp.dc_dist_scale  = 0.8;        % m/s^2, disturbance scale for adaptive beta

    %% Scenario definitions
    % Scenario A: no disturbance
    sp.scenario_A.wind       = false;
    sp.scenario_A.gust       = false;
    sp.scenario_A.near_wall  = false;

    % Scenario B: sea wind + gusts
    sp.scenario_B.wind       = true;
    sp.scenario_B.gust       = true;
    sp.scenario_B.near_wall  = false;

    % Scenario C: sea wind + gusts + near-structure effect
    sp.scenario_C.wind       = true;
    sp.scenario_C.gust       = true;
    sp.scenario_C.near_wall  = true;
end
