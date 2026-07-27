% GENERATE_REINSPECTION_PATH.M
% Generate waypoints for autonomous re-inspection of selected surface cells.
%
% INPUT:
%   selected_cells - indices of cells to revisit
%   grid           - surface grid cell array
%   uav_state      - 12x1 current UAV state (starting point)
%   dp             - decision parameters
%   sp             - simulation parameters
%
% OUTPUT:
%   waypoints - structure array with fields:
%       .pos     - 3x1 waypoint position
%       .yaw     - desired yaw (facing the cell)
%       .hover_t - hover time at this waypoint (s)
%       .cell_idx - which surface cell this waypoint targets

function waypoints = generate_reinspection_path(selected_cells, grid, uav_state, dp, sp)
    n_pts = length(selected_cells);

    if n_pts == 0
        waypoints = struct('pos', {}, 'yaw', {}, 'hover_t', {}, 'cell_idx', {});
        return;
    end

    % Sort waypoints by angle to create an efficient path
    angles = zeros(n_pts, 1);
    for k = 1:n_pts
        cell = grid{selected_cells(k)};
        angles(k) = cell.theta;
    end
    [~, sort_idx] = sort(angles);
    selected_cells = selected_cells(sort_idx);

    waypoints = struct();
    for k = 1:n_pts
        idx = selected_cells(k);
        cell = grid{idx};

        % Position: stand off from surface along normal
        wp_pos = cell.center + dp.revisit_distance * cell.normal;

        % Yaw: face the cell
        wp_yaw = atan2(-cell.center(2), -cell.center(1));

        waypoints(k).pos      = wp_pos;
        waypoints(k).yaw      = wp_yaw;
        waypoints(k).hover_t  = dp.revisit_hover_time;
        waypoints(k).cell_idx = idx;
    end

    fprintf('  [RePath] Generated %d revisit waypoints\n', n_pts);
end
