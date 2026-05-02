function B_xywh = yolo_unletterbox_xyxy_norm(B_norm, frameSize, netSize)
% Convert normalized XYXY detections (letterboxed net input) -> pixel XYWH
%   B_norm    : Nx4 [x1 y1 x2 y2] normalized [0..1]
%   frameSize : [H W] original frame in pixels
%   netSize   : [H W] network input size (e.g. [640 640])

H = frameSize(1); W = frameSize(2);
HN = netSize(1);  WN = netSize(2);

% scale used in letterbox resize and padding
scale = min(WN/W, HN/H);
newW  = round(W*scale);
newH  = round(H*scale);
padL  = floor((WN - newW)/2);
padT  = floor((HN - newH)/2);

% denormalize to net pixels
B = B_norm;
B(:,[1 3]) = B(:,[1 3]) * WN;  % x1, x2
B(:,[2 4]) = B(:,[2 4]) * HN;  % y1, y2

% remove padding and undo scale (back to original frame pixels)
B(:,[1 3]) = (B(:,[1 3]) - padL) / scale;
B(:,[2 4]) = (B(:,[2 4]) - padT) / scale;

% clip to image bounds
B(:,1) = max(min(B(:,1), W-1), 1);
B(:,2) = max(min(B(:,2), H-1), 1);
B(:,3) = max(min(B(:,3), W),   1);
B(:,4) = max(min(B(:,4), H),   1);

% XYXY -> XYWH
x = round(B(:,1));
y = round(B(:,2));
w = max(round(B(:,3) - B(:,1)), 1);
h = max(round(B(:,4) - B(:,2)), 1);

B_xywh = [x y w h];
end
