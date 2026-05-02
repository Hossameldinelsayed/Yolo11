% y11_multiSeed_extract_6runs.m
% Runs the same scenario with different random seeds to generate diverse data

seeds = [11 23 37 49 61 73];   % 6 different seeds
baseOut = "dataset_big";

for s = 1:numel(seeds)
    fprintf("\n=== RUN %d / %d | seed = %d ===\n", s, numel(seeds), seeds(s));

    % Setup with different random seed
    rng(seeds(s),'twister');
helperSLHighwayLaneFollowingSetup("scenarioFcnName","scenario_LFACC_03_Curve_StopnGo");


    % Run simulation
    simOut = sim("HighwayLaneFollowingTestBench_y11","StopTime","30");

    % Reuse existing extractor but change output folder per run
    assignin('base',"DATASET_RUN_ID",s);
    assignin('base',"DATASET_BASE_DIR",baseOut);

    y11_extract_dataset_30s_timesplit
end

disp("=== DONE: multi-seed dataset extraction finished ===");
