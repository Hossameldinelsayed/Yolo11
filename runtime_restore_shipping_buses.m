% runtime_restore_shipping_buses.m
% Runtime-only restore to SHIPPING canonical bus types (NO saving models)

projHLF = "C:\Users\Hossa\Documents\MATLAB\Examples\R2024b\autonomous_control\HighwayLaneFollowingExample9\HighwayLaneFollowing";
projFVS = "C:\Users\Hossa\Documents\MATLAB\Examples\R2024b\autonomous_control\HighwayLaneFollowingExample9\FVSensorFusion\Algorithm";

% 0) Go to project + paths
cd(projHLF);
addpath(genpath(projHLF));
addpath(genpath(projFVS));

% 1) Clean ONLY stale bus vars that cause "Incompatible bus type"
evalin("base","clearvars BusJPDA_Out BusJPDA_Tracks BusTrackerJPDA BusTrackerJPDATracks BusTrackerJPDA*");

% 2) Load shipping workspace (brings canonical buses + params)
load(fullfile(projHLF,"HighwayLaneWorkspace_fromShipping.mat"));  % defines BusTrackerJPDA, BusTrackerJPDATracks

% 3) Load the ACTUAL referenced model file (avoid shadowed copies)
load_system(fullfile(projFVS,"ForwardVehicleSensorFusion.slx"));

% 4) Force JPDA tracker to use SHIPPING bus names (so output matches Decision Logic expectations)
set_param("ForwardVehicleSensorFusion/JPDA Tracker", ...
    "BusNameSource","Property", ...
    "BusName","BusTrackerJPDA", ...
    "BusName2Source","Property", ...
    "BusName2","BusTrackerJPDATracks");

% 5) Hidden Outport requirement: Confirmed Tracks must have an explicit Bus datatype
set_param("ForwardVehicleSensorFusion/Confirmed Tracks","OutDataTypeStr","Bus: BusTrackerJPDA");

% 6) Fix Decision Logic Tracks input to the SAME shipping bus (so Find Lead Car sees NumTracks/Tracks)
load_system("LaneFollowingDecisionLogic");
blk = find_system("LaneFollowingDecisionLogic","BlockType","Inport","Name","Tracks");
for k = 1:numel(blk)
    set_param(blk{k},"OutDataTypeStr","Bus: BusTrackerJPDA");
end

% 7) Compile referenced model first (fast isolation), then main model
set_param("ForwardVehicleSensorFusion","SimulationCommand","update");
load_system("HighwayLaneFollowingTestBench_y11");
set_param("HighwayLaneFollowingTestBench_y11","SimulationCommand","update");

disp("OK: Runtime restored SHIPPING buses (BusTrackerJPDA) for JPDA->ConfirmedTracks->DecisionLogic. No models were saved.");