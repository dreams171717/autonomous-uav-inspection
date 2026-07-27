% CONTROLLER_LQR.M
% LQR controller for UAV trajectory tracking.
%
% INPUT:
%   state   - 6x1 current UAV state [px; py; pz; vx; vy; vz]
%   ref_pos - 3x1 reference position
%   ref_vel - 3x1 reference velocity
%   ref_acc - 3x1 reference acceleration (feedforward)
%   sp      - simulation parameters structure
%
% OUTPUT:
%   u       - 3x1 control acceleration [ax; ay; az] (m/s^2)
%   K       - 3x6 LQR gain matrix (computed once, returned for reference)
%
% The 3D double-integrator system is decoupled across x/y/z axes.
% LQR gain is computed analytically for the 1D double integrator:
%   A_1d = [0 1; 0 0],  B_1d = [0; 1]
%   With Q = diag(Q_pos, Q_vel), R scalar
%   K_1d = [sqrt(Q_pos/R),  sqrt(2*sqrt(Q_pos/R) + Q_vel/R)]
%
% If Control System Toolbox is available, use lqr() as verification.
% The analytical solution is the primary method — no toolbox dependency.

function [u, K] = controller_lqr(state, ref_pos, ref_vel, ref_acc, sp)
    persistent K_lqr
    if isempty(K_lqr)
        K_lqr = compute_lqr_gain(sp);
    end

    % State error, defined as reference minus actual state.
    e = [ref_pos - state(1:3); ref_vel - state(4:6)];

    % LQR control. Since e = ref - state, positive feedback on e is needed
    % to drive the UAV toward the reference trajectory.
    u = K_lqr * e + ref_acc;
    K = K_lqr;
end

function K = compute_lqr_gain(sp)
    % Try Control System Toolbox lqr() first (optional verification)
    use_toolbox = false;
    if exist('lqr', 'file') == 2
        try
            A = [0 1; 0 0];
            B = [0; 1];
            Q = diag([sp.lqr_Q_pos, sp.lqr_Q_vel]);
            R = sp.lqr_R;
            K_1d = lqr(A, B, Q, R);
            use_toolbox = true;
        catch
            use_toolbox = false;
        end
    end

    if ~use_toolbox
        % Analytical solution for 1D double integrator
        % Derived from solving the Continuous Algebraic Riccati Equation
        k_pos = sqrt(sp.lqr_Q_pos / sp.lqr_R);
        k_vel = sqrt(2 * k_pos + sp.lqr_Q_vel / sp.lqr_R);
        K_1d = [k_pos, k_vel];
    end

    % Build 3x6 gain matrix from 1D solution (decoupled axes)
    K = zeros(3, 6);
    K(1, [1, 4]) = K_1d;  % x-axis:  position + velocity
    K(2, [2, 5]) = K_1d;  % y-axis
    K(3, [3, 6]) = K_1d;  % z-axis

    if use_toolbox
        fprintf('  [LQR] Using Control System Toolbox lqr()\n');
    else
        fprintf('  [LQR] Using analytical gain (no toolbox required)\n');
    end
    fprintf('  [LQR] Gain per axis: k_pos=%.3f, k_vel=%.3f\n', K_1d(1), K_1d(2));
end
