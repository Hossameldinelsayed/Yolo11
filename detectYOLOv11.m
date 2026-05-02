function [bboxesOut, scoresOut, labelsOut] = detectYOLOv11(det,I)
% Outputs to match the YOLOv2 block:
% bboxesOut [15x4 double], scoresOut [15x1 single], labelsOut [15x1 categorical]

MAX_DET = 15; CONF_THR = 0.25; IOU_THR = 0.50;

% --- preprocess to 768x1024 RGB ---
I = im2uint8(I);
if size(I,3)~=3, I = repmat(I(:,:,1),1,1,3); end
if any([size(I,1) size(I,2)] ~= [det.inH det.inW])
    I = imresize(I,[det.inH det.inW],"bilinear");
end
X = single(I)/255;           % HWC -> NCHW (1x3xH x W)
X = permute(X,[3 1 2]);
X = reshape(X,[1 size(X)]);

% --- forward ---
Y = predict(det.net, X);     % [1,84,16128] or [84,16128]
Y = squeeze(Y);              % [84,16128]

numC = numel(det.classes);
if size(Y,1) ~= 4+numC
    error("Unexpected channels: %d (expected %d).",size(Y,1),4+numC);
end
B = Y(1:4,:); C = Y(5:end,:);

sigmoid = @(z) 1./(1+exp(-z));
Bx = sigmoid(B(1,:)); By = sigmoid(B(2,:));
Bw = sigmoid(B(3,:)); Bh = sigmoid(B(4,:));
ClassProb = sigmoid(C);                         % [numC,N]
[bestScore, bestClsIdx] = max(ClassProb,[],1);  % [1,N]

% --- grids/strides ---
N = size(Y,2);
if N ~= sum(prod(det.gridHW,2)), error("Bad N=%d",N); end
gx = []; gy = []; st = [];
for k = 1:numel(det.strides)
    s = det.strides(k); gh = det.gridHW(k,1); gw = det.gridHW(k,2);
    [xx,yy] = meshgrid(0:gw-1,0:gh-1);
    gx = [gx; xx(:)]; gy = [gy; yy(:)]; st = [st; repmat(s,gh*gw,1)];
end
gx=gx.'; gy=gy.'; st=st.';

% --- decode (Ultralytics) ---
cx = (Bx*2 - 0.5 + gx).*st;  cy = (By*2 - 0.5 + gy).*st;
w  = ((Bw*2).^2).*st;        h  = ((Bh*2).^2).*st;
x1 = cx - w/2;  y1 = cy - h/2;

% clip
x1 = max(0,min(x1,det.inW-1)); y1 = max(0,min(y1,det.inH-1));
w  = max(0,min(w, det.inW - x1)); h = max(0,min(h, det.inH - y1));

% --- threshold ---
keep = bestScore >= CONF_THR;
if ~any(keep)
    bboxes = zeros(0,4,'double'); scores = zeros(0,1,'single'); labels = categorical([],det.classes);
else
    bboxes = double([x1(keep).' y1(keep).' w(keep).' h(keep).']);
    scores = single(bestScore(keep).');
    labels = categorical(det.classes(bestClsIdx(keep)).', det.classes);
end

% --- NMS ---
if ~isempty(bboxes)
    [sel,~] = selectStrongestBbox(bboxes,scores,'OverlapThreshold',IOU_THR,'RatioType','Union');
    bboxes = bboxes(sel,:); scores = scores(sel,:); labels = labels(sel,:);
end

% --- pad/truncate to fixed sizes ---
K = min(size(bboxes,1), MAX_DET);
bboxesOut = zeros(MAX_DET,4,'double');
scoresOut = zeros(MAX_DET,1,'single');
labelsOut = categorical(repmat("",MAX_DET,1), det.classes);
if K>0
    bboxesOut(1:K,:) = bboxes(1:K,:);
    scoresOut(1:K,:) = scores(1:K,:);
    labelsOut(1:K,:) = labels(1:K,:);
end
end
