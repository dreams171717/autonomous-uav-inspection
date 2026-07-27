% PREDICT_DEFECT_PROBABILITY.M
% Predict crack/defect probability for one image using a trained classifier.
%
% INPUT:
%   image_input - image matrix or image file path
%   ctx         - classifier context from initialize_defect_classifier
%
% OUTPUT:
%   p_defect - scalar probability in [0, 1]

function p_defect = predict_defect_probability(image_input, ctx)
    if ~isfield(ctx, 'available') || ~ctx.available
        error('Classifier context is not available. Train or load a model first.');
    end

    if ischar(image_input) || isstring(image_input)
        img = imread(image_input);
    else
        img = image_input;
    end

    img = prepare_classifier_image(img, ctx.input_size);
    scores = predict(ctx.net, img);

    if isfield(ctx.metrics, 'crack_col') && ~isempty(ctx.metrics.crack_col)
        p_defect = scores(ctx.metrics.crack_col);
    else
        p_defect = max(scores);
    end

    p_defect = max(0, min(1, double(p_defect)));
end

function img = prepare_classifier_image(img, input_size)
    if size(img, 3) == 1 && input_size(3) == 3
        img = repmat(img, 1, 1, 3);
    elseif size(img, 3) == 3 && input_size(3) == 1
        img = rgb2gray(img);
    end

    img = imresize(img, input_size(1:2));
    if isfloat(img)
        if max(img(:)) <= 1
            img = im2uint8(img);
        else
            img = uint8(max(0, min(255, img)));
        end
    elseif ~isa(img, 'uint8')
        img = im2uint8(img);
    end
    img = reshape(img, [input_size 1]);
end
