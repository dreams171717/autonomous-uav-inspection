% SATURATE_6DOF_CONTROL.M
% Clamp 6-DOF control inputs to UAV physical limits.
%
% INPUT:
%   u     - 4x1 control [T; tau_phi; tau_theta; tau_psi]
%   uav_p - UAV parameters structure
%
% OUTPUT:
%   u_sat - 4x1 saturated control within limits

function u_sat = saturate_6dof_control(u, uav_p)
    u_sat = u;

    % Thrust: [0, T_max]
    u_sat(1) = max(uav_p.T_min, min(uav_p.T_max, u(1)));

    % Roll torque
    u_sat(2) = max(-uav_p.tau_max_phi, min(uav_p.tau_max_phi, u(2)));

    % Pitch torque
    u_sat(3) = max(-uav_p.tau_max_theta, min(uav_p.tau_max_theta, u(3)));

    % Yaw torque
    u_sat(4) = max(-uav_p.tau_max_psi, min(uav_p.tau_max_psi, u(4)));
end
