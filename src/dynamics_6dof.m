% DYNAMICS_6DOF.M
% 6-DOF quadrotor dynamics update (one time step).
%
% State vector (12x1):
%   x = [px; py; pz; vx; vy; vz; phi; theta; psi; p; q; r]
% where:
%   px,py,pz  - world-frame position (m)
%   vx,vy,vz  - world-frame velocity (m/s)
%   phi,theta,psi - ZYX Euler angles (rad)
%   p,q,r     - body-frame angular velocity (rad/s)
%
% Control input (4x1):
%   u = [T; tau_phi; tau_theta; tau_psi]
% where:
%   T         - total thrust (N), along body z-axis
%   tau_*     - control torques in body frame (N*m)
%
% Disturbance:
%   d_trans   - 3x1 translational disturbance acceleration (m/s^2)
%   tau_dist  - 3x1 disturbance torque (N*m)
%
% INPUT:
%   x        - 12x1 current state
%   u        - 4x1 control input (already saturated)
%   d_trans  - 3x1 translational disturbance
%   tau_dist - 3x1 disturbance torque
%   uav_p    - UAV parameters structure
%   dt       - time step (s)
%
% OUTPUT:
%   x_next   - 12x1 next state

function x_next = dynamics_6dof(x, u, d_trans, tau_dist, uav_p, dt)
    % Extract state
    pos   = x(1:3);
    vel   = x(4:6);
    phi   = x(7);
    theta = x(8);
    psi   = x(9);
    omega = x(10:12);   % [p; q; r]

    T       = u(1);
    tau_ctrl = u(2:4);

    % Rotation matrix (body -> world)
    R = euler_to_rotm_zyx(phi, theta, psi);

    % ---- Translational dynamics ----
    % v_dot = (1/m)*R*[0;0;T] + [0;0;-g] + d_trans
    thrust_world = R * [0; 0; T];
    acc = thrust_world / uav_p.m + [0; 0; -uav_p.g] + d_trans;
    vel_next = vel + acc * dt;
    pos_next = pos + vel * dt;

    % ---- Rotational dynamics ----
    % Euler angle rates
    W = euler_rates_matrix(phi, theta);
    eta_dot = W * omega;
    eta_next = [phi; theta; psi] + eta_dot * dt;

    % Body angular acceleration
    % omega_dot = I_inv * (tau_ctrl + tau_dist - cross(omega, I*omega))
    gyro = cross(omega, uav_p.I * omega);
    omega_dot = uav_p.I_inv * (tau_ctrl + tau_dist - gyro);
    omega_next = omega + omega_dot * dt;

    % Assemble next state
    x_next = [pos_next; vel_next; eta_next; omega_next];

    % Check for numerical issues
    if any(isnan(x_next)) || any(isinf(x_next))
        error('dynamics_6dof: Numerical instability detected (NaN/Inf in state). dt=%.4f', dt);
    end
end
