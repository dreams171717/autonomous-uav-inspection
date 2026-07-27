% PREPARE_SDNET_DATASTORE.M
% Build a binary crack/non-crack imageDatastore from SDNET2018 or a compatible
% folder layout.
%
% INPUT:
%   dataset_root - root directory containing SDNET2018 images
%   max_per_class - optional maximum number of images per class
%
% OUTPUT:
%   imds - imageDatastore with categorical labels: crack, noncrack

function imds = prepare_sdnet_datastore(dataset_root, max_per_class)
    if nargin < 2
        max_per_class = inf;
    end
    if ~exist(dataset_root, 'dir')
        error('Dataset root not found: %s', dataset_root);
    end

    exts = {'.jpg', '.jpeg', '.png', '.bmp', '.tif', '.tiff'};
    files = {};
    for i = 1:numel(exts)
        listing = dir(fullfile(dataset_root, '**', ['*' exts{i}]));
        files = [files; fullfile({listing.folder}', {listing.name}')]; %#ok<AGROW>
    end

    if isempty(files)
        error('No image files found below: %s', dataset_root);
    end

    labels = strings(numel(files), 1);
    keep = false(numel(files), 1);

    for i = 1:numel(files)
        label = infer_sdnet_label(files{i});
        if label ~= ""
            labels(i) = label;
            keep(i) = true;
        end
    end

    files = files(keep);
    labels = labels(keep);

    if isempty(files)
        error(['Could not infer crack/noncrack labels from folder names. ' ...
               'Expected names such as Crack, NonCrack, CD, UD, CW, UW, CP, or UP.']);
    end

    imds = imageDatastore(files, 'Labels', categorical(cellstr(labels)));

    % Balance and optionally limit the dataset.
    crack_idx = find(imds.Labels == 'crack');
    clean_idx = find(imds.Labels == 'noncrack');
    n = min([numel(crack_idx), numel(clean_idx), max_per_class]);
    if isfinite(max_per_class)
        rng(7);
        crack_idx = crack_idx(randperm(numel(crack_idx), n));
        clean_idx = clean_idx(randperm(numel(clean_idx), n));
    else
        crack_idx = crack_idx(1:n);
        clean_idx = clean_idx(1:n);
    end

    use_idx = [crack_idx(:); clean_idx(:)];
    imds = subset(imds, use_idx);
    imds.Labels = removecats(imds.Labels);

    fprintf('[Dataset] Loaded %d crack and %d non-crack images from %s\n', ...
            sum(imds.Labels == 'crack'), sum(imds.Labels == 'noncrack'), dataset_root);
end

function label = infer_sdnet_label(file_path)
    parts = strsplit(char(file_path), filesep);
    folder_names = lower(string(parts(1:end-1)));
    leaf = folder_names(end);

    % SDNET2018 commonly uses CD/UD, CW/UW, CP/UP style class folders.
    crack_names = ["crack", "cracked", "positive", "c", "cd", "cw", "cp"];
    clean_names = ["noncrack", "non-crack", "uncracked", "negative", ...
                   "u", "ud", "uw", "up", "no_crack", "nocrack"];

    if any(leaf == crack_names) || contains(leaf, "crack") && ~contains(leaf, "non")
        label = "crack";
        return;
    end
    if any(leaf == clean_names) || contains(leaf, "noncrack") || contains(leaf, "uncrack")
        label = "noncrack";
        return;
    end

    % Fallback: inspect parent folders from nearest to farthest.
    for k = numel(folder_names):-1:1
        name = folder_names(k);
        if any(name == crack_names)
            label = "crack";
            return;
        end
        if any(name == clean_names)
            label = "noncrack";
            return;
        end
    end

    label = "";
end
