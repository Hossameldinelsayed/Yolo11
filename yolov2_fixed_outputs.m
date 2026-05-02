function [Boxes, Scores] = yolov2_fixed_outputs(Frame)
% Fixed [15x4] double, [15x1] single outputs using the original YOLOv2
MAX_DET = 15;
Boxes  = zeros(MAX_DET,4,'double');
Scores = zeros(MAX_DET,1,'single');

persistent det
if isempty(det)
    S = load('yolov2VehicleDetector_ref.mat','detector');  % your saved file
    det = S.detector;
end

% Run the detector (returns [x y w h] and scores)
[b, s] = detect(det, Frame, 'Threshold', 0.2);

% Safety: drop invalid
if ~isempty(b)
    valid = all(isfinite(b),2) & b(:,3) > 0 & b(:,4) > 0;
    b = double(b(valid,:));
    s = single(s(valid));
end

% Pack to fixed size
K = min(size(b,1), MAX_DET);
if K > 0
    Boxes(1:K,:) = b(1:K,:);
    Scores(1:K)  = s(1:K);
end

% Final clamp (keep numbers finite and sizes positive)
Boxes(~isfinite(Boxes)) = 0;
Boxes(:,1:2) = max(round(Boxes(:,1:2)),0);  % x,y >= 0 (clampBBoxes will finalize bounds)
Boxes(:,3:4) = max(round(Boxes(:,3:4)),1);  % w,h >= 1
end
