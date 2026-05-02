function [b,s] = yolo11_temporal_gate(b_in,s_in)
% 2-frame temporal confirmation to kill single-frame FP before JPDA.
% Input:  b_in [Nx4] [x y w h] , s_in [Nx1]
% Output: b,s filtered

persistent b_prev s_prev
if isempty(b_prev)
    b_prev = zeros(0,4,'double');
    s_prev = zeros(0,1,'single');
end

% pass-through if empty
if isempty(b_in)
    b = zeros(0,4,'double');
    s = zeros(0,1,'single');
    b_prev = b; s_prev = s;
    return;
end

b_in = double(b_in);
s_in = single(s_in);

% parameters
IOU_THR = 0.30;
HIGH_THR = single(0.60);   % always pass if very confident
LOW_THR  = single(0.10);   % never pass below this

keep = false(size(s_in));

% helper IoU for [x y w h]
iou_xywh = @(a,b) local_iou_xywh(a,b);

for i=1:size(b_in,1)
    if s_in(i) < LOW_THR
        continue;
    end
    if s_in(i) >= HIGH_THR
        keep(i) = true;
        continue;
    end

    % require match with previous frame (any prev box) by IoU
    matched = false;
    for j=1:size(b_prev,1)
        if iou_xywh(b_in(i,:), b_prev(j,:)) >= IOU_THR
            matched = true;
            break;
        end
    end
    keep(i) = matched;
end

b = b_in(keep,:);
s = s_in(keep,:);

% update memory with CURRENT (not gated) or gated?
% use current raw to confirm next frame, not gated
b_prev = b_in;
s_prev = s_in;

end

function v = local_iou_xywh(a,b)
% a,b: [x y w h]
ax1=a(1); ay1=a(2); ax2=a(1)+a(3); ay2=a(2)+a(4);
bx1=b(1); by1=b(2); bx2=b(1)+b(3); by2=b(2)+b(4);

ix1=max(ax1,bx1); iy1=max(ay1,by1);
ix2=min(ax2,bx2); iy2=min(ay2,by2);

iw=max(0,ix2-ix1); ih=max(0,iy2-iy1);
inter=iw*ih;

areaA=max(0,ax2-ax1)*max(0,ay2-ay1);
areaB=max(0,bx2-bx1)*max(0,by2-by1);
union=areaA+areaB-inter;

if union<=0
    v=0;
else
    v=inter/union;
end
end
