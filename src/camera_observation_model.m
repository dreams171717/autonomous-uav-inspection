% CAMERA_OBSERVATION_MODEL.M
% Determine which surface cells are visible from the UAV camera and compute
% image quality scores for each visible cell.
%
% INPUT:
%   uav_pos    - 3x1 UAV position in world frame
%   uav_att    - 3x1 UAV attitude [phi; theta; psi] (rad)
%   grid       - surface grid cell array
%   vp         - vision parameters
%   uav_vel    - 3x1 UAV velocity (for motion blur)
%
% OUTPUT:
%   visible_indices - vector of visible cell indices
%   quality_scores  - vector of quality scores for visible cells
%   debug_info      - structure with debug breakdown

function [visible_indices, quality_scores, debug_info] = camera_observation_model(uav_pos, uav_att, grid, vp, uav_vel)
    n_cells = length(grid);

    % Camera optical axis in world frame
    % Camera is mounted facing forward/downward on the UAV.
    % UAV body x-axis is forward, camera is tilted down by ~20 deg.
    % In the body frame, camera looks along [cos(tilt); 0; -sin(tilt)]
    camera_tilt = deg2rad(20);  % downward tilt
    cam_dir_body = [cos(camera_tilt); 0; -sin(camera_tilt)];

    % Rotate camera direction to world frame
    phi = uav_att(1); theta = uav_att(2); psi = uav_att(3);
    R = euler_to_rotm_zyx(phi, theta, psi);
    cam_dir_world = R * cam_dir_body;

    % Camera right and up vectors for FOV computation
    cam_right_body = [0; 1; 0];
    cam_up_body    = cross(cam_right_body, cam_dir_body);
    cam_right_body = cam_right_body / norm(cam_right_body);
    cam_up_body    = cam_up_body / norm(cam_up_body);
    cam_right_world = R * cam_right_body;
    cam_up_world    = R * cam_up_body;

    % FOV half-angles
    half_h = vp.camera_fov_h_rad / 2;
    half_v = vp.camera_fov_v_rad / 2;

    % Pre-compute velocity norm for motion blur
    v_norm = norm(uav_vel);

    visible_indices = [];
    quality_scores  = [];
    view_alignments = [];
    observation_distances = [];
    debug_info = struct('visible_indices', [], 'normal_align', [], 'distance', []);

    for idx = 1:n_cells
        cell = grid{idx};

        % Vector from camera to cell center
        to_cell = cell.center - uav_pos;
        d = norm(to_cell);

        % --- 1. Distance check ---
        if d < vp.camera_min_range || d > vp.camera_max_range
            continue;
        end

        % --- 2. Field of view check ---
        ray_dir = to_cell / d;  % unit vector

        % Project onto camera axes
        proj_forward = dot(ray_dir, cam_dir_world);
        proj_right   = dot(ray_dir, cam_right_world);
        proj_up      = dot(ray_dir, cam_up_world);

        % Angle from optical axis
        angle_h = atan2(abs(proj_right), proj_forward);
        angle_v = atan2(abs(proj_up), proj_forward);

        if angle_h > half_h || angle_v > half_v
            continue;
        end

        % --- 3. View angle quality (surface normal vs ray direction) ---
        % ray from cell to camera (viewing direction)
        view_dir = -ray_dir;
        normal_align = max(0, dot(cell.normal, view_dir));
        if normal_align < 0.05  % nearly tangent view, skip
            continue;
        end

        % --- 4. Image quality score ---
        % Distance quality
        q_dist = exp(-((d - vp.camera_optimal_distance)^2) / (2 * vp.sigma_distance^2));

        % Angle quality
        q_angle = normal_align^vp.gamma_angle;

        % Motion blur
        q_motion = exp(-vp.k_motion_blur * v_norm);

        % Salt fog attenuation
        q_fog = exp(-vp.k_salt_fog * d);

        % Combined quality
        Q = q_dist * q_angle * q_motion * q_fog;
        Q = max(0, min(1, Q));

        visible_indices(end+1) = idx;
        quality_scores(end+1)  = Q;
        view_alignments(end+1) = normal_align;
        observation_distances(end+1) = d;
    end

    debug_info.visible_indices = visible_indices;
    debug_info.normal_align = view_alignments;
    debug_info.distance = observation_distances;
end
