function T = build_learning_augmented_mpc_dataset()
% BUILD_LEARNING_AUGMENTED_MPC_DATASET
% Baseline-safe dataset generator for learning-augmented MPC.
%
% Philosophy:
% - MPC stays the safe core.
% - We do NOT accept labels worse than the stable baseline.
% - If no candidate cleanly beats baseline under safety gates,
%   the stored label is the baseline itself.
%
% Project assumptions already confirmed:
% - Model: HighwayLaneFollowingTestBench_y11
% - Stable baseline after lead-selection + handoff fixes
% - Tunables for Stage 1 only:
%       1) time_gap
%       2) LateralWeight
%
% IMPORTANT:
% 1) Run RESTORE_HLF_SESSION_LATEST before using this file.
% 2) Do not use clear all.
% 3) Do not modify YOLO / JPDA / handoff logic here.
% 4) This file only changes 2 parameters during runs, then rolls back.

    mdl = "HighwayLaneFollowingTestBench_y11";

    % Confirmed paths on this project
    mpcPath       = "LaneFollowingController/MPC Controller/Path Following Control System";
    timeGapBlock  = "LaneFollowingController/MPC Controller/Constant";

    % Stable baseline from project state
    BASE.time_gap       = 1.5;
    BASE.LateralWeight  = 1.1;

    % Replace these numbers with your latest baseline run if you update them later.
    % Current anchors from your direct baseline extraction:
    BASE.ego_mean       = 11.6987;
    BASE.minEgo         = 8.1819;
    BASE.latRMS         = 0.0529;
    BASE.relDistMean    = 31.2221;
    BASE.minRelDist     = 22.0957;
    BASE.relVelMean     = -0.6387;
    BASE.relVelRMS      = 1.8130;
    BASE.targetLostPct  = 5.6478;
    BASE.axRMS          = 0.6057;

    % Stage-1 search grid
grid_time_gap = [1.5 1.7];
grid_lat_w    = [1.1 1.3];

    % Start with one confirmed scenario. Expand later only after sanity check.
    scenarioList = ["scenario_LFACC_03_Curve_StopnGo"];

    % Save current values and rollback automatically
    old.LateralWeight = get_param(mpcPath, "LateralWeight");
    old.TimeGapValue  = get_param(timeGapBlock, "Value");
    cleanupObj = onCleanup(@() rollbackParams(mpcPath, timeGapBlock, old)); %#ok<NASGU>

    rows = struct([]);
    rowIdx = 0;

    for s = 1:numel(scenarioList)
        scenarioName = scenarioList(s);

        % Keep the session clean in the project-approved way
        RESTORE_HLF_SESSION_LATEST;

        % ---------- 1) Run baseline for this scenario ----------
        applyCandidate(mpcPath, timeGapBlock, BASE.time_gap, BASE.LateralWeight);
        simOut_base = sim(mdl, "StopTime", "30", "ReturnWorkspaceOutputs", "on");
        S_base = extractConfirmedSignals(simOut_base);
        M_base = summarizeMetrics(S_base);

        % ---------- 2) Search candidates, but only accept safe winners ----------
        acceptedFound = false;
        bestAcceptedScore = inf;
        bestAcceptedMetrics = [];
        bestAcceptedPair = [BASE.time_gap, BASE.LateralWeight];

        for tg = grid_time_gap
            for lw = grid_lat_w

                applyCandidate(mpcPath, timeGapBlock, tg, lw);
                simOut = sim(mdl, "StopTime", "30", "ReturnWorkspaceOutputs", "on");

                S = extractConfirmedSignals(simOut);
                M = summarizeMetrics(S);

                % Hard gate: reject candidates that are worse than baseline
                isSafe = passesBaselineSafetyGate(M, M_base);

                if ~isSafe
                    continue;
                end

                % Among safe candidates, choose by improvement score
                J = improvementScore(M, M_base);

                if J < bestAcceptedScore
                    acceptedFound = true;
                    bestAcceptedScore = J;
                    bestAcceptedMetrics = M;
                    bestAcceptedPair = [tg, lw];
                end
            end
        end

        % ---------- 3) Labeling policy ----------
        % If no safe winner exists, label stays baseline.
        if acceptedFound
            label_time_gap      = bestAcceptedPair(1);
            label_LateralWeight = bestAcceptedPair(2);
            label_source        = "safe_winner";
            finalMetrics        = bestAcceptedMetrics;
            finalScore          = bestAcceptedScore;
        else
            label_time_gap      = BASE.time_gap;
            label_LateralWeight = BASE.LateralWeight;
            label_source        = "baseline_fallback";
            finalMetrics        = M_base;
            finalScore          = 0;
        end

        % ---------- 4) State summary X ----------
        % For Stage 1 we use confirmed project signals only
        rowIdx = rowIdx + 1;
        rows(rowIdx).scenario_name        = string(scenarioName);

        rows(rowIdx).ego_velocity_mean    = M_base.egoMean;
        rows(rowIdx).ego_velocity_min     = M_base.minEgo;
        rows(rowIdx).lateral_dev_rms      = M_base.latRMS;
        rows(rowIdx).rel_dist_mean        = M_base.relDistMean;
        rows(rowIdx).rel_dist_min         = M_base.minRelDist;
        rows(rowIdx).rel_vel_mean         = M_base.relVelMean;
        rows(rowIdx).rel_vel_rms          = M_base.relVelRMS;
        rows(rowIdx).target_lost_pct      = M_base.targetLostPct;
        rows(rowIdx).ax_rms               = M_base.axRMS;

        % ---------- 5) Label Y ----------
        rows(rowIdx).best_time_gap        = label_time_gap;
        rows(rowIdx).best_LateralWeight   = label_LateralWeight;
        rows(rowIdx).label_source         = string(label_source);
        rows(rowIdx).accepted_score       = finalScore;

        % ---------- 6) Store chosen-run metrics for traceability ----------
        rows(rowIdx).chosen_ego_mean      = finalMetrics.egoMean;
        rows(rowIdx).chosen_min_ego       = finalMetrics.minEgo;
        rows(rowIdx).chosen_lat_rms       = finalMetrics.latRMS;
        rows(rowIdx).chosen_relDist_mean  = finalMetrics.relDistMean;
        rows(rowIdx).chosen_min_relDist   = finalMetrics.minRelDist;
        rows(rowIdx).chosen_relVel_mean   = finalMetrics.relVelMean;
        rows(rowIdx).chosen_relVel_rms    = finalMetrics.relVelRMS;
        rows(rowIdx).chosen_targetLostPct = finalMetrics.targetLostPct;
        rows(rowIdx).chosen_ax_rms        = finalMetrics.axRMS;
    end

    T = struct2table(rows);

    stamp = string(datetime("now","Format","yyyyMMdd_HHmmss"));
    save("learning_augmented_mpc_dataset_" + stamp + ".mat", "T");
    writetable(T, "learning_augmented_mpc_dataset_" + stamp + ".csv");

    disp(T);
end

% ========================= Helpers =========================

function applyCandidate(mpcPath, timeGapBlock, tg, lw)
    set_param(timeGapBlock, "Value", num2str(tg, '%.6g'));
    set_param(mpcPath, "LateralWeight", num2str(lw, '%.6g'));
end

function S = extractConfirmedSignals(simOut)
    L = simOut.logsout;

    S.collision  = getDataSafe(L, "collision");
    S.ego_v      = getDataSafe(L, "ego_velocity");
    S.lat_dev    = getDataSafe(L, "lateral_deviation");
    S.rd         = getDataSafe(L, "relative_distance");
    S.rv         = getDataSafe(L, "relative_velocity");
    S.ax         = getDataSafe(L, "longitudinal_acceleration");
    S.time_gap   = getDataSafe(L, "time_gap");   %#ok<NASGU>
    S.headway    = getDataSafe(L, "headway");    %#ok<NASGU>

    % Confirmed masking from your project notes
    S.valid = (S.rd < 900) & (S.rv < 900);
    S.target_lost_flag = ~S.valid;
end

function M = summarizeMetrics(S)
    vmask = S.valid;
    rd = S.rd(vmask);
    rv = S.rv(vmask);

    M.hasCollision   = any(S.collision > 0);

    M.egoMean        = mean(S.ego_v, "omitnan");
    M.minEgo         = min(S.ego_v, [], "omitnan");
    M.latRMS         = rmsSafe(S.lat_dev);
    M.axRMS          = rmsSafe(S.ax);

    if isempty(rd)
        M.relDistMean = inf;
        M.minRelDist  = -inf;
    else
        M.relDistMean = mean(rd, "omitnan");
        M.minRelDist  = min(rd, [], "omitnan");
    end

    if isempty(rv)
        M.relVelMean  = inf;
        M.relVelRMS   = inf;
    else
        M.relVelMean  = mean(rv, "omitnan");
        M.relVelRMS   = rmsSafe(rv);
    end

    M.targetLostPct  = 100 * mean(S.target_lost_flag, "omitnan");
end

function tf = passesBaselineSafetyGate(M, B)
% Candidate must NOT be worse than baseline on key safety metrics.
% Small numerical tolerance added so tiny noise does not reject everything.

    tol.minEgo        = 0.05;
    tol.minRelDist    = 0.20;
    tol.relVelRMS     = 0.05;
    tol.targetLostPct = 0.20;
    tol.collision     = 0;

    tf = true;

    if M.hasCollision > B.hasCollision + tol.collision
        tf = false; return;
    end
    if M.minEgo < B.minEgo - tol.minEgo
        tf = false; return;
    end
    if M.minRelDist < B.minRelDist - tol.minRelDist
        tf = false; return;
    end
    if M.relVelRMS > B.relVelRMS + tol.relVelRMS
        tf = false; return;
    end
    if M.targetLostPct > B.targetLostPct + tol.targetLostPct
        tf = false; return;
    end
end

function J = improvementScore(M, B)
% Used ONLY after passing safety gate.
% Lower is better.

    dLat   = M.latRMS       - B.latRMS;
    dAx    = M.axRMS        - B.axRMS;
    dDist  = -(M.relDistMean - B.relDistMean);  % prefer larger mean distance slightly
    dRV    = M.relVelRMS    - B.relVelRMS;
    dLost  = M.targetLostPct - B.targetLostPct;

    J = 1000*dLat + 100*dAx + 50*dRV + 50*dLost + 5*dDist;
end

function x = getDataSafe(logsoutObj, name)
    sig = logsoutObj.get(name);
    assert(~isempty(sig), "Missing logsout signal: %s", name);
    x = squeeze(sig.Values.Data);
    x = double(x(:));
end

function r = rmsSafe(x)
    x = double(x(:));
    if isempty(x)
        r = inf;
    else
        r = sqrt(mean(x.^2, "omitnan"));
    end
end

function rollbackParams(mpcPath, timeGapBlock, old)
    try
        set_param(mpcPath, "LateralWeight", old.LateralWeight);
    catch
    end
    try
        set_param(timeGapBlock, "Value", old.TimeGapValue);
    catch
    end
end