%RUN_COMPARE_BASELINE_VS_AI Compare baseline vs AI weights using MW helper plots

mpcverbosity("off");

tb   = "HighwayLaneFollowingTestBench_y11";   % simulation model
ctrl = "LaneFollowingController";            % controller model (contains MPC)

mpcBlk = "MPC Controller/Path Following Control System/MPC Controllers/" + ...
         "Path Following Controller with Spacing Control/Adaptive MPC Controller";

% same scenario
helperSLHighwayLaneFollowingSetup("scenarioFcnName","scenario_LFACC_03_Curve_StopnGo");

% load models
if ~bdIsLoaded(tb),   load_system(tb);   end
if ~bdIsLoaded(ctrl), load_system(ctrl); end

% snapshot baseline weights (from controller model)
baseW = snapshotWeights(ctrl, mpcBlk);

% ---- Run BASELINE
applyWeights(ctrl, mpcBlk, baseW);
simOut_base  = sim(tb);
logsout_base = localGetLogsout(simOut_base, tb);

time_gap = 1.2;          % seconds (اختار 1.2 كبداية)
default_spacing = 5;     % meters (standstill distance)
hFigLong_base = helperPlotLFLongitudinalResults(logsout_base, time_gap, default_spacing);
hFigLat_base  = helperPlotLFLateralResults(logsout_base);

% ---- Run AI
aiW = baseW;
aiW.Wy(3)  = 1.9454;
aiW.Wdu(2) = 0.0101;

applyWeights(ctrl, mpcBlk, aiW);
simOut_ai  = sim(tb);
logsout_ai = localGetLogsout(simOut_ai, tb);

hFigLong_ai = helperPlotLFLongitudinalResults(logsout_ai, time_gap, default_spacing);
hFigLat_ai  = helperPlotLFLateralResults(logsout_ai);

save("mpc_baseline_vs_ai_helpers.mat","baseW","aiW","logsout_base","logsout_ai");
disp("DONE: saved mpc_baseline_vs_ai_helpers.mat");
function logsout = localGetLogsout(simOut, mdl)
% Try all common ways to obtain logsout

    % 1) SimulationOutput.logsout
    try
        if isa(simOut,'Simulink.SimulationOutput')
            logsout = simOut.get('logsout');
            if ~isempty(logsout), return; end
        end
    catch
    end

    % 2) simOut.logsout if it's a struct
    try
        if isstruct(simOut) && isfield(simOut,'logsout')
            logsout = simOut.logsout;
            if ~isempty(logsout), return; end
        end
    catch
    end

    % 3) Base workspace logsout
    try
        logsout = evalin('base','logsout');
        if ~isempty(logsout), return; end
    catch
    end

    % 4) Dataset logging name from model config
    try
        dsName = get_param(mdl,'DatasetLoggingName');
        logsout = evalin('base', dsName);
        if ~isempty(logsout), return; end
    catch
    end

    error("Could not obtain logsout. Enable Signal Logging or Dataset logging in model '%s'.", mdl);
end
