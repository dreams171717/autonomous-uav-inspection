% CONTROLLER_PID.M
% PID controller for UAV trajectory tracking.
%
% INPUT:
%   state          - 6x1 current UAV state [px; py; pz; vx; vy; vz]
%   ref_pos        - 3x1 reference position [px_ref; py_ref; pz_ref]
%   ref_vel        - 3x1 reference velocity [vx_ref; vy_ref; vz_ref]
%   ref_acc        - 3x1 reference acceleration (feedforward)
%   sp             - simulation parameters structure
%   integral_error - 3x1 accumulated position integral error
%
% OUTPUT:
%   u              - 3x1 control acceleration [ax; ay; az] (m/s^2)
%   integral_error - updated integral error for next call

function [u, integral_error] = controller_pid(state, ref_pos, ref_vel, ref_acc, sp, integral_error)
    % Position and velocity error
    e_pos = ref_pos - state(1:3);
    e_vel = ref_vel - state(4:6);

    % Update integral error
    integral_error = integral_error + e_pos * sp.dt;

    % PID control law: u = Kp*e_pos + Kd*e_vel + Ki*integral + feedforward
    u = sp.Kp * e_pos + sp.Kd * e_vel + sp.Ki * integral_error + ref_acc;
end
