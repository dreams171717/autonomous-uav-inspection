% GENERATE_INSPECTION_PATH.M
% Generate the reference inspection trajectory for UAV orbit around a cylinder.
%
% INPUT:
%   sp - simulation parameters structure (from sim_params.m)
%
% OUTPUT:
%   ref - structure with fields:
%       .t     : 1xN time vector (s)
%       .pos   : 3xN reference position [px; py; pz] (m)
%       .vel   : 3xN reference velocity [vx; vy; vz] (m/s)
%       .acc   : 3xN reference acceleration [ax; ay; az] (m/s^2)
%       .N     : number of time steps
%
% Trajectory: cylindrical spiral orbit at (R + d_safe) from structure axis.
%   px(t) = r * cos(omega * t)
%   py(t) = r * sin(omega * t)
%   pz(t) = z_start + vz_spiral * t

function ref = generate_inspection_path(sp)
    dt = sp.dt;
    T  = sp.T_total;
    N  = floor(T / dt) + 1;

    r     = sp.traj_radius;
    omega = sp.omega;
    vz    = sp.vz_spiral;
    z0    = sp.z_start;

    % Time vector
    t = linspace(0, T, N);

    % Position
    px = r * cos(omega * t);
    py = r * sin(omega * t);
    pz = z0 + vz * t;

    % Velocity (analytical derivative)
    vx = -r * omega * sin(omega * t);
    vy =  r * omega * cos(omega * t);
    vz_vec = vz * ones(1, N);

    % Acceleration (analytical derivative, centripetal only)
    ax = -r * omega^2 * cos(omega * t);
    ay = -r * omega^2 * sin(omega * t);
    az = zeros(1, N);

    % Package output
    ref.t   = t;
    ref.pos = [px; py; pz];
    ref.vel = [vx; vy; vz_vec];
    ref.acc = [ax; ay; az];
    ref.N   = N;
end
