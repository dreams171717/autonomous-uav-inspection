% CROP_RESULT_FIGURES.M
% Trim wide white margins from MATLAB-exported figures before inserting them
% into the PowerPoint deck.

clear; clc;

root_dir = fileparts(fileparts(mfilename('fullpath')));
result_dir = fullfile(root_dir, 'results');
crop_dir = fullfile(result_dir, 'ppt_crops');
if ~exist(crop_dir, 'dir')
    mkdir(crop_dir);
end

files = {
    'fig_6dof_trajectory.png'
    'fig_6dof_tracking_error.png'
    'fig_sdnet_training_confusion.png'
    'fig_vision_surface_map_before_after.png'
    'fig_reinspection_decision.png'
    'fig_vision_metrics_bar.png'
};

for i = 1:numel(files)
    in_path = fullfile(result_dir, files{i});
    out_path = fullfile(crop_dir, files{i});
    if exist(in_path, 'file')
        crop_one(in_path, out_path);
        fprintf('[Crop] %s -> %s\n', files{i}, out_path);
    else
        fprintf('[Skip] Missing %s\n', in_path);
    end
end

function crop_one(in_path, out_path)
    img = imread(in_path);
    if size(img, 3) == 1
        gray = img;
    else
        gray = min(img, [], 3);
    end

    % Keep anything not close to white. This removes exported figure margins
    % while preserving axes, labels, heatmaps, and plotted curves.
    mask = gray < 248;
    [rows, cols] = find(mask);
    if isempty(rows)
        imwrite(img, out_path);
        return;
    end

    pad = 18;
    r1 = max(min(rows) - pad, 1);
    r2 = min(max(rows) + pad, size(img, 1));
    c1 = max(min(cols) - pad, 1);
    c2 = min(max(cols) + pad, size(img, 2));

    cropped = img(r1:r2, c1:c2, :);
    imwrite(cropped, out_path);
end
