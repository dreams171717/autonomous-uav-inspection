% DISTURBANCE_MODEL_6DOF.M
% Compute translational and rotational disturbances for 6-DOF UAV near structure.
%
% INPUT:
%   state     - 12x1 UAV state
%   sp        - simulation parameters (from sim_params.m)
%   t         - current time (s)
%   scenario  - scenario config struct
%   gust_state - 3x1 persistent gust filter state
%   uav_p     - UAV parameters
%
% OUTPUT:
%   d_trans  - 3x1 translational disturbance acceleration (m/s^2)
%   tau_dist - 3x1 disturbance torque (N*m)
%   info     - structure with disturbance component breakdown
%   gust_state - updated gust state

function [d_trans, tau_dist, info, gust_state] = disturbance_model_6dof(state, sp, t, scenario, gust_state, uav_p)
    d_trans = zeros(3, 1);
    tau_dist = zeros(3, 1);
    info = struct();

    vel = state(4:6);
    px = state(1);
    py = state(2);

    % ---- 1. Constant sea wind ----
    if scenario.wind
        info.wind = sp.wind_const;
        d_trans = d_trans + sp.wind_const;
    else
        info.wind = zeros(3,1);
    end

    % ---- 2. Random gust (colored noise) ----
    if scenario.gust
        w = randn(3, 1) / sqrt(sp.dt);
        gust_state = gust_state + sp.dt * (-gust_state / sp.gust_tau + sp.gust_sigma * w);
        info.gust = gust_state;
        d_trans = d_trans + gust_state;
    else
        info.gust = zeros(3,1);
    end

    % ---- 3. Aerodynamic drag (proportional to relative velocity) ----
    Cd_v = 0.05;  % drag coefficient
    d_drag = -Cd_v * vel;
    info.drag = d_drag;
    d_trans = d_trans + d_drag;

    % ---- 4. Near-structure aerodynamic effects ----
    info.effect_gain = 0;
    info.near_wall = zeros(3,1);
    info.vortex = zeros(3,1);
    info.surface_distance = inf;

    if scenario.near_wall
        r_xy = sqrt(px^2 + py^2);
        if r_xy < 1e-6
            r_xy = 1e-6;
        end
        surface_distance = r_xy - sp.R;
        info.surface_distance = surface_distance;

        radial_dir = [px; py; 0] / r_xy;
        tangential_dir = [-py; px; 0] / r_xy;

        effect_gain = sp.k_wall * exp(-max(surface_distance, 0) / sp.lambda_wall);
        info.effect_gain = effect_gain;

        % Radial suction
        d_radial = -effect_gain * radial_dir;
        info.near_wall = d_radial;

        % Tangential vortex
        d_vortex = sp.vortex_gain * effect_gain * sin(2 * pi * sp.vortex_freq * t) * tangential_dir;
        info.vortex = d_vortex;

        d_trans = d_trans + d_radial + d_vortex;

        % Rotational disturbance from near-wall turbulence
        k_tau = 0.3;  % torque coupling coefficient
        tau_dist = k_tau * effect_gain * [ ...
            sin(2 * pi * sp.vortex_freq * t);
            cos(2 * pi * sp.vortex_freq * t);
            0.3 * sin(2 * pi * sp.vortex_freq * t + pi/4)];
    end
end
