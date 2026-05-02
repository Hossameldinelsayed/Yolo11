%% Clean run for YOLOv11 Lane Following (30s)

% REQUIRED: always run setup
helperSLHighwayLaneFollowingSetup( ...
    "scenarioFcnName","scenario_LFACC_03_Curve_StopnGo", ...
    "detectorVariantName","YOLOv2");

% switch detector variant to YOLOv11 AFTER setup
% set_param("HighwayLaneFollowingTestBench_y11/Detector Variant","LabelModeActiveChoice","YOLOv11");


% Run simulation
simOut = sim("HighwayLaneFollowingTestBench_y11","StopTime","30");

% Extract detection metrics (from logs)
if isprop(simOut,'logsout') && ~isempty(simOut.logsout)
    try
        det = simOut.logsout.get("vehicle_detections").Values;
    catch
        det = [];
    end
else
    det = [];
end

% Print summary if available
if ~isempty(det)
    fprintf("Simulation finished. Detections available.\n");
else
    fprintf("Simulation finished. No detection log found.\n");
end
