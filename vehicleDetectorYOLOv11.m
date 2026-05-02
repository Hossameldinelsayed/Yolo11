function det = vehicleDetectorYOLOv11(onnxPath, classFile)
% Minimal loader using the NEW importer. Returns a struct with .detect.
% This step only verifies import + forward pass. (Decoding comes next.)

arguments
    onnxPath  (1,1) string = "C:\Users\Hossa\Documents\yolo11x.onnx"
    classFile (1,1) string = "C:\Users\Hossa\Documents\yolo11_classes.txt"
end

persistent net classes
if isempty(net)
    % NEW API (R2024b): returns a dlnetwork by default
net = importNetworkFromONNX(onnxPath, "InputDataFormats", "BCSS");
end

if isempty(classes)
    raw = string(strtrim(splitlines(fileread(classFile))));
    classes = raw(raw~="");
    if isempty(classes), classes = "object"; end
end

det.net     = net;
det.classes = classes;
det.detect  = @(I) localDetect(I, net, classes);   % stub for now
end


function [bboxesOut, scoresOut, labelsOut] = localDetect(I, net, classes)
% Decodes YOLOv11 ONNX output and returns YOLOv2-compatible ports.
% - bboxesOut: [15x4 double]  [x y w h] top-left in pixels
% - scoresOut: [15x1 single]
% - labelsOut: [15x1 categorical] with categories = classes

% --- constants (from your ONNX export) ---
inH = 768; inW = 1024;
strides = [8 16 32];
gridHW  = [96 128; 48 64; 24 32];   % [H W] per stride (768/8=96, 1024/8=128, etc.)
MAX_DET = 15;
CONF_THR = 0.25;
IOU_THR  = 0.50;

% --- preprocess to fixed size & scale 0..1 ---
I = im2uint8(I);
if size(I,3)~=3, I = repmat(I(:,:,1),1,1,3); end
if any([size(I,1) size(I,2)] ~= [inH inW])
    I = imresize(I, [inH inW], "bilinear");
end
X = single(I)/255;                 % HxWxC
X = permute(X, [4 3 1 2]);         % -> 1x3xH x W (BCSS)
X = dlarray(X, "BCSS");

% --- forward pass ---
Y = predict(net, X);
Y = gather(extractdata(Y));        % e.g. [1,84,16128] or [84,16128]
Y = squeeze(Y);                    % -> [84,16128] ideally

% sanity: orient to [84, N]
if size(Y,1) ~= 4 + numel(classes) && size(Y,2) == 4 + numel(classes)
    Y = Y.';  % transpose if it came out [N,84]
end
numC = numel(classes);
if size(Y,1) ~= 4 + numC
    error("Unexpected output shape: %s", mat2str(size(Y)));
end

% --- split & sigmoid ---
B = Y(1:4, :);           % [4, N]  (x,y,w,h raw)
C = Y(5:end, :);         % [numC, N]
sigmoid = @(z) 1 ./ (1 + exp(-z));
Bx = sigmoid(B(1,:));
By = sigmoid(B(2,:));
Bw = sigmoid(B(3,:));
Bh = sigmoid(B(4,:));
ClassProb = sigmoid(C);                           % [numC, N]
[bestScore, bestClsIdx] = max(ClassProb, [], 1);  % [1, N]

% --- build grids & strides ---
N = size(Y,2);
if N ~= sum(prod(gridHW,2))
    error("Unexpected N=%d (expected %d).", N, sum(prod(gridHW,2)));
end
gx = []; gy = []; st = [];
for k = 1:numel(strides)
    s  = strides(k);
    gh = gridHW(k,1); gw = gridHW(k,2);
    [xx, yy] = meshgrid(0:gw-1, 0:gh-1);  % 0-based
    gx = [gx; xx(:)];
    gy = [gy; yy(:)];
    st = [st; repmat(s, gh*gw, 1)];
end
gx = gx.'; gy = gy.'; st = st.';

% --- Ultralytics decode (anchor-free)
cx = (Bx*2 - 0.5 + gx) .* st;   % center x
cy = (By*2 - 0.5 + gy) .* st;   % center y
w  = ((Bw*2).^2) .* st;
h  = ((Bh*2).^2) .* st;

x1 = cx - w/2;
y1 = cy - h/2;

% clip to image bounds
x1 = max(0, min(x1, inW-1));
y1 = max(0, min(y1, inH-1));
w  = max(0, min(w,  inW - x1));
h  = max(0, min(h,  inH - y1));

% --- threshold by confidence ---
keep = bestScore >= CONF_THR;
if ~any(keep)
    bboxes = zeros(0,4,'double');
    scores = zeros(0,1,'single');
    labels = categorical(strings(0,1), classes);
else
    bboxes = double([x1(keep).' y1(keep).' w(keep).' h(keep).']);   % [K,4]
    scores = single(bestScore(keep).');                              % [K,1]
    lblstr = strings(sum(keep),1);
    idx = find(keep);
    for i = 1:numel(idx)
        lblstr(i) = classes(bestClsIdx(idx(i)));
    end
    labels = categorical(lblstr, classes);
end
% Keep only vehicle-like classes (match YOLOv2 example intent)
vehSet = ["car","bus","truck","train","motorbike"];   % adjust if needed
vehMask = ismember(string(classes(bestClsIdx)), vehSet);

keep = keep & vehMask;     % add this to your existing thresholding

% --- NMS ---
if ~isempty(bboxes)
    [~, ~, sel] = selectStrongestBbox(bboxes, scores, ...
        'OverlapThreshold', IOU_THR, 'RatioType','Union');
    if ~isempty(sel)
        bboxes = bboxes(sel,:); scores = scores(sel,:); labels = labels(sel,:);
    else
        bboxes = zeros(0,4,'double'); scores = zeros(0,1,'single');
        labels = categorical(strings(0,1), classes);
    end
end

% --- pad/truncate to fixed Simulink sizes ---
K = min(size(bboxes,1), MAX_DET);
bboxesOut = zeros(MAX_DET,4,'double');
scoresOut = zeros(MAX_DET,1,'single');
labelsOut = categorical(repmat("",MAX_DET,1), classes);

if K > 0
    bboxesOut(1:K,:) = bboxes(1:K,:);
    scoresOut(1:K,:) = scores(1:K,:);
    labelsOut(1:K,:) = labels(1:K,:);
end
end