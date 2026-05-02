function [TP, FP, FN] = match_with_gt(B, S, GT, iouThr, scoreThr)
% B : [N x 4] predicted boxes [x y w h]
% S : [N x 1] scores
% GT: [M x 4] ground-truth boxes [x y w h]
% iouThr  : IoU threshold (مثلاً 0.5)
% scoreThr: score threshold (مثلاً 0.1)

% فلترة بالـ score
keep = S >= scoreThr;
B = B(keep,:);
S = S(keep,:);

N = size(B,1);
M = size(GT,1);

if N == 0
    TP = 0;
    FP = 0;
    FN = M;
    return;
end

if M == 0
    TP = 0;
    FP = N;
    FN = 0;
    return;
end

matchedGT = false(M,1);
TP = 0;
FP = 0;

for i = 1:N
    bi = B(i,:);
    bestIoU = 0;
    bestGT = 0;

    for j = 1:M
        if matchedGT(j), continue; end
        iou = bbox_iou(bi, GT(j,:));
        if iou > bestIoU
            bestIoU = iou;
            bestGT = j;
        end
    end

    if bestIoU >= iouThr
        TP = TP + 1;
        matchedGT(bestGT) = true;
    else
        FP = FP + 1;
    end
end

FN = sum(~matchedGT);
end
