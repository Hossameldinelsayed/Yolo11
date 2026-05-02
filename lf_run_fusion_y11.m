%% LF Fusion baseline – YOLOv11 + Radar + JPDA
% This script runs HighwayLaneFollowingTestBench_y11,
% computes closed-loop stability/safety/tracking metrics,
% and builds a table T_fusion ready for publication.

clearvars
clc

% 1) Load clean workspace (YOLOv11 baseline)
load('HighwayLaneWorkspace_y11_clean.mat');

% Make sure model name is correct
mdl = 'HighwayLaneFollowingTestBench_y11';

% 2) Run simulation
simOut  = sim(mdl);
logsout = simOut.logsout;

%% 3) Lateral metrics (RMS lane lateral offset in-lane only)
lat_ts    = logsout.getElement('lane_lateral_offset').Values;
inlane_ts = logsout.getElement('in_lane').Values;

lat       = lat_ts.Data;
inlane    = inlane_ts.Data > 0.5;

lat_in_lane       = lat(inlane);
RMS_lat_error_m   = sqrt(mean(lat_in_lane.^2));

%% 4) Continuous time-gap from headway / ego velocity
hw_ts = logsout.getElement('headway').Values;        % [m]
v_ts  = logsout.getElement('ego_velocity').Values;   % [m/s]

t_hw  = hw_ts.Time;
hw    = hw_ts.Data;

% Interpolate ego speed on headway timeline
v_on_hw = interp1(v_ts.Time, v_ts.Data, t_hw, 'linear', 'extrap');

v_safe       = max(v_on_hw, 0.1);       % avoid division by zero
tg_cont      = hw ./ v_safe;            % [s] continuous time gap

min_tg_cont      = min(tg_cont);
pct_time_safe_15 = 100*mean(tg_cont >= 1.5);
pct_time_safe_20 = 100*mean(tg_cont >= 2.0);

%% 5) Fusion/tracking metrics – GOSPA, miss, false tracks
gospa_ts = logsout.getElement('gospa').Values;
miss_ts  = logsout.getElement('miss_target_error').Values;
false_ts = logsout.getElement('false_tracks_error').Values;

mean_gospa       = mean(gospa_ts.Data);
mean_miss_error  = mean(miss_ts.Data);
mean_false_error = mean(false_ts.Data);

%% 6) Detection metrics (TP, FP, FN, Precision, Recall, F1)
getDat = @(name) logsout.getElement(name).Values.Data;

TP = sum(getDat('True Positives Boxes'));
FP = sum(getDat('False Positives Boxes'));
FN = sum(getDat('False Negatives Boxes'));

Prec = TP / max(1,(TP + FP));
Rec  = TP / max(1,(TP + FN));
F1   = 2 * Prec * Rec / max(1,(Prec + Rec));
%% 7) Build fusion table (same schema we'll later use for Vision-only)
T_fusion = table;

T_fusion.Mode                = "Fusion_YOLOv11_Radar_JPDA";
T_fusion.RMS_LateralError_m  = RMS_lat_error_m;
T_fusion.MinTimeGap_s        = min_tg_cont;
T_fusion.SafeGap_Over1_5_pct = pct_time_safe_15;
T_fusion.SafeGap_Over2_0_pct = pct_time_safe_20;

T_fusion.MeanGOSPA           = mean_gospa;
T_fusion.MeanMissError       = mean_miss_error;
T_fusion.MeanFalseTracks     = mean_false_error;

T_fusion.TP                  = TP;
T_fusion.FP                  = FP;
T_fusion.FN                  = FN;
T_fusion.Precision           = Prec;
T_fusion.Recall              = Rec;
T_fusion.F1                  = F1;

disp('=== Fusion baseline metrics (YOLOv11 + Radar + JPDA) ===');
disp(T_fusion);

%% 8) Save results to file
save('LF_results_fusion_y11.mat','T_fusion');
