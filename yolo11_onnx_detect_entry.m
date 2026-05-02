function [Boxes, Scores, Labels] = yolo11_onnx_detect_entry(Frame)
% YOLOv11 ONNX (Ultralytics via Python) -> MATLAB bridge
% Input : Frame uint8 [H W 3]
% Output: Boxes  [15x4] double [x y w h] (1-based)
%         Scores [15x1] single
%         Labels [15x1] categorical ("vehicle")

% --------- PATH: عدّل المسار ده لملف الـ ONNX بتاعك ----------
onnxPath = "C:\Users\Hossa\yolo11_runs\vehicles_y11_synth\weights\best.onnx";
% -------------------------------------------------------------

CONF_THR = 0.20;
IOU_THR  = 0.50;
MAX_DET  = 15;

Boxes  = zeros(MAX_DET,4,'double');
Scores = zeros(MAX_DET,1,'single');
Labels = categorical(repmat("",MAX_DET,1));

I = Frame;
if ~isa(I,'uint8'), I = im2uint8(I); end
if size(I,3) ~= 3, I = repmat(I(:,:,1),1,1,3); end
[H,W,~] = size(I);

try
    m    = py.importlib.import_module('ultralytics');
    YOLO = py.getattr(m,'YOLO');

    persistent pyModel
    if isempty(pyModel)
        pyModel = YOLO(onnxPath);
    end

    tmpPng = [tempname '.png'];
    imwrite(I, tmpPng);

    % مهم: task='detect' علشان تحذف تحذير "Unable to guess model task"
    pyres = pyModel.predict(tmpPng, ...
        pyargs('task','detect','conf',CONF_THR,'iou',IOU_THR,'save',false,'verbose',false));

    delete(tmpPng);

    if isa(pyres,'py.list') && int64(py.len(pyres)) > 0
        R = pyres{1};
    else
        R = pyres;
    end

    np     = py.importlib.import_module('numpy');
    xyxyNP = py.getattr(R.boxes,'xyxy'); xyxyNP = xyxyNP.cpu().numpy();
    scrNP  = py.getattr(R.boxes,'conf'); scrNP  = scrNP.cpu().numpy();

    xyxyNP = np.ascontiguousarray(xyxyNP);
    scrNP  = np.ascontiguousarray(scrNP);

    xyxyCell = cell(xyxyNP.tolist());
    if isempty(xyxyCell)
        return;
    end

    xyxy = cellfun(@double, xyxyCell, 'UniformOutput', false);
    xyxy = vertcat(xyxy{:});
    score = single(double(scrNP.tolist()));
    score = score(:);

    N = size(xyxy,1);
    if numel(score) ~= N
        score = score(1:min(end,N));
        if numel(score) < N
            score(end+1:N,1) = 0;
        end
    end

    x1 = xyxy(:,1); y1 = xyxy(:,2);
    x2 = xyxy(:,3); y2 = xyxy(:,4);

    x = round(x1) + 1;
    y = round(y1) + 1;
    w = round(x2 - x1);
    h = round(y2 - y1);

    x = max(1, x); y = max(1, y);
    w = max(1, w); h = max(1, h);

    x = min(x, W-1);
    y = min(y, H-1);
    w = min(w, W - x); w = max(w,1);
    h = min(h, H - y); h = max(h,1);

    b = [x y w h];

    [~,ord] = sort(score,'descend');
    ord = ord(1:min(numel(ord),MAX_DET));

    b     = b(ord,:);
    score = score(ord);

    K = size(b,1);
    Boxes(1:K,:)  = b;
    Scores(1:K)   = score;
    Labels(1:K)   = categorical(repmat("vehicle",K,1), "vehicle");

catch ME
    warning("yolo11_onnx_detect_entry: %s", ME.message);
end
end
