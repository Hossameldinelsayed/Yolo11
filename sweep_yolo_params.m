function sweep_yolo_params()
% Sweep score & IoU thresholds to find best F1 for YOLOv11
startup_yolo_params();

scoreList = 0.40:0.02:0.60;
iouList   = 0.40:0.05:0.70;
topK      = 15;
stopT     = 3;

best.F1 = -inf; best.row = [NaN NaN];
k = 0;
for s = scoreList
  for iou = iouList
    k = k + 1;
    R = local_eval_metrics("YOLOv11", stopT, s, iou, topK);
    fprintf('%3d) thr=%.2f  IoU=%.2f  F1=%.3f  (TP=%d FP=%d FN=%d)\\n', ...
            k, s, iou, R.F1, R.TP, R.FP, R.FN);
    if R.F1 > best.F1
        best = R; best.row = [s iou];
    end
  end
end
fprintf('Best combo: scoreThr=%.2f, iou=%.2f, F1=%.3f\\n',best.row(1),best.row(2),best.F1);
assignin('base','y11_scoreThr',single(best.row(1)));
assignin('base','y11_nmsIou',best.row(2));
assignin('base','y11_topK',int32(15));
end

function R = local_eval_metrics(variant, stopTime, scoreThr, iou, topK)
    assignin('base','detectorVariant',string(variant));
    assignin('base','y11_scoreThr',single(scoreThr));
    assignin('base','y11_nmsIou',iou);
    assignin('base','y11_topK',int32(topK));

mdl = 'HighwayLaneFollowingTestBench_y11';
set_param(mdl,'FastRestart','off','SimulationMode','Normal');
refs = find_system(mdl,'BlockType','ModelReference');
for ii=1:numel(refs), set_param(refs{ii},'SimulationMode','Normal'); end
set_param(mdl,'StopTime',num2str(stopTime),'SimulationCommand','update');
simOut  = sim(mdl,'ReturnWorkspaceOutputs','on');
logsout = simOut.logsout;

TP = sum(logsout.get('True Positives Boxes').Values.Data);
FP = sum(logsout.get('False Positives Boxes').Values.Data);
FN = sum(logsout.get('False Negatives Boxes').Values.Data);

prec = TP / max(TP+FP,eps);
rec  = TP / max(TP+FN,eps);
F1   = 2*prec*rec / max(prec+rec,eps);
R = table(TP,FP,FN,prec,rec,F1);
end
