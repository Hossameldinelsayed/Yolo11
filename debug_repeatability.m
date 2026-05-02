function T = debug_repeatability(N)
if nargin<1, N = 10; end

% 0) Always init project (avoid JPDA/bus traps)
cd("C:\Users\Hossa\Documents\MATLAB\Examples\R2024b\autonomous_control\HighwayLaneFollowingExample9\HighwayLaneFollowing");
addpath(genpath(pwd));
helperSLHighwayLaneFollowingSetup( ...
  "scenarioFcnName","scenario_LFACC_03_Curve_StopnGo", ...
  "detectorVariantName","YOLOv2"); % أو YOLOv11 حسب الفاريانت عندك

% 1) Determinism guards
rng(1,'twister');
delete(gcp('nocreate'));
maxNumCompThreads(1);

mdl = "HighwayLaneFollowingTestBench_y11";

headwayRMS = nan(N,1);
latRMS     = nan(N,1);

for i=1:N
    % IMPORTANT: reset RNG each run to test pure determinism
    rng(1,'twister');

    simOut = sim(mdl,"StopTime","30"); %#ok<NASGU>

    % --- اقرأ الميتريكس من المكان اللي عندك ---
    % مثال: لو عندك logsout أو workspace vars
    % عدّل أسماء السيجنالات حسب مشروعك

    logs = simOut.logsout;

    % غيّر أسماء العناصر حسب الموجود عندك:
    % مثال: "Headway" / "LateralError" / etc.
    try
        headway = logs.get("Headway").Values.Data;
        laterr  = logs.get("LateralError").Values.Data;

        headwayRMS(i) = rms(headway - mean(headway));
        latRMS(i)     = rms(laterr);
    catch
        warning("Signal names not found. Update logs.get(...) names.");
    end

    fprintf("Run %02d: headwayRMS=%.4f, latRMS=%.4f\n", i, headwayRMS(i), latRMS(i));
end

T = table((1:N)', headwayRMS, latRMS, 'VariableNames', {'Run','HeadwayRMS','LateralRMS'});

disp("=== Variability summary ===");
disp([ "HeadwayRMS std = " + string(std(headwayRMS,'omitnan')), ...
       "LateralRMS std = " + string(std(latRMS,'omitnan')) ]);

end
