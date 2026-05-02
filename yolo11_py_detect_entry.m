function [Boxes, Scores, Labels] = yolo11_py_detect_entry(Frame)
% YOLOv11 (Python Ultralytics) -> MATLAB TestBench bridge (1 class: vehicle)
% Input : Frame uint8 [H x W x 3]
% Output: Boxes  [15x4] double  [x y w h] 1-based
%         Scores [15x1] single  [0..1]
%         Labels [15x1] categorical (vehicle)

% ===================== (1) MODEL SWITCH =====================
USE_NEW_ONNX = false;  % true => best.onnx الجديد / false => best.pt القديم

if USE_NEW_ONNX
    modelPath = "C:\Users\Hossa\yolo11_runs\vehicles_y11_synth\weights\best.onnx";
else
    modelPath = "C:\Users\Hossa\Documents\MATLAB\Examples\R2024b\autonomous_control\HighwayLaneFollowingExample9\HighwayLaneFollowing\yolo11_runs\vehicles_y11n_GT\weights\best.pt";
end
% ============================================================

% ===================== (2) DEFAULT KNOBS =====================
CONF_THR = 0.20;   % YOLO conf threshold
IOU_THR  = 0.50;   % NMS IoU
MAX_DET  = 15;     % fixed output size
MIN_SIDE = 20;     % min box side (pixels) to reduce tiny FP
% ============================================================

% Optional overrides from base workspace
try
    c = evalin('base','y11_pyConf');
    if isnumeric(c) && isscalar(c) && c > 0 && c < 1
        CONF_THR = c;
    end
catch
end

try
    ms = evalin('base','y11_minSide');
    if isnumeric(ms) && isscalar(ms) && ms > 0
        MIN_SIDE = ms;
    end
catch
end

% Defaults (fail-safe)
Boxes  = zeros(MAX_DET,4,'double');
Scores = zeros(MAX_DET,1,'single');
Labels = categorical(repmat("",MAX_DET,1));

% Guard frame type/shape
I = Frame;
if ~isa(I,'uint8'); I = im2uint8(I); end
if size(I,3) ~= 3; I = repmat(I(:,:,1),1,1,3); end
[H,W,~] = size(I); %#ok<ASGLU>

try
    % ---------------- Python side ----------------
    m    = py.importlib.import_module('ultralytics');
    YOLO = py.getattr(m,'YOLO');

    % persistent model cache (reload when modelPath changes)
    persistent pyModel lastModelPath
    if isempty(pyModel) || isempty(lastModelPath) || string(lastModelPath) ~= string(modelPath)
        pyModel = YOLO(modelPath);
        lastModelPath = modelPath;
    end

    % run prediction on a temporary PNG (reliable with MATLAB -> Python)
    tmpPng = [tempname '.png'];
    imwrite(I, tmpPng);

    pyres = pyModel.predict(tmpPng, ...
        pyargs('conf',CONF_THR,'iou',IOU_THR,'save',false,'verbose',false));

    delete(tmpPng);

    % results may be list or singleton
    if isa(pyres,'py.list') && int64(py.len(pyres)) > 0
        R = pyres{1};
    else
        R = pyres;
    end

    % Extract xyxy + conf
    np     = py.importlib.import_module('numpy');
    xyxyNP = py.getattr(R.boxes,'xyxy');  xyxyNP = xyxyNP.cpu().numpy();
    scrNP  = py.getattr(R.boxes,'conf');  scrNP  = scrNP.cpu().numpy();

    xyxyNP = np.ascontiguousarray(xyxyNP);
    scrNP  = np.ascontiguousarray(scrNP);

    % Convert to MATLAB
    xyxyCell = cell(xyxyNP.tolist());
    if isempty(xyxyCell)
        return; % no detections
    end
    xyxy = cellfun(@double, xyxyCell, 'UniformOutput', false);
    xyxy = vertcat(xyxy{:});           % [N x 4]
    score = single(double(scrNP.tolist()));
    score = score(:);

    N = size(xyxy,1);
    if numel(score) ~= N
        if numel(score) > N
            score = score(1:N);
        else
            score = [score; single(zeros(N-numel(score),1))];
        end
    end

    % xyxy -> x y w h (1-based)
    x1 = xyxy(:,1);  y1 = xyxy(:,2);
    x2 = xyxy(:,3);  y2 = xyxy(:,4);

    x = round(x1) + 1;
    y = round(y1) + 1;
    w = round(x2 - x1);
    h = round(y2 - y1);

    x = max(1, x);   y = max(1, y);
    w = max(1, w);   h = max(1, h);

    % clamp to image
    x = min(x, W-1);
    y = min(y, H-1);
    w = min(w, W - x);   w = max(w,1);
    h = min(h, H - y);   h = max(h,1);

    b = [x y w h];

    % filter tiny boxes
    keep = (min(w,h) >= MIN_SIDE);
    b     = b(keep,:);
    score = score(keep);

    if isempty(b)
        return;
    end

    % labels 1-class
    labsStr = repmat("vehicle", numel(score), 1);

    % sort + cap
    [~,ord] = sort(score,'descend');
    ord = ord(1:min(numel(ord),MAX_DET));
    b = b(ord,:);
    score = score(ord);
    labsStr = labsStr(ord);

    % pack
    K = size(b,1);
    Boxes(1:K,:)  = b;
    Scores(1:K)   = score;
    Labels(1:K)   = categorical(labsStr, "vehicle");

catch ME
    warning("yolo11_py_detect_entry: %s", ME.message);
end

end
