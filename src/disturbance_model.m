% DISTURBANCE_MODEL.M
% Compute the disturbance acceleration d = [ax; ay; az] acting on the UAV.
%
% INPUT:
%   state   - 6x1 UAV state vector [px; py; pz; vx; vy; vz]
%   sp      - simulation parameters structure
%   t       - current simulation time (s)
%   scenario - scenario config struct (sp.scenario_A, _B, or _C)
%   gust_state - 3x1 persistent gust filter state (updated in place)
%
% OUTPUT:
%   d          - 3x1 disturbance acceleration vector [ax; ay; az] (m/s^2)
%   gust_state - updated gust filter state for next call
%
% Three disturbance components:
%   1. Constant sea wind (steady off-shore breeze)
%   2. Random gust (colored noise, 1st-order low-pass filtered)
%   3. Near-structure aerodynamic effect (radial suction + tangential vortex)

function [d, gust_state] = disturbance_model(state, sp, t, scenario, gust_state)
    d = zeros(3, 1);

    % ---- Component 1: Constant sea wind ----
    if scenario.wind
        d = d + sp.wind_const;
    end

    % ---- Component 2: Random gust (colored noise) ----
    if scenario.gust
        w = randn(3, 1) / sqrt(sp.dt);
        gust_state = gust_state + sp.dt * (-gust_state / sp.gust_tau + sp.gust_sigma * w);
        d = d + gust_state;
    end

    % ---- Component 3: Near-structure aerodynamic effect ----
    if scenario.near_wall
        px = state(1);
        py = state(2);
        r_xy = sqrt(px^2 + py^2);
        if r_xy < 1e-6
            r_xy = 1e-6;
        end
        surface_distance = r_xy - sp.R;
        radial_dir = [px; py; 0] / r_xy;
        tangential_dir = [-py; px; 0] / r_xy;
        effect_gain = sp.k_wall * exp(-max(surface_distance, 0) / sp.lambda_wall);
        d_radial = -effect_gain * radial_dir;
        d_vortex = sp.vortex_gain * effect_gain * sin(2 * pi * sp.vortex_freq * t) * tangential_dir;
        d = d + d_radial + d_vortex;
    end
end
