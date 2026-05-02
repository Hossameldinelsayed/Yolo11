function [Boxes, Scores] = yolo11_fixed_outputs(Frame)
%#codegen
% Codegen-safe YOLOv11 wrapper.
% - Calls yolo11_detect_entry(Frame) -> [B,S]
% - هنا B راجع pixel [x y w h] على نفس Frame (من yolo11_py_detect_entry)
% - نعمل cleaning + clamp + threshold + NMS + Top-K
%
% Outputs:
%   Boxes  [15x4] double  [x y w h] pixels
%   Scores [15x1] single

% -------------------------------------------------------------------------
% knobs (best config من الـ grid search)
% -------------------------------------------------------------------------
MAX_DET  = 15;
scoreThr = single(0.40);   % confidence threshold (tuned)
nmsIou   = 0.50;           % IoU for NMS (tuned)
topK     = 10;             % max detections (tuned)

% outputs
Boxes  = zeros(MAX_DET,4,'double');
Scores = zeros(MAX_DET,1,'single');

% -------------------------------------------------------------------------
% 1) Call detector entry (MATLAB wrapper around Python)
% -------------------------------------------------------------------------
[B, S] = yolo11_detect_entry(Frame);
if isempty(B)
    return;
end

% -------------------------------------------------------------------------
% 2) Coerce to numeric, basic cleaning
% -------------------------------------------------------------------------
B = double(B(:,1:4));            % Nx4 boxes (already pixel [x y w h])
S = single(S(:));                % Nx1 scores

if size(B,1) ~= numel(S)
    S = single(ones(size(B,1),1));   % fallback لو حصل mismatch
end

good = all(isfinite(B),2) & isfinite(S);
B    = B(good,:);
S    = S(good);

if isempty(B)
    return;
end

% -------------------------------------------------------------------------
% 3) B already pixel XYWH على Frame (no unletterbox)
% -------------------------------------------------------------------------
[H,W,~] = size(Frame); %#ok<ASGLU>
% ملناش دعوة بـ netSize هنا، كل الشغل اتعمل في yolo11_py_detect_entry

% -------------------------------------------------------------------------
% 4) Clamp to image bounds (safety)
% -------------------------------------------------------------------------
B = round(B);
B(:,3) = max(B(:,3), 1);   % w
B(:,4) = max(B(:,4), 1);   % h

B(:,1) = min(max(B(:,1), 1),   W-1);   % x
B(:,2) = min(max(B(:,2), 1),   H-1);   % y
B(:,3) = min(B(:,3), W - B(:,1));
B(:,4) = min(B(:,4), H - B(:,2));

B(:,3) = max(B(:,3), 1);
B(:,4) = max(B(:,4), 1);

if isempty(B)
    return;
end

% -------------------------------------------------------------------------
% 5) Score threshold
% -------------------------------------------------------------------------
keep = (S >= scoreThr);
B    = B(keep,:);
S    = S(keep);

if isempty(B)
    return;
end

% -------------------------------------------------------------------------
% 6) NMS (custom, codegen-safe) on XYWH boxes
% -------------------------------------------------------------------------
keepIdx = localNMS_xywh(B, double(S), nmsIou);  % logical mask
B       = B(keepIdx,:);
S       = S(keepIdx);

if isempty(B)
    return;
end

% -------------------------------------------------------------------------
% 7) Top-K
% -------------------------------------------------------------------------
K = min([size(B,1), topK, MAX_DET]);
if K > 0
    [~,ord]    = sort(double(S),'descend');
    ord        = ord(1:K);
    Boxes(1:K,:) = B(ord,:);
    Scores(1:K)  = S(ord);
end

end % function yolo11_fixed_outputs

% =====================================================================
%                        local functions
% =====================================================================

function keep = localNMS_xywh(b, score, iouThr)
% b: Nx4 [x y w h], score: Nx1 double, return logical keep mask (Nx1)

N    = size(b,1);
keep = false(N,1);
if N == 0
    return;
end

% sort by score desc
[~, ord]   = sort(score, 'descend');
suppressed = false(N,1);

for ii = 1:N
    i = ord(ii);
    if suppressed(i)
        continue;
    end

    keep(i) = true;
    bi  = b(i,:);
    xi1 = bi(1); yi1 = bi(2); wi = bi(3); hi = bi(4);
    xi2 = xi1 + wi; yi2 = yi1 + hi;
    area_i = wi * hi;

    for jj = ii+1:N
        j = ord(jj);
        if suppressed(j)
            continue;
        end

        bj  = b(j,:);
        xj1 = bj(1); yj1 = bj(2); wj = bj(3); hj = bj(4);
        xj2 = xj1 + wj; yj2 = yj1 + hj;

        xx1 = max(xi1, xj1);
        yy1 = max(yi1, yj1);
        xx2 = min(xi2, xj2);
        yy2 = min(yi2, yj2);

        w = xx2 - xx1;
        h = yy2 - yy1;

        if w <= 0 || h <= 0
            overlap = 0.0;
        else
            inter   = w * h;
            area_j  = wj * hj;
            unionA  = area_i + area_j - inter;
            if unionA <= 0
                overlap = 0.0;
            else
                overlap = inter / unionA;
            end
        end

        if overlap > iouThr
            suppressed(j) = true;
        end
    end
end

end
