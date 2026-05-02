function res = eval_raw_detector(B, S, GT, iouThr, scoreThr)
% B: [N x 4 x T]  XYWH
% S: [N x T] or [N x C x T]
% GT:[M x 4 x T]  XYWH

if nargin<4, iouThr = 0.5; end
if nargin<5, scoreThr = 0.1; end

% collapse class-scores لو موجودة
if ndims(S)==3
    S = squeeze(max(S,[],2));   % [N x T]
end

T = size(B,3);
TP=0; FP=0; FN=0;

for t=1:T
    Bt = squeeze(B(:,:,t));
    St = squeeze(S(:,t));
    Gt = squeeze(GT(:,:,t));

    % keep valid det
    detKeep = (St >= scoreThr) & all(Bt(:,3:4)>0,2);
    Bt = Bt(detKeep,:);  St = St(detKeep);

    % keep valid GT
    gtKeep = all(Gt(:,3:4)>0,2);
    Gt = Gt(gtKeep,:);

    nD = size(Bt,1); nG = size(Gt,1);
    if nD==0
        FN = FN + nG; 
        continue
    end
    if nG==0
        FP = FP + nD; 
        continue
    end

    usedG = false(nG,1);
    % greedy match by best IoU لكل detection
    for i=1:nD
        bi = Bt(i,:);
        bestIoU = -inf; bestJ = 0;
        for j=1:nG
            if usedG(j), continue; end
            ij = bbox_iou_xywh(bi, Gt(j,:));
            if ij > bestIoU
                bestIoU = ij; bestJ = j;
            end
        end
        if bestIoU >= iouThr
            TP = TP + 1;
            usedG(bestJ) = true;
        else
            FP = FP + 1;
        end
    end
    FN = FN + sum(~usedG);
end

Prec = TP/(TP+FP+eps);
Rec  = TP/(TP+FN+eps);
F1   = 2*Prec*Rec/(Prec+Rec+eps);

res = struct("TP",TP,"FP",FP,"FN",FN, ...
             "Precision",Prec,"Recall",Rec,"F1",F1, ...
             "IoUThr",iouThr,"ScoreThr",scoreThr);
end

function iou = bbox_iou_xywh(b1,b2)
% b = [x y w h]
x1 = max(b1(1), b2(1));
y1 = max(b1(2), b2(2));
x2 = min(b1(1)+b1(3), b2(1)+b2(3));
y2 = min(b1(2)+b1(4), b2(2)+b2(4));
iw = max(0, x2-x1);
ih = max(0, y2-y1);
inter = iw*ih;
a1 = max(0,b1(3))*max(0,b1(4));
a2 = max(0,b2(3))*max(0,b2(4));
iou = inter / (a1 + a2 - inter + eps);
end
