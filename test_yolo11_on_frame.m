function test_yolo11_on_frame(imgPath, onnxPath, classesPath)
% Quick, self-contained probe of your YOLOv11 ONNX.
% Usage example:
%   test_yolo11_on_frame('forwardFacingCamera.png', ...
%                        'C:\Users\Hossa\Documents\yolo11x.onnx', ...
%                        'C:\Users\Hossa\Documents\yolo11_classes.txt')

if nargin < 1 || isempty(imgPath)
    imgPath = 'forwardFacingCamera.png'; % change if needed
end
if nargin < 2 || isempty(onnxPath)
    onnxPath = "C:\Users\Hossa\Documents\yolo11x.onnx";
end
if nargin < 3 || isempty(classesPath)
    classesPath = "C:\Users\Hossa\Documents\yolo11_classes.txt";
end

% --- read frame ---
I = imread(imgPath);
if size(I,3)~=3, I = repmat(I(:,:,1),1,1,3); end
[H,W,~] = size(I);

% --- class names ---
try
    raw = string(strtrim(splitlines(fileread(classesPath))));
    classes = raw(raw~="");
    if isempty(classes), classes = "object"; end
catch
    classes = "object";
end

% --- load ONNX (let MATLAB pick the formats) ---
net = importNetworkFromONNX(onnxPath);

% --- predict ---
X = dlarray(single(I)/255,'SSCB');   % NHWC, batch=1
Y = predict(net,X);
Y = gather(extractdata(Y));

% --- try B_xyxy first: [N,6] or [1,N,6] or [1,1,N,6] ---
Yb = [];
sz = size(Y);
if (numel(sz)==2 && sz(2)==6)
    Yb = Y;
elseif (numel(sz)==3 && sz(1)==1 && sz(3)==6)
    Yb = squeeze(Y);      % [N,6]
elseif (numel(sz)==4 && sz(1)==1 && sz(2)==1 && sz(4)==6)
    Yb = squeeze(Y);      % [N,6]
end

boxes = zeros(0,4); scores = zeros(0,1,'single'); labs = strings(0,1);
modeUsed = "";

if ~isempty(Yb)
    % treat as already post-NMS xyxy in *image pixels*
    x1 = double(Yb(:,1));  y1 = double(Yb(:,2));
    x2 = double(Yb(:,3));  y2 = double(Yb(:,4));
    sc = single(Yb(:,5));  cl = Yb(:,6);
    w  = max(round(x2-x1),1);
    h  = max(round(y2-y1),1);
    x  = min(max(round(x1)+1,1), W-1);
    y  = min(max(round(y1)+1,1), H-1);
    w  = min(w, W-x);  h = min(h, H-y);
    boxes  = [x y w h];
    scores = sc;
    idx    = max(1, min(numel(classes), floor(double(cl))+1));
    labs   = classes(idx);
    modeUsed = "B_xyxy";
else
    % try A_raw path: assume raw head (center-based), decode + NMS
    % reshape guesses: [1, 84, A] OR [1, A, 84] -> get [A x 84]
    if numel(sz)==3 && sz(2)==84
        Yh = squeeze(Y).';       % [A x 84]
    elseif numel(sz)==3 && sz(3)==84
        Yh = squeeze(Y);         % [A x 84]
    else
        error("Unexpected ONNX output shape: %s", mat2str(sz));
    end
    xywh = Yh(:,1:4); obj = Yh(:,5); cls = Yh(:,6:end);
    sigm = @(t) 1./(1+exp(-t));
    obj = sigm(obj); cls = sigm(cls);
    [clsmax, clsidx] = max(cls,[],2);
    conf = obj.*clsmax;

    keep = conf >= 0.10;
    xywh = xywh(keep,:); conf = conf(keep); clsidx = clsidx(keep);

    % assume coords are already in image pixels (no letterbox undo)
    cx = xywh(:,1); cy = xywh(:,2); w = xywh(:,3); h = xywh(:,4);
    x = cx - w/2; y = cy - h/2;

    x = min(max(round(x)+1,1), W-1);
    y = min(max(round(y)+1,1), H-1);
    w = max(round(w),1);  w = min(w, W-x);
    h = max(round(h),1);  h = min(h, H-y);

    b1 = [x y w h];
    if ~isempty(b1)
        [boxes, scores, kept] = selectStrongestBbox(b1, conf, ...
            'OverlapThreshold', 0.50, 'RatioType','Min');
        idx = max(1, min(numel(classes), floor(double(clsidx(kept)))+1));
        labs = classes(idx);
    end
    modeUsed = "A_raw";
end

fprintf('mode=%s  |  image %dx%d  |  preds=%d\n', modeUsed, H, W, size(boxes,1));
if ~isempty(boxes)
    fprintf('x:[%g %g]  y:[%g %g]  w:[%g %g]  h:[%g %g]\n', ...
        min(boxes(:,1)), max(boxes(:,1)), min(boxes(:,2)), max(boxes(:,2)), ...
        min(boxes(:,3)), max(boxes(:,3)), min(boxes(:,4)), max(boxes(:,4)));
end

% draw
J = I;
if ~isempty(boxes)
    txt = arrayfun(@(i) sprintf('%.0f %s', 100*scores(i), string(labs(i))), ...
                   (1:numel(scores))', 'uni', 0);
    J = insertObjectAnnotation(J,'rectangle',boxes,txt,'TextBoxOpacity',0.6);
end
figure; imshow(J); title("YOLOv11 ONNX quick probe - " + modeUsed);
end
