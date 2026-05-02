%% eval_brake_rule_gate.m
% Final OFFLINE evaluator for current brake-risk supervisor
% Uses existing T, T2, T3 already in workspace
% No new files, no new sim runs

assert(exist('T','var')==1  && istable(T),  'T missing');
assert(exist('T2','var')==1 && istable(T2), 'T2 missing');
assert(exist('T3','var')==1 && istable(T3), 'T3 missing');

C = brake_risk_supervisor();

Runs  = {T, T2, T3};
Names = ["Run1"; "Run2"; "Run3"];

Out = zeros(3,7);

for r = 1:3
    X = Runs{r};

    yhat = false(height(X),1);
    for k = 1:height(X)
        yhat(k) = brake_risk_supervisor(X.rel_dist(k), X.rel_vel(k), C);
    end

    TP = sum((yhat==1) & (X.y_brake_1s==1));
    FP = sum((yhat==1) & (X.y_brake_1s==0));
    FN = sum((yhat==0) & (X.y_brake_1s==1));

    P  = TP / max(TP+FP,1);
    R  = TP / max(TP+FN,1);
    F1 = 2*P*R / max(P+R,eps);

    k_flag  = find(yhat, 1, 'first');
    k_brake = find(X.y_brake_1s == 1, 1, 'first');
    leadSamples = k_brake - k_flag;

    Out(r,:) = [height(X), sum(X.y_brake_1s==1), sum(yhat==1), P, R, F1, leadSamples];
end

FinalTbl = array2table(Out, ...
    'VariableNames', {'N','TrueBrakePos','PredBrakePos','Precision','Recall','F1','LeadSamples'});
FinalTbl.Run = Names;
FinalTbl = movevars(FinalTbl,'Run','Before','N');

Summary = table( ...
    min(FinalTbl.F1), ...
    mean(FinalTbl.F1), ...
    min(FinalTbl.LeadSamples), ...
    'VariableNames', {'WorstF1','MeanF1','WorstLeadSamples'});

disp(C)
disp(FinalTbl)
disp(Summary)