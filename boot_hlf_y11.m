%% boot_hlf_y11.m  (Example9 / y11) - One-command after restart (NO clearvars)

% Open Project the official way (as per MathWorks doc)
openProject("HighwayLaneFollowing");

% STRICT: ensure y11 is from Example9 only
mdl = "HighwayLaneFollowingTestBench_y11";
w = which(mdl,"-all");
assert(~isempty(w), "Model not found on path: %s", mdl);
assert(contains(string(w(1)),"HighwayLaneFollowingExample9","IgnoreCase",true), ...
    "SHADOWING: y11 not from Example9. First hit:\n%s", w(1));

% REQUIRE shipping workspace already loaded (you confirmed it works)
need = ["BusRadar","BusVision","TimeDataType","Epsilon","MinNumPoints","numTracks","numSensors","assigThresh"];
for v = need
    assert(evalin("base","exist('"+v+"','var')")==1, ...
        "Missing '%s' in BASE. Load HighwayLaneWorkspace_fromShipping.mat first.", v);
end

% Apply JPDA bus fix (no createObject, no hacks)
fix_jpda_bus_mismatch("model",mdl);

% Final update
set_param(mdl,"SimulationCommand","update");
disp("OK: JPDA bus fixed + y11 update passed.");