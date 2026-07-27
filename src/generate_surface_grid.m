% GENERATE_SURFACE_GRID.M
% Create a discretized cylindrical surface grid for vision inspection.
%
% INPUT:
%   sp - simulation parameters (R, H)
%   vp - vision parameters (theta_bins, z_bins)
%
% OUTPUT:
%   grid - cell array of structures, each with:
%       .center  - 3x1 position of cell center on cylinder surface
%       .normal  - 3x1 outward-pointing normal
%       .theta   - angular coordinate (rad)
%       .z       - height coordinate (m)
%       .has_defect      - false initially
%       .defect_severity - 0 initially
%       .best_quality    - 0 (best image quality observed)
%       .best_view_alignment - 0 (best surface-normal alignment observed)
%       .best_observation_distance - inf (distance at best observed quality)
%       .detected        - false (defect detected?)
%       .defect_probability - 0 (estimated probability)
%       .observed_count  - 0 (number of times observed)
%       .cell_area       - approximate area of this cell (m^2)
%       .index           - linear index

function grid = generate_surface_grid(sp, vp)
    n_theta = vp.theta_bins;
    n_z     = vp.z_bins;

    theta_edges = linspace(0, 2*pi, n_theta + 1);
    z_edges     = linspace(0, sp.H, n_z + 1);

    dtheta = 2*pi / n_theta;
    dz     = sp.H / n_z;

    total_cells = n_theta * n_z;
    grid = cell(total_cells, 1);

    idx = 0;
    for iz = 1:n_z
        zc = (z_edges(iz) + z_edges(iz+1)) / 2;
        for it = 1:n_theta
            tc = (theta_edges(it) + theta_edges(it+1)) / 2;
            idx = idx + 1;

            grid{idx}.index  = idx;
            grid{idx}.theta  = tc;
            grid{idx}.z      = zc;
            grid{idx}.center = [sp.R * cos(tc); sp.R * sin(tc); zc];
            grid{idx}.normal = [cos(tc); sin(tc); 0];  % outward radial
            grid{idx}.cell_area = sp.R * dtheta * dz;

            grid{idx}.has_defect        = false;
            grid{idx}.defect_severity   = 0;
            grid{idx}.best_quality      = 0;
            grid{idx}.best_view_alignment = 0;
            grid{idx}.best_observation_distance = inf;
            grid{idx}.detected          = false;
            grid{idx}.defect_probability = 0;
            grid{idx}.observed_count    = 0;
        end
    end
end
