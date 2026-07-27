% SIMULATE_UAV.M
% Run a single simulation for a given scenario and controller.
%
% INPUT:
%   scenario_name   - string: 'A', 'B', or 'C'
%   controller_name - string: 'PID', 'LQR', or 'DistComp'
%   uav_p           - UAV parameters (from uav_params.m)
%   sp              - simulation parameters (from sim_params.m)
%
% OUTPUT:
%   result - structure with fields:
%       .scenario    - scenario name
%       .controller  - controller name
%       .t           - 1xN time vector
%       .state       - 6xN state trajectory [px;py;pz;vx;vy;vz]
%       .control     - 3xN control input history
%       .disturbance - 3xN disturbance history
%       .ref         - reference trajectory structure

function result = simulate_uav(scenario_name, controller_name, uav_p, sp)
    % Select scenario configuration
    switch scenario_name
        case 'A'
            scenario = sp.scenario_A;
        case 'B'
            scenario = sp.scenario_B;
        case 'C'
            scenario = sp.scenario_C;
        otherwise
            error('Unknown scenario: %s', scenario_name);
    end

    % Generate reference trajectory
    ref = generate_inspection_path(sp);
    N = ref.N;
    dt = sp.dt;

    % Initialize state: start exactly on reference
    state = zeros(6, N);
    state(:, 1) = [ref.pos(:, 1); ref.vel(:, 1)];

    % Storage
    u_hist = zeros(3, N);
    d_hist = zeros(3, N);

    % Controller persistent states
    integral_error = zeros(3, 1);
    d_hat = zeros(3, 1);
    gust_state = zeros(3, 1);

    % Main simulation loop
    for k = 1:N-1
        xk = state(:, k);

        % Compute disturbance at current state
        [dk, gust_state] = disturbance_model(xk, sp, ref.t(k), scenario, gust_state);
        d_hist(:, k) = dk;

        % Reference at this time step
        rp = ref.pos(:, k);
        rv = ref.vel(:, k);
        ra = ref.acc(:, k);

        % Compute control
        switch controller_name
            case 'PID'
                [uk, integral_error] = controller_pid(xk, rp, rv, ra, sp, integral_error);

            case 'LQR'
                uk = controller_lqr(xk, rp, rv, ra, sp);

            case 'DistComp'
                if k == 1
                    v_prev = xk(4:6);
                    u_prev = zeros(3, 1);
                else
                    v_prev = state(4:6, k-1);
                    u_prev = u_hist(:, k-1);
                end
                [uk, d_hat] = controller_disturbance_comp(xk, rp, rv, ra, sp, d_hat, u_prev, v_prev);

            otherwise
                error('Unknown controller: %s', controller_name);
        end

        % Saturate control to UAV limits
        uk = max(-uav_p.max_acc, min(uav_p.max_acc, uk));
        u_hist(:, k) = uk;

        % Dynamics update: point-mass discrete model
        state(1:3, k+1) = state(1:3, k) + state(4:6, k) * dt;
        state(4:6, k+1) = state(4:6, k) + (uk + dk) * dt;

        % Saturate velocity
        vel_norm = norm(state(4:6, k+1));
        if vel_norm > uav_p.max_speed
            state(4:6, k+1) = state(4:6, k+1) * (uav_p.max_speed / vel_norm);
        end
    end

    % Final step disturbance
    [d_final, ~] = disturbance_model(state(:, N), sp, ref.t(N), scenario, gust_state);
    d_hist(:, N) = d_final;

    % Package results
    result.scenario   = scenario_name;
    result.controller = controller_name;
    result.t          = ref.t;
    result.state      = state;
    result.control    = u_hist;
    result.disturbance = d_hist;
    result.ref        = ref;
end
