clc;

% Open project the official way
openProject("HighwayLaneFollowing");
p = slproject.getCurrentProject();
cd(p.RootFolder);

% Load shipping workspace (restores buses/params)
shipMat = fullfile(p.RootFolder, "HighwayLaneWorkspace_fromShipping.mat");
assert(isfile(shipMat), "Missing shipping workspace MAT: %s", shipMat);
load(shipMat);

% Clear only stale JPDA/bus variables - never clear all
evalin("base","clearvars BusJPDA_Out BusJPDA_Tracks BusTrackerJPDA BusTrackerJPDATracks BusTrackerJPDA1 BusTrackerJPDA2 BusTrackerJPDA3 BusRadarDetectionsObjectAttributes");

% Re-run project init / permanent fix if available
if exist("init_lane_following_project","file")
    init_lane_following_project;
elseif exist("fix_jpda_bus_mismatch","file")
    fix_jpda_bus_mismatch;
end

% Restore detector/session knobs you want as default every restart
assignin("base","detectorVariant","YOLO11");
assignin("base","y11_pyConf",0.20);
assignin("base","y11_minSide",20);
assignin("base","yoloScoreThr",0.40);
assignin("base","yoloNmsIou",0.50);
assignin("base","yoloTopK",15);

% Re-apply current accepted MPC baseline
mpcPath = "LaneFollowingController/MPC Controller/Path Following Control System";
set_param(mpcPath,"DefaultSpacing","10");
set_param(mpcPath,"MinSteering","-0.26");
set_param(mpcPath,"MaxSteering","0.26");
set_param(mpcPath,"MinAcceleration","-3");
set_param(mpcPath,"MaxAcceleration","2");
set_param(mpcPath,"LongWeight","0.1");
set_param(mpcPath,"LateralWeight","1");
set_param(mpcPath,"AccelRateWeight","0.1");
set_param(mpcPath,"SteerRateWeight","0.1");

% Compile once
set_param("HighwayLaneFollowingTestBench_y11","SimulationCommand","update");

disp("RESTORE DONE");