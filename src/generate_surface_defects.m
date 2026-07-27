% GENERATE_SURFACE_DEFECTS.M
% Randomly generate crack/corrosion defects on the cylindrical surface.
% Uses fixed random seed for reproducibility.
%
% INPUT:
%   grid - surface grid cell array
%   sp   - simulation parameters
%   vp   - vision parameters
%
% OUTPUT:
%   grid          - updated grid with defects marked
%   defect_list   - structure array with defect centers and properties
%   defect_count  - number of defects generated

function [grid, defect_list, defect_count] = generate_surface_defects(grid, sp, vp)
    prev_rng = rng;
    cleanup_rng = onCleanup(@() rng(prev_rng));
    rng(1);  % fixed seed for reproducible defect layout only

    n_cells = length(grid);
    defect_count = randi([8, 12]);

    defect_list = struct();
    n_theta = vp.theta_bins;
    n_z     = vp.z_bins;

    for d = 1:defect_count
        % Random defect center
        theta_c = 2*pi * rand();
        z_c     = sp.H * rand();

        % Defect size: spans several cells
        radius_theta = randi([1, 4]);  % cells in theta direction
        radius_z     = randi([1, 3]);  % cells in z direction
        severity     = 0.5 + 0.5 * rand();  % [0.5, 1.0]

        defect_list(d).theta_center = theta_c;
        defect_list(d).z_center     = z_c;
        defect_list(d).radius_theta = radius_theta;
        defect_list(d).radius_z     = radius_z;
        defect_list(d).severity     = severity;

        % Mark affected cells
        for idx = 1:n_cells
            cell = grid{idx};
            % Angular distance (periodic)
            dtheta = abs(cell.theta - theta_c);
            dtheta = min(dtheta, 2*pi - dtheta);
            dz_abs = abs(cell.z - z_c);

            % Normalized distances
            dtheta_norm = dtheta / (radius_theta * 2*pi/n_theta + 1e-6);
            dz_norm     = dz_abs / (radius_z * sp.H/n_z + 1e-6);

            % Elliptical defect region
            if dtheta_norm^2 + dz_norm^2 <= 1.0
                grid{idx}.has_defect = true;
                % If multiple defects overlap, keep the higher severity
                grid{idx}.defect_severity = max(grid{idx}.defect_severity, severity);
            end
        end
    end

    % Count actual defective cells
    actual_defects = 0;
    for idx = 1:n_cells
        if grid{idx}.has_defect
            actual_defects = actual_defects + 1;
        end
    end
    fprintf('  [Defects] Generated %d defect regions, %d defective cells out of %d total\n', ...
            defect_count, actual_defects, n_cells);
end
