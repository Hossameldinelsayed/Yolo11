function out = fix_jpda_bus_mismatch(varargin)
% fix_jpda_bus_mismatch - restart-proof JPDA bus stabilization for Example9/y11
% NO manual JPDA edits
% NO Simulink.Bus.createObject
% Uses the actually propagated BusTrackerJPDA* object, then aliases it as BusJPDA_Out

p = inputParser;
p.addParameter("model","HighwayLaneFollowingTestBench_y11",@(s)ischar(s)||isstring(s));
p.parse(varargin{:});
mdl = string(p.Results.model);

out = struct();

%% (0) Strict path check: Example9 only
mustContain = "HighwayLaneFollowingExample9";
chk = @(name) assert(any(contains(string(which(name,"-all")),mustContain,"IgnoreCase",true)), ...
    "SHADOWING: %s resolves outside Example9:\n%s", name, strjoin(string(which(name,"-all")),newline));

chk(mdl);
for m = ["ForwardVehicleSensorFusion","LaneFollowingDecisionLogic","LaneFollowingController"]
    if ~isempty(which(m,"-all")), chk(m); end
end

%% (1) Required shipping vars must already exist
need = ["BusRadar","BusVision","TimeDataType","Epsilon","MinNumPoints","numTracks","numSensors","assigThresh"];
for v = need
    assert(evalin("base","exist('"+v+"','var')")==1, ...
        "Missing '%s' in BASE. Load HighwayLaneWorkspace_fromShipping.mat first.", v);
end

%% (2) Clear ONLY stale JPDA-related vars
evalin("base","clearvars BusJPDA_Out BusJPDA_Tracks BusTrackerJPDA BusTrackerJPDATracks BusTrackerJPDA*");

%% (3) Load systems
load_system(mdl);
load_system("ForwardVehicleSensorFusion");
load_system("LaneFollowingDecisionLogic");

%% (4) Restore known sensor datatypes
try, set_param("ForwardVehicleSensorFusion/Time",  "OutDataTypeStr", "TimeDataType"); catch, end
try, set_param("ForwardVehicleSensorFusion/Vision","OutDataTypeStr", "Bus: BusVision"); catch, end
try, set_param("ForwardVehicleSensorFusion/Radar", "OutDataTypeStr", "Bus: BusRadar"); catch, end

%% (5) Temporary compile-safe state
blkCT = "ForwardVehicleSensorFusion/Confirmed Tracks";
blkDL = "LaneFollowingDecisionLogic/Tracks";

try, set_param(blkCT,"OutDataTypeStr","Inherit: auto"); catch, end
try, set_param(blkDL,"OutDataTypeStr","Inherit: auto"); catch, end

% Hidden outports under Confirmed Tracks
outs = find_system(blkCT,"LookUnderMasks","all","FollowLinks","on","BlockType","Outport");
for i = 1:numel(outs)
    try, set_param(outs{i},"OutDataTypeStr","Inherit: auto"); catch, end
end

%% (6) Compile/update once so Simulink generates the actual JPDA bus object
set_param(mdl,"SimulationCommand","update");

%% (7) Find the real propagated BusTrackerJPDA* object from BASE
vars = string(evalin("base","who('BusTrackerJPDA*')"));
vars = vars(vars ~= "" & vars ~= "BusTrackerJPDATracks");

assert(~isempty(vars), ...
    "No BusTrackerJPDA* variable was generated after update.");

% Prefer numbered clone if present, else fallback to BusTrackerJPDA
cand = vars(vars ~= "BusTrackerJPDA");
if ~isempty(cand)
    realBusName = cand(1);
else
    realBusName = "BusTrackerJPDA";
end

busObj = evalin("base", char(realBusName));
assert(isa(busObj,"Simulink.Bus"), ...
    "Resolved '%s' but it is not a Simulink.Bus.", realBusName);

% Validate expected fields
elemNames = string({busObj.Elements.Name});
assert(any(elemNames=="NumTracks") && any(elemNames=="Tracks"), ...
    "Resolved bus '%s' does not contain NumTracks/Tracks.", realBusName);

%% (8) Alias the real bus as BusJPDA_Out in BASE
assignin("base","BusJPDA_Out",busObj);
out.realBusName = realBusName;
out.busName = "BusJPDA_Out";

%% (9) Pin BOTH points to the fixed alias
busDT = "Bus: BusJPDA_Out";
set_param(blkCT,"OutDataTypeStr",busDT);
for i = 1:numel(outs)
    try, set_param(outs{i},"OutDataTypeStr",busDT); catch, end
end
set_param(blkDL,"OutDataTypeStr",busDT);

%% (10) Final model update
set_param(mdl,"SimulationCommand","update");

out.status = "applied";
end