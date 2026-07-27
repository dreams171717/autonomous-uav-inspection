% CONTROLLER_6DOF_CASCADE.M
% Cascade position + attitude controller for 6-DOF quadrotor.
%
% Outer loop: position PID -> desired acceleration -> thrust + desired attitude
% Inner loop: attitude PD -> control torques
%
% INPUT:
%   state   - 12x1 UAV state [pos; vel; phi; theta; psi; p; q; r]
%   p_ref   - 3x1 reference position
%   v_ref   - 3x1 reference velocity
%   a_ref   - 3x1 reference acceleration (feedforward)
%   psi_ref - scalar reference yaw angle (rad)
%   d_hat   - 3x1 estimated disturbance (for compensation, optional)
%   int_e   - 3x1 accumulated position error integral
%   sp      - simulation parameters
%   uav_p   - UAV parameters
%
% OUTPUT:
%   u       - 4x1 control [T; tau_phi; tau_theta; tau_psi]
%   int_e   - updated position error integral
%   dbg     - debug structure with intermediate values

function [u, int_e, dbg] = controller_6dof_cascade(state, p_ref, v_ref, a_ref, psi_ref, d_hat, int_e, sp, uav_p)
    % ---- Extract state ----
    pos   = state(1:3);
    vel   = state(4:6);
    phi   = state(7);
    theta = state(8);
    psi   = state(9);
    omega = state(10:12);

    % ---- Outer loop: position control ----
    Kp_pos = sp.Kp;
    Kd_pos = sp.Kd;
    Ki_pos = sp.Ki;
    e_p = p_ref - pos;
    e_v = v_ref - vel;
    e_i = int_e;

    % Integral term with leakage and anti-windup. The leakage prevents the
    % integrator from holding stale bias when the UAV moves around the column.
    if nargin < 7 || isempty(int_e)
        int_e = zeros(3, 1);
    end
    int_leak = getfield_default(sp, 'int_leak', 1.0);
    int_limit = getfield_default(sp, 'int_limit', 2.5);
    int_e = int_leak * int_e + e_p * sp.dt;
    int_e = max(-int_limit, min(int_limit, int_e));
    e_i = int_e;

    p_term = Kp_pos * weight_cylindrical_error(e_p, p_ref, ...
        getfield_default(sp, 'radial_kp_scale', 1.0), ...
        getfield_default(sp, 'tangential_kp_scale', 1.0), ...
        getfield_default(sp, 'vertical_kp_scale', 1.0));
    d_term = Kd_pos * weight_cylindrical_error(e_v, p_ref, ...
        getfield_default(sp, 'radial_kd_scale', 1.0), ...
        getfield_default(sp, 'tangential_kd_scale', 1.0), ...
        getfield_default(sp, 'vertical_kd_scale', 1.0));
    i_term = Ki_pos * weight_cylindrical_error(e_i, p_ref, ...
        getfield_default(sp, 'radial_ki_scale', 1.0), ...
        getfield_default(sp, 'tangential_ki_scale', 1.0), ...
        getfield_default(sp, 'vertical_ki_scale', 1.0));

    % Desired acceleration with disturbance compensation if available
    if isempty(d_hat)
        beta_eff = 0;
        a_cmd = a_ref + p_term + d_term + i_term;
    else
        beta_eff = adaptive_disturbance_beta(e_p, d_hat, sp);
        a_cmd = a_ref + p_term + d_term + i_term - beta_eff * d_hat;
    end

    % Clamp acceleration
    a_norm = norm(a_cmd);
    if a_norm > uav_p.max_acc
        a_cmd = a_cmd * (uav_p.max_acc / a_norm);
    end

    % ---- Convert desired acceleration to thrust and attitude ----
    % Desired force vector in world frame
    F_des = uav_p.m * (a_cmd + [0; 0; uav_p.g]);
    F_norm = norm(F_des);

    % Current body z-axis in world frame
    R_current = euler_to_rotm_zyx(phi, theta, psi);
    body_z = R_current(:, 3);

    % Thrust = projection of F_des onto body z-axis
    T_cmd = dot(F_des, body_z);
    T_cmd = max(uav_p.T_min, T_cmd);

    % Desired body z-axis direction
    if F_norm > 1e-6
        z_des = F_des / F_norm;
    else
        z_des = [0; 0; 1];
    end

    % Desired roll and pitch from desired thrust direction and yaw
    cp = cos(psi_ref);
    sp_si = sin(psi_ref);

    % phi_ref = asin(z_des_x*sin(psi) - z_des_y*cos(psi)), clamped
    phi_arg = z_des(1)*sp_si - z_des(2)*cp;
    phi_arg = max(-1.0, min(1.0, phi_arg));
    phi_ref = asin(phi_arg);

    % theta_ref = atan2(z_des_x*cos(psi) + z_des_y*sin(psi), z_des_z)
    theta_ref = atan2(z_des(1)*cp + z_des(2)*sp_si, z_des(3));

    % Clamp attitude references
    phi_ref   = max(-uav_p.max_tilt_rad, min(uav_p.max_tilt_rad, phi_ref));
    theta_ref = max(-uav_p.max_tilt_rad, min(uav_p.max_tilt_rad, theta_ref));

    % ---- Inner loop: attitude control ----
    Kp_att = 15.0;   % attitude proportional gain
    Kd_att = 8.0;    % attitude derivative gain

    eta_ref = [phi_ref; theta_ref; psi_ref];
    eta     = [phi; theta; psi];
    e_eta   = eta_ref - eta;
    e_eta(3) = wrap_angle_pi(psi_ref - psi);
    e_omega = [0; 0; 0] - omega;  % omega_ref = 0 for hover-like maneuvers

    tau = Kp_att * e_eta + Kd_att * e_omega;

    % ---- Package output ----
    u = [T_cmd; tau];

    dbg.phi_ref   = phi_ref;
    dbg.theta_ref = theta_ref;
    dbg.a_cmd     = a_cmd;
    dbg.F_des     = F_des;
    dbg.int_e     = int_e;
    dbg.beta_eff  = beta_eff;
    dbg.e_radial  = dot(e_p, radial_basis(p_ref));
end

function a = wrap_angle_pi(a)
    a = atan2(sin(a), cos(a));
end

function value = getfield_default(s, field_name, default_value)
    if isfield(s, field_name)
        value = s.(field_name);
    else
        value = default_value;
    end
end

function v_w = weight_cylindrical_error(v, p_ref, radial_scale, tangential_scale, vertical_scale)
    e_r = radial_basis(p_ref);
    e_t = [-e_r(2); e_r(1); 0];
    e_z = [0; 0; 1];
    v_w = radial_scale * dot(v, e_r) * e_r + ...
          tangential_scale * dot(v, e_t) * e_t + ...
          vertical_scale * dot(v, e_z) * e_z;
end

function e_r = radial_basis(p_ref)
    xy = p_ref(1:2);
    r = norm(xy);
    if r < 1e-6
        e_r = [1; 0; 0];
    else
        e_r = [xy(1) / r; xy(2) / r; 0];
    end
end

function beta_eff = adaptive_disturbance_beta(e_p, d_hat, sp)
    beta_base = getfield_default(sp, 'dc_beta', 0.0);
    beta_min = getfield_default(sp, 'dc_beta_min', beta_base);
    beta_max = getfield_default(sp, 'dc_beta_max', beta_base);
    err_gain = getfield_default(sp, 'dc_beta_error_gain', 0.0);
    dist_gain = getfield_default(sp, 'dc_beta_dist_gain', 0.0);
    err_scale = max(getfield_default(sp, 'dc_error_scale', 1.0), eps);
    dist_scale = max(getfield_default(sp, 'dc_dist_scale', 1.0), eps);

    beta_eff = beta_base ...
        + err_gain * tanh(norm(e_p) / err_scale) ...
        + dist_gain * tanh(norm(d_hat) / dist_scale);
    beta_eff = max(beta_min, min(beta_max, beta_eff));
end
