%% sweep_relVel_gate.m
mdl = 'HighwayLaneFollowingTestBench_y11';

Gate.collision_must_be_zero = true;
Gate.min_ego_floor     = 8.0;
Gate.min_relDist_floor = 20.0;
Gate.worstF1_floor     = 0.68;
Gate.meanF1_floor      = 0.72;

relDistThr = 48.0;
relVelList = (-1.25:-0.25:-2.50)';

numRuns = 3;
H = 10;
brakeAccThr = -0.5;

AllRows = [];

for c = 1:numel(relVelList)
    relVelThr = relVelList(c);

    F1s = zeros(numRuns,1);
    Coll = zeros(numRuns,1);
    MinE = zeros(numRuns,1);
    MinD = zeros(numRuns,1);

    for r = 1:numRuns
        simOut = sim(mdl,'ReturnWorkspaceOutputs','on');
        L = simOut.logsout;

        ego    = squeeze(L.get('ego_velocity').Values.Data);         ego = ego(:);
        rd     = squeeze(L.get('relative_distance').Values.Data);    rd  = rd(:);
        rv     = squeeze(L.get('relative_velocity').Values.Data);    rv  = rv(:);
        hw     = squeeze(L.get('headway').Values.Data);              hw  = hw(:); %#ok<NASGU>
        ego_ax = squeeze(L.get('ego_acceleration').Values.Data);     ego_ax = ego_ax(:);

        n = min([numel(ego), numel(rd), numel(rv), numel(hw), numel(ego_ax)]);
        ego = ego(1:n); rd = rd(1:n); rv = rv(1:n); ego_ax = ego_ax(1:n);

        valid = isfinite(rd) & isfinite(rv) & (rd < 900) & (rv < 900);
        ego = ego(valid); rd = rd(valid); rv = rv(valid); ego_ax = ego_ax(valid);

        n = numel(ego);
        y = zeros(n,1);
        for k = 1:max(0,n-H)
            y(k) = any(ego_ax(k+1:k+H) < brakeAccThr);
        end

        yhat = (rv <= relVelThr) & (rd <= relDistThr);

        TP = sum((yhat==1) & (y==1));
        FP = sum((yhat==1) & (y==0));
        FN = sum((yhat==0) & (y==1));

        P  = TP / max(TP+FP,1);
        R  = TP / max(TP+FN,1);
        F1 = 2*P*R / max(P+R,eps);

        F1s(r)  = F1;
        Coll(r) = L.get('collision').Values.Data(end);
        MinE(r) = min(ego,[],'omitnan');
        MinD(r) = min(rd,[],'omitnan');
    end

    WorstF1 = min(F1s);
    MeanF1  = mean(F1s);
    AllCollisionZero = all(Coll == 0);
    MinEgoOK = all(MinE >= Gate.min_ego_floor);
    MinRelDistOK = all(MinD >= Gate.min_relDist_floor);

    Pass = true;
    Pass = Pass & (~Gate.collision_must_be_zero || AllCollisionZero);
    Pass = Pass & (WorstF1 >= Gate.worstF1_floor);
    Pass = Pass & (MeanF1  >= Gate.meanF1_floor);
    Pass = Pass & MinEgoOK;
    Pass = Pass & MinRelDistOK;

    AllRows = [AllRows; relVelThr, WorstF1, MeanF1, Pass]; %#ok<AGROW>
end

SweepTbl = array2table(AllRows, ...
    'VariableNames', {'relVelThr','WorstF1','MeanF1','Pass'});

SweepTbl = sortrows(SweepTbl, {'Pass','MeanF1','WorstF1'}, {'descend','descend','descend'});
disp(SweepTbl)