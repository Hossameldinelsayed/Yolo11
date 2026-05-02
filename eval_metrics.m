function [TP,FP,FN,Prec,Rec,F1] = eval_metrics(scoreThr, nmsIou, stopTime)
% Auto-sets YOLOv11 post-proc params, runs a short Simulink sim, returns metrics.
if nargin<3, stopTime = 5; end

assignin('base','yoloScoreThr',scoreThr);
assignin('base','yoloNmsIou',  nmsIou);
assignin('base','yoloTopK',    15);

mdl = 'HighwayLaneFollowingTestBench';
open_system(mdl);
set_param(mdl,'FastRestart','off','StopTime',num2str(stopTime));
set_param(mdl,'SimulationCommand','update');
simOut  = sim(mdl,"ReturnWorkspaceOutputs","on");
logsout = simOut.logsout;

TP = sum(logsout.get("True Positives Boxes").Values.Data);
FP = sum(logsout.get("False Positives Boxes").Values.Data);
FN = sum(logsout.get("False Negatives Boxes").Values.Data);

Prec = TP / max(TP+FP,eps);
Rec  = TP / max(TP+FN,eps);
F1   = 2*Prec*Rec / max(Prec+Rec,eps);
end
