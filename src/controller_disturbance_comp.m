% CONTROLLER_DISTURBANCE_COMP.M
% Disturbance Compensation Controller with disturbance observer.
%
% This is the proposed algorithm — the core innovation of the project.
%
% INPUT:
%   state    - 6x1 current UAV state [px; py; pz; vx; vy; vz]
%   ref_pos  - 3x1 reference position
%   ref_vel  - 3x1 reference velocity
%   ref_acc  - 3x1 reference acceleration (feedforward)
%   sp       - simulation parameters structure
%   d_hat    - 3x1 previous disturbance estimate (persistent)
%   u_prev   - 3x1 previous control input
%   v_prev   - 3x1 previous velocity
%
% OUTPUT:
%   u     - 3x1 control acceleration [ax; ay; az] (m/s^2)
%   d_hat - updated disturbance estimate
%
% Algorithm:
%   1. Observed acceleration error from dynamics:
%      a_actual = (v(k) - v(k-1)) / dt
%      a_predicted = u(k-1)
%      a_error = a_actual - a_predicted  (this is the disturbance proxy)
%   2. Update disturbance observer with exponential smoothing:
%      d_hat(k) = alpha * d_hat(k-1) + (1 - alpha) * a_error
%   3. Apply compensation to nominal LQR controller:
%      u = u_lqr - beta * d_hat

function [u, d_hat] = controller_disturbance_comp(state, ref_pos, ref_vel, ref_acc, sp, d_hat, u_prev, v_prev)
    % Step 1: Nominal LQR control (as baseline)
    u_lqr = controller_lqr(state, ref_pos, ref_vel, ref_acc, sp);

    % Step 2: Disturbance observer update
    % Observed actual acceleration from velocity change
    a_actual = (state(4:6) - v_prev) / sp.dt;

    % Predicted acceleration (previous control, since dynamics are a = u + d)
    a_predicted = u_prev;

    % Acceleration error = estimated disturbance
    a_error = a_actual - a_predicted;

    % Exponential smoothing update of disturbance estimate
    d_hat = sp.dc_alpha * d_hat + (1 - sp.dc_alpha) * a_error;

    % Step 3: Apply compensation
    u = u_lqr - sp.dc_beta * d_hat;
end
