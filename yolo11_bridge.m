function [Boxes, Scores, Labels] = yolo11_bridge(Frame)
% yolo11_bridge  MATLAB-safe wrapper around the Python YOLOv11 detector.
% Returns variable-size outputs in MATLAB native types:
%   Boxes  : [N x 4] double   [x y w h] in pixels
%   Scores : [N x 1] single   confidence 0..1
%   Labels : [N x 1] categorical
%
% If Python fails, returns empty arrays (no detections).

% We call the Python-backed function and convert to MATLAB types.
try
    % Call your already-working Python entry point
    [b, s, l] = yolo11_py_detect_entry(Frame);

    % --- type and shape normalization ---
    % Boxes
    Boxes = double(b);
    if isempty(Boxes)
        Boxes = zeros(0,4);
    else
        Boxes = reshape(Boxes, [], 4);
    end

    % Scores
    Scores = single(s);
    if isempty(Scores)
        Scores = zeros(0,1,'single');
    else
        Scores = reshape(Scores, [], 1);
    end

    % Labels -> categorical
    if isa(l,'categorical')
        Labels = l(:);
    else
        Labels = categorical(string(l(:)));
    end
% Labels -> categorical
if isa(l,'categorical')
    Labels = l(:);
else
    Labels = categorical(string(l(:)));
end
catch ME
    warning('%s', ME.getReport('basic'));
    Boxes  = zeros(0,4);
    Scores = zeros(0,1,'single');
    Labels = categorical(strings(0,1));
end
end