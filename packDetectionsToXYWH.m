function [B,S] = packDetectionsToXYWH(vd, maxDet)
% Convert Simulink vehicle_detections (objectDetection list) to XYWH + score arrays.
% vd: simOut.logsout.get('vehicle_detections').Values
% B: [maxDet x 4 x T]  (x y w h)
% S: [maxDet x 1 x T]  (confidence 0..1)

if nargin < 2, maxDet = 15; end

% T from NumDetections timeseries
T = numel(vd.NumDetections.Data);

B = zeros(maxDet,4,T,'double');
S = zeros(maxDet,1,T,'single');

nVec = double(vd.NumDetections.Data(:));

for t = 1:T
    n = min(maxDet, max(0, round(nVec(t))));
    for i = 1:n
        d = vd.Detections(i);

        % Measurement: expect at least 4 values [x y w h] in pixels
        z = d.Measurement.Data;
        z = double(z(:)');
        if numel(z) >= 4
            B(i,:,t) = z(1:4);
        else
            B(i,:,t) = [0 0 0 0];
        end

        % Score if available
        sc = single(1);
        if isfield(d,'ObjectAttributes') && isstruct(d.ObjectAttributes)
            if isfield(d.ObjectAttributes,'DetectionScore')
                sc = single(d.ObjectAttributes.DetectionScore.Data);
            elseif isfield(d.ObjectAttributes,'Score')
                sc = single(d.ObjectAttributes.Score.Data);
            end
        end
        S(i,1,t) = sc;
    end
end
end
