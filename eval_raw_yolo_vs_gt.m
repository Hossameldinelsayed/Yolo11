function res = eval_raw_yolo_vs_gt(B_xywh, S, GT_xywh, iouThr, scoreThr)
% eval_raw_yolo_vs_gt
% B_xywh: [Nb x 4 x T]  (x y w h) pixels
% S     : [Nb x T]      scores
% GT_xywh: [Ng x 4 x T] (x y w h) pixels
% iouThr: e.g. 0.5
% scoreThr: e.g. 0.1
%
% returns struct res with TP,FP,FN,Prec,Rec,F1

if nargin < 4, iouThr = 0.5; end
if nargin < 5, scoreThr = 0.10; end

B_xywh  = double(B_xywh);
S       = double(S);
GT_xywh = double(GT_xywh);

T = size(B_xywh,3);
TP = 0; FP = 0; FN = 0;

for k = 1:T
    Bk = squeeze(B_xywh(:,:,k));     % [Nb x 4]
    Sk = squeeze(S(:,k));           % [Nb x 1]
    Gk = squeeze(GT_xywh(:,:,k));   % [Ng x 4]

    % keep valid GT rows (w,h>0)
    gkeep = (Gk(:,3) > 0) & (Gk(:,4) > 0);
    Gk = Gk(gkeep,:);

    % keep detections above threshold
    dkeep = (Sk >= scoreThr);
    Bk = Bk(dkeep,:);
    Sk = Sk(dkeep);

    % if no GT
    if isempty(Gk)
        FP = FP + size(Bk,1);
        continue;
    end

    % if no detections
    if isempty(Bk)
        FN = FN + size(Gk,1);
        continue;
    end

    % greedy match by score desc
    [~,ord] = sort(Sk,'descend');
    Bk = Bk(ord,:);

    usedGT = false(size(Gk,1),1);

    for i = 1:size(Bk,1)
        bi = Bk(i,:);
        bestIoU = -inf;
        bestJ = 0;

        for j = 1:size(Gk,1)
            if usedGT(j), continue; end
            iou = bbox_iou_xywh(bi, Gk(j,:));
            if iou > bestIoU
                bestIoU = iou;
                bestJ = j;
            end
        end

        if bestIoU >= iouThr && bestJ > 0
            TP = TP + 1;
            usedGT(bestJ) = true;
        else
            FP = FP + 1;
        end
    end

    FN = FN + sum(~usedGT);
end

Prec = TP / max(TP + FP, 1);
Rec  = TP / max(TP + FN, 1);
F1   = 2*Prec*Rec / max(Prec + Rec, eps);

res = struct('TP',TP,'FP',FP,'FN',FN,'Precision',Prec,'Recall',Rec,'F1',F1, ...
             'IoUThr',iouThr,'ScoreThr',scoreThr);
end

function iou = bbox_iou_xywh(b1, b2)
% b1,b2: [x y w h]
x1 = b1(1); y1 = b1(2); w1 = b1(3); h1 = b1(4);
x2 = b2(1); y2 = b2(2); w2 = b2(3); h2 = b2(4);

ax1 = x1; ay1 = y1; ax2 = x1 + w1; ay2 = y1 + h1;
bx1 = x2; by1 = y2; bx2 = x2 + w2; by2 = y2 + h2;

ix1 = max(ax1,bx1);
iy1 = max(ay1,by1);
ix2 = min(ax2,bx2);
iy2 = min(ay2,by2);

iw = max(ix2-ix1, 0);
ih = max(iy2-iy1, 0);

inter = iw*ih;
areaA = max(w1,0)*max(h1,0);
areaB = max(w2,0)*max(h2,0);
union = areaA + areaB - inter;

iou = inter / max(union, eps);
end
