function [Boxes, Scores] = yolo_switch_fixed_outputs(Frame)
% Dispatch to YOLOv2 or YOLOv11 based on base workspace variable 'detectorVariant'.
% Outputs are fixed-size: Boxes [15x4] double, Scores [15x1] single.

% ---- tunables (read from base workspace if present) ----
K   = tryGetBase('yoloTopK',     15);   % fixed count expected downstream
thr = tryGetBase('yoloScoreThr', 0.52); % BEST from your grid search
iou = tryGetBase('yoloNmsIou',   0.60); % BEST from your grid search
% -------------------------------------------------------

% Which detector?
variant = "YOLOv11";
try
    variant = evalin('base','string(detectorVariant)');
catch %#ok<CTCH>
end

% Run detector (variable-length allowed here)
switch upper(variant)
    case "YOLOV2"
        [Braw, Sraw] = yolov2_fixed_outputs(Frame);
    otherwise
        [Braw, Sraw] = yolo11_fixed_outputs(Frame);
end

% Normalize types
if isempty(Braw), Braw = zeros(0,4,'double'); end
if isempty(Sraw), Sraw = zeros(0,1,'single'); end
if ~isa(Braw,'double'), Braw = double(Braw); end
if ~isa(Sraw,'single'), Sraw = single(Sraw); end

% ---- post-filter: threshold + NMS + top-K (MATLAB side) ----
if ~isempty(Sraw)
    % 1) confidence gate
    keep = Sraw >= single(thr);
    Braw = Braw(keep,:);
    Sraw = Sraw(keep,:);

    % 2) NMS (Computer Vision Toolbox)
    if ~isempty(Braw)
        [~,~,idx] = selectStrongestBbox(Braw, double(Sraw), ...
                        'OverlapThreshold', iou, 'RatioType','Union');
        Braw = Braw(idx,:);
        Sraw = Sraw(idx,:);
    end

    % 3) cap to K highest scores
    if size(Braw,1) > K
        [~,ord] = sort(Sraw,'descend');
        ord     = ord(1:K);
        Braw    = Braw(ord,:);
        Sraw    = Sraw(ord,:);
    end
end

% Pack to fixed-size outputs
Boxes  = zeros(K,4,'double');
Scores = zeros(K,1,'single');
n = min(size(Braw,1),K);
if n>0
    Boxes(1:n,:)  = Braw(1:n,:);
    Scores(1:n,1) = Sraw(1:n,1);
end
end

% --------- helper -----------
function v = tryGetBase(name, defaultVal)
try
    v = evalin('base', name);
    if isempty(v), v = defaultVal; end
catch
    v = defaultVal;
end
end
