% GENERATE_INSPECTION_PATH_6DOF.M
% Generate reference spiral inspection trajectory with yaw reference.
%
% INPUT:
%   sp - simulation parameters
%
% OUTPUT:
%   ref - structure with: t, pos (3xN), vel (3xN), acc (3xN), yaw (1xN), N
%
% The yaw reference points the UAV camera toward the cylinder center.

function ref = generate_inspection_path_6dof(sp)
    dt = sp.dt;
    T  = sp.T_total;
    N  = floor(T / dt) + 1;

    r     = sp.traj_radius;
    omega = sp.omega;
    vz    = sp.vz_spiral;
    z0    = sp.z_start;

    t = linspace(0, T, N);
    dt_vec = mean(diff(t));

    % Smoothly reduce angular speed in the late mission. This lowers the
    % required centripetal acceleration after wind/gust transients have had
    % time to accumulate, without introducing discontinuities in velocity.
    slow_start = getfield_default(sp, 'omega_smooth_start', 1.0) * T;
    tail_scale = getfield_default(sp, 'omega_tail_scale', 1.0);
    tau = max(0, min(1, (t - slow_start) / max(T - slow_start, eps)));
    smooth_step = 10 * tau.^3 - 15 * tau.^4 + 6 * tau.^5;
    omega_profile = omega * (1 - (1 - tail_scale) * smooth_step);
    omega_dot = gradient(omega_profile, dt_vec);

    theta = cumtrapz(t, omega_profile);

    % Position
    px = r * cos(theta);
    py = r * sin(theta);
    pz = z0 + vz * t;

    % Velocity
    vx = -r * omega_profile .* sin(theta);
    vy =  r * omega_profile .* cos(theta);
    vz_vec = vz * ones(1, N);

    % Acceleration (centripetal plus tangential slowdown term)
    ax = -r * omega_profile.^2 .* cos(theta) - r * omega_dot .* sin(theta);
    ay = -r * omega_profile.^2 .* sin(theta) + r * omega_dot .* cos(theta);
    az = zeros(1, N);

    % Yaw: camera faces the cylinder center
    % For position (px, py), the direction to center is (-px, -py)
    yaw = unwrap(atan2(-py, -px));

    % Package
    ref.t   = t;
    ref.pos = [px; py; pz];
    ref.vel = [vx; vy; vz_vec];
    ref.acc = [ax; ay; az];
    ref.yaw = yaw;
    ref.omega_profile = omega_profile;
    ref.N   = N;
end

function value = getfield_default(s, field_name, default_value)
    if isfield(s, field_name)
        value = s.(field_name);
    else
        value = default_value;
    end
end
