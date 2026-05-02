function init_lane_following_project()

cd("C:\Users\Hossa\Documents\MATLAB\Examples\R2024b\autonomous_control\HighwayLaneFollowingExample9\HighwayLaneFollowing");
addpath(genpath(pwd));

% Clear ONLY stale JPDA-related vars (no clear all)
evalin("base","clearvars BusJPDA_Out BusJPDA_Tracks BusTrackerJPDA BusTrackerJPDATracks BusTrackerJPDA* BusRadarDetectionsObjectAttributes");
rehash;

% Restore shipping buses/params
p = slproject.getCurrentProject();
shipMat = fullfile(p.RootFolder,"HighwayLaneWorkspace_fromShipping.mat");
load(shipMat);

% Rebuild scenario params
helperSLHighwayLaneFollowingSetup( ...
    "scenarioFcnName","scenario_LFACC_03_Curve_StopnGo", ...
    "detectorVariantName","YOLOv2");

% Apply permanent JPDA fix
fix_jpda_bus_mismatch("model","HighwayLaneFollowingTestBench_y11");

% Compile once
set_param("HighwayLaneFollowingTestBench_y11","SimulationCommand","update");

end