% CONTROLLER_6DOF_DISTCOMP.M
% Disturbance Compensation Controller for 6-DOF UAV.
% Wraps cascade controller with a translational disturbance observer.
%
% INPUT:
%   state   - 12x1 current UAV state
%   p_ref   - 3x1 reference position
%   v_ref   - 3x1 reference velocity
%   a_ref   - 3x1 reference acceleration
%   psi_ref - scalar reference yaw (rad)
%   d_hat   - 3x1 previous disturbance estimate
%   int_e   - 3x1 accumulated position error integral
%   u_prev  - 4x1 previous control input
%   state_prev - 12x1 previous state (for acceleration estimation)
%   sp      - simulation parameters
%   uav_p   - UAV parameters
%
% OUTPUT:
%   u       - 4x1 control [T; tau_phi; tau_theta; tau_psi]
%   d_hat   - updated 3x1 disturbance estimate
%   int_e   - updated position error integral
%   dbg     - debug structure

function [u, d_hat, int_e, dbg] = controller_6dof_distcomp(state, p_ref, v_ref, a_ref, psi_ref, d_hat, int_e, u_prev, state_prev, sp, uav_p)
    % ---- Disturbance observer update ----
    % Observed translational acceleration
    a_actual = (state(4:6) - state_prev(4:6)) / sp.dt;

    % Model-predicted acceleration based on previous control
    phi_prev   = state_prev(7);
    theta_prev = state_prev(8);
    psi_prev   = state_prev(9);
    R_prev = euler_to_rotm_zyx(phi_prev, theta_prev, psi_prev);
    T_prev = u_prev(1);
    a_model = R_prev * [0; 0; T_prev] / uav_p.m + [0; 0; -uav_p.g];

    % Acceleration error = unmodeled disturbance
    a_error = a_actual - a_model;

    % Exponential smoothing update
    d_hat = sp.dc_alpha * d_hat + (1 - sp.dc_alpha) * a_error;

    % ---- Cascade controller with compensation ----
    [u, int_e, dbg] = controller_6dof_cascade(state, p_ref, v_ref, a_ref, psi_ref, d_hat, int_e, sp, uav_p);
end
