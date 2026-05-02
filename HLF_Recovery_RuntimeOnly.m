%% HLF_Recovery_RuntimeOnly.m
% Runtime-only recovery after MATLAB restart
% Goal: bring project back to a compilable/simulatable state WITHOUT redoing work
% Notes:
% - Does NOT rely on helper from other Examples
% - Avoids "Incompatible bus type" by clearing stale bus vars before compile
% - Tries safest compile path first

projHLF = "C:\Users\Hossa\Documents\MATLAB\Examples\R2024b\autonomous_control\HighwayLaneFollowingExample9\HighwayLaneFollowing";
projFVS = "C:\Users\Hossa\Documents\MATLAB\Examples\R2024b\autonomous_control\HighwayLaneFollowingExample9\FVSensorFusion\Algorithm";

% 0) Go to project folder + open Project (important for paths)
cd(projHLF);
if exist(fullfile(projHLF,"HighwayLaneFollowing.prj"),"file")
    try, openProject("HighwayLaneFollowing.prj"); catch, end
end

% 1) Make sure ONLY the intended model is used (avoid shadowed copies)
which -all ForwardVehicleSensorFusion
which -all LaneFollowingDecisionLogic
which -all HighwayLaneFollowingTestBench_y11

% 2) Load shipping workspace (brings canonical buses/params used by hidden Outports)
ws = fullfile(projHLF,"HighwayLaneWorkspace_fromShipping.mat");
if exist(ws,"file"), load(ws); end

% 3) CRITICAL: clear only stale JPDA-related bus vars (NOT clear all)
evalin("base","clearvars BusJPDA_Out BusJPDA_Tracks BusTrackerJPDA BusTrackerJPDATracks BusTrackerJPDA*");

% 4) Load the ACTUAL ForwardVehicleSensorFusion
addpath(genpath(projFVS));
load_system(fullfile(projFVS,"ForwardVehicleSensorFusion.slx"));

% 5) Runtime compile strategy:
%    A) Let Confirmed Tracks inherit for the compile (avoids type-lock during propagation)
%    B) Use JPDA bus naming as-is (Auto) during compile (avoids reuse errors)
set_param("ForwardVehicleSensorFusion/Confirmed Tracks","OutDataTypeStr","Inherit: auto");
set_param("ForwardVehicleSensorFusion/JPDA Tracker","BusNameSource","Auto");

% Optional: if you previously set BusName to BusJPDA_Out and want to keep it, leave it.
% (If it causes issues, Auto will override as needed.)

% 6) Compile referenced model
set_param("ForwardVehicleSensorFusion","SimulationCommand","update");
disp("OK: ForwardVehicleSensorFusion update passed (inherit compile).");

% 7) Now open main model and update
load_system("HighwayLaneFollowingTestBench_y11");
set_param("HighwayLaneFollowingTestBench_y11","SimulationCommand","update");
disp("OK: HighwayLaneFollowingTestBench_y11 update passed.");

% 8) Ready-to-run message
disp("READY: now run -> simOut = sim(""HighwayLaneFollowingTestBench_y11"",""ReturnWorkspaceOutputs"",""on"");");