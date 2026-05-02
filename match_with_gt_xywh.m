function [TP,FP,FN] = match_with_gt_xywh(B, S, GT, iouThr, scoreThr)
% B: [N x 4] xywh  (pixels)
% S: [N x 1] scores
% GT: [M x 4] xywh (pixels)

if nargin<4, iouThr = 0.5; end
if nargin<5, scoreThr = 0.10; end

B = double(B); S = double(S(:));
GT = double(GT);

keep = S >= scoreThr & all(isfinite(B),2);
B = B(keep,:); S = S(keep);

% remove zero boxes
B = B(B(:,3)>1 & B(:,4)>1,:);

M = size(GT,1);
usedGT = false(M,1);
TP = 0; FP = 0;

for i=1:size(B,1)
    bestIou = 0; bestJ = 0;
    for j=1:M
        if usedGT(j), continue; end
        iou = bbox_iou_xywh(B(i,:), GT(j,:));
        if iou > bestIou
            bestIou = iou; bestJ = j;
        end
    end
    if bestIou >= iouThr
        TP = TP + 1;
        usedGT(bestJ) = true;
    else
        FP = FP + 1;
    end
end

FN = sum(~usedGT);
end
