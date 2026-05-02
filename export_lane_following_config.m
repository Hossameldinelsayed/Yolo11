function cfg = export_lane_following_config()
% export_lane_following_config_safe.m
% Read-only export of HighwayLaneFollowingTestBench + YOLOv11 configuration.
% DOES NOT touch JPDA buses or modify block datatypes.
%
% Assumes you already ran:
%   run_lane_following_yolo11_clean
% so that 'simOut' exists in base workspace.
%
% Author: Hossam Eldin El-Saed

clc;
fprintf('📦 Exporting Lane Following configuration (safe, read-only)...\n');

%% 0) Project folder & model
projectRoot = "C:\Users\Hossa\Documents\MATLAB\Examples\R2024b\autonomous_control\HighwayLaneFollowingExample9\HighwayLaneFollowing";
if ~isfolder(projectRoot)
    error('Project folder not found: %s', projectRoot);
end
cd(projectRoot);
fprintf('📂 Working folder: %s\n', pwd);

% Model name – أنت فعليًا شغال على ده
mdl = 'HighwayLaneFollowingTestBench';
cfg.model.name = mdl;
fprintf('🚗 Model: %s\n', mdl);

if ~bdIsLoaded(mdl)
    load_system(mdl);
end

%% 1) MODEL ARCHITECTURE

% (1.a) Perception pipeline – block paths (اسمية، مش بنلمس حاجة)
cfg.model.perception = struct();
cfg.model.perception.cameraBlock   = ...
    [mdl '/Simulation 3D Scenario/Camera'];
cfg.model.perception.detectorBlock = ...
    [mdl '/Vehicle Detector'];
cfg.model.perception.fusionBlock   = ...
    [mdl '/Forward Vehicle Sensor Fusion'];
cfg.model.perception.mpcBlock      = ...
    [mdl '/Lane Following Controller/MPC Controller'];

% YOLO integration
cfg.model.perception.yolo.integration.block = ...
    [mdl '/Vehicle Detector/Vision Vehicle Detector/yolo11_block'];
cfg.model.perception.yolo.integration.type  = ...
    'MATLAB Function -> extrinsic(yolo_switch_fixed_outputs) -> Python YOLOv11 GT';

% detectorVariant from base workspace
if evalin('base',"exist('detectorVariant','var')")
    cfg.model.perception.yolo.detectorVariant = evalin('base','char(detectorVariant)');
else
    cfg.model.perception.yolo.detectorVariant = '<not found>';
end

% (1.b) Sampling times – نحاول نقرأها لو متاحة
cfg.model.sampleTime = struct();
cfg.model.sampleTime.model = get_param(mdl,'FixedStep');

cfg.model.sampleTime.camera = safeGetSampleTime( ...
    [mdl '/Simulation 3D Scenario/Camera']);
cfg.model.sampleTime.detector = safeGetSampleTime( ...
    [mdl '/Vehicle Detector']);
cfg.model.sampleTime.fusion = safeGetSampleTime( ...
    [mdl '/Forward Vehicle Sensor Fusion']);
cfg.model.sampleTime.controller = safeGetSampleTime( ...
    [mdl '/Lane Following Controller/MPC Controller']);

% (1.c) Detection bus structure – من logsout لو simOut موجود
if evalin('base',"exist('simOut','var')")
    simOut = evalin('base','simOut');
    L = simOut.logsout;
    try
        detVal = L.getElement('vehicle_detections').Values;
        cfg.model.detectionBus.name      = detVal.BusName;
        cfg.model.detectionBus.dimension = detVal.Dimensions;
    catch
        cfg.model.detectionBus.info = 'vehicle_detections not found in logsout.';
    end
else
    cfg.model.detectionBus.info = 'simOut not found in base workspace.';
end

%% 2) SENSOR SETUP

cfg.sensors = struct();
cfg.sensors.radar.enabled = false;

% نحاول نلقط بلوكات الرادار لو موجودة
try
    radBlocks = find_system(mdl,'LookUnderMasks','all','FollowLinks','on', ...
        'MaskType','Radar Detection Generator');
    if ~isempty(radBlocks)
        rb = radBlocks{1};
        cfg.sensors.radar.enabled      = true;
        cfg.sensors.radar.block        = rb;
        cfg.sensors.radar.RangeLimits  = get_param(rb,'RangeLimits');
        cfg.sensors.radar.FoV          = get_param(rb,'FieldOfView');
        cfg.sensors.radar.UpdateRate   = get_param(rb,'UpdateRate');
        cfg.sensors.radar.SamplingTime = safeGetSampleTime(rb);
    end
catch
end

% JPDA tracker – بس نسجّل إنه موجود ولا لأ
cfg.sensors.tracker.enabled = false;
try
    jpdaBlk = [mdl '/Forward Vehicle Sensor Fusion/JPDA Tracker'];
    get_param(jpdaBlk,'Object'); % لو عدى يبقى بلوك موجود
    cfg.sensors.tracker.enabled = true;
    cfg.sensors.tracker.block   = jpdaBlk;
catch
end

%% 3) CONTROL SETUP (MPC)

cfg.mpc = struct();
mpcBlock = [mdl '/Lane Following Controller/MPC Controller/Path Following Control System'];
cfg.mpc.block = mpcBlock;

% mpcobj من الـ base workspace لو موجود
try
    if evalin('base',"exist('mpcobj','var')")
        mpcobj = evalin('base','mpcobj');
        cfg.mpc.Ts      = mpcobj.Ts;
        cfg.mpc.P       = mpcobj.PredictionHorizon;
        cfg.mpc.M       = mpcobj.ControlHorizon;
        cfg.mpc.Weights = mpcobj.Weights;
    else
        cfg.mpc.info = 'mpcobj not found in base workspace.';
    end
catch ME
    cfg.mpc.info = ['Error reading mpcobj: ' ME.message];
end

% Vehicle parameters لو عندك VehicleParams
try
    if evalin('base',"exist('VehicleParams','var')")
        cfg.mpc.vehicleParams = evalin('base','VehicleParams');
    else
        cfg.mpc.vehicleParams = 'VehicleParams not found.';
    end
catch
end

%% 4) TEST SCENARIO

cfg.scenario = struct();
if evalin('base',"exist('simOut','var')")
    simOut = evalin('base','simOut');
    L = simOut.logsout;
    try
        egoVel = L.getElement('ego_velocity').Values.Data;
        cfg.scenario.egoSpeed_mean  = mean(egoVel);
        cfg.scenario.egoSpeed_final = egoVel(end);
    catch
    end
    try
        headway = L.getElement('headway').Values.Data;
        cfg.scenario.headway_mean  = mean(headway);
        cfg.scenario.headway_final = headway(end);
    catch
    end
    cfg.scenario.duration = simOut.tout(end);
else
    cfg.scenario.info = 'Run simulation + keep simOut in base to get stats.';
end

%% 5) LOGGING SETUP

cfg.logging = struct();
if evalin('base',"exist('simOut','var')")
    simOut = evalin('base','simOut');
    L = simOut.logsout;
    cfg.logging.signals = L.getElementNames;

    wanted = { ...
        'lateral_deviation', ...
        'headway', ...
        'steering_angle', ...
        'relative_velocity', ...
        'False Negatives Boxes', ...
        'False Positives Boxes', ...
        'True Positives Boxes' ...
        };
    for k = 1:numel(wanted)
        name = wanted{k};
        cfg.logging.available.(matlab.lang.makeValidName(name)) = ...
            any(strcmp(L.getElementNames,name));
    end
else
    cfg.logging.info = 'simOut not found in base workspace.';
end

%% 6) EXPERIMENT SWITCHES (approximation)

cfg.switches = struct();
cfg.switches.visionOnly = false;   % عندك كاميرا + رادار
cfg.switches.radarOnly  = false;
cfg.switches.fusionMode = true;    % Fusion + JPDA

cfg.switches.LaneChangeDecisionLogic = hasBlock(mdl,'Lane Change Decision Logic');
cfg.switches.StopVehicleLogic        = hasBlock(mdl,'Stop Vehicle Logic');

%% Save + print summary

save('lane_following_config.mat','cfg');
fprintf('\n✅ Saved configuration to lane_following_config.mat\n');

fprintf('\n🔎 Quick summary:\n');
fprintf('  Model         : %s\n', cfg.model.name);
fprintf('  Detector      : %s\n', cfg.model.perception.yolo.detectorVariant);
fprintf('  Radar enabled : %d\n', cfg.sensors.radar.enabled);
fprintf('  Tracker JPDA  : %d\n', cfg.sensors.tracker.enabled);
if isfield(cfg.mpc,'Ts')
    fprintf('  MPC Ts / P / M: Ts=%.3f, P=%d, M=%d\n', ...
        cfg.mpc.Ts, cfg.mpc.P, cfg.mpc.M);
end
if isfield(cfg.scenario,'duration')
    fprintf('  Scenario dur  : %.2f s\n', cfg.scenario.duration);
end

end

% ============= helpers =============

function Ts = safeGetSampleTime(blk)
    Ts = '<unknown>';
    try
        Ts = get_param(blk,'SampleTime');
    catch
    end
end

function tf = hasBlock(mdl, namePart)
    try
        b = find_system(mdl, ...
            'LookUnderMasks','all', ...
            'FollowLinks','on', ...
            'MatchFilter',@Simulink.match.allVariants, ...
            'Name',namePart);
        tf = ~isempty(b);
    catch
        tf = false;
    end
end
