function run_lane_following_yolo11_full()
% Clean script to:
%  - Go to the correct folder
%  - Load workspace variables
%  - Select YOLOv11
%  - Run HighwayLaneFollowingTestBench for 20 s
%  - Compute TP / FP / FN
%  - Read key MPC / ego signals using *real* names from logsout

 %   clc;
 %  fprintf('▶️  Starting YOLOv11 lane-following run (clean script)...\n');

    %% 1) Go to project folder
    projFolder = "C:\Users\Hossa\Documents\MATLAB\Examples\R2024b\autonomous_control\HighwayLaneFollowingExample9\HighwayLaneFollowing";
    cd(projFolder);

    %% 2) Load workspace (buses + MPC params + scenario vars)
    if exist("HighwayLaneWorkspace_fromShipping.mat","file")
        load HighwayLaneWorkspace_fromShipping.mat;
        fprintf("✅ Loaded HighwayLaneWorkspace_fromShipping.mat\n");
    else
        warning("⚠️ HighwayLaneWorkspace_fromShipping.mat not found in folder:\n%s", projFolder);
    end

    %% 3) Make sure BusTrackerJPDA bus exists (for Confirmed Tracks)
    if exist('BusTrackerJPDA','var')
        BusTrackerJPDA1 = BusTrackerJPDA;
        BusTrackerJPDA2 = BusTrackerJPDA;
        BusTrackerJPDA3 = BusTrackerJPDA;
        BusTrackerJPDA4 = BusTrackerJPDA;
        BusTrackerJPDA5 = BusTrackerJPDA;
        BusTrackerJPDA6 = BusTrackerJPDA;
        fprintf("✅ JPDA bus aliases (BusTrackerJPDA1..6) created in base workspace.\n");
    end

    %% 4) Select YOLOv11 as detector
    detectorVariant = "YOLOv11";
    assignin('base','detectorVariant',detectorVariant);
    fprintf("✅ detectorVariant = %s\n", detectorVariant);

    %% 5) Optional: set YOLOv11 tuning params (if your yolo11_fixed_outputs uses them)
    if evalin('base','exist(''y11_scoreThr'',''var'')') == 0
        assignin('base','y11_scoreThr',single(0.52));
    end
    if evalin('base','exist(''y11_nmsIou'',''var'')') == 0
        assignin('base','y11_nmsIou',0.60);
    end
    if evalin('base','exist(''y11_topK'',''var'')') == 0
        assignin('base','y11_topK',int32(15));
    end

    %% 6) Open and update the model
    mdl = 'HighwayLaneFollowingTestBench';
    load_system(mdl);
    fprintf("📂 Using model: %s\n", mdl);

    set_param(mdl,'SimulationCommand','update');

    %% 7) Run simulation (20 s) and return outputs
    fprintf("⏳ Simulating for 20 seconds...\n");
    simOut = sim(mdl, ...
        "StopTime","20", ...
        "ReturnWorkspaceOutputs","on");
    fprintf("✅ Simulation finished.\n");

    %% 8) Access logsout dataset
    L = simOut.logsout;
    getEl  = @(name) L.getElement(name).Values;      % full timeseries struct
    getDat = @(name) L.getElement(name).Values.Data; % numeric Data only

    %% 9) Detection metrics (TP / FP / FN)
    TP = sum(getDat('True Positives Boxes'));
    FP = sum(getDat('False Positives Boxes'));
    FN = sum(getDat('False Negatives Boxes'));

    Prec = TP / max(1,(TP + FP));
    Rec  = TP / max(1,(TP + FN));
    F1   = 2 * Prec * Rec / max(1,(Prec + Rec));

    fprintf('\n📊 Detection metrics (YOLOv11):\n');
    Tdet = table(TP,FP,FN,Prec,Rec,F1);
    disp(Tdet);

    %% 10) Read key ego / MPC-related signals using REAL names from logsout

    % From your getElementNames:
    % 'lateral_deviation'
    % 'headway'
    % 'relative_velocity'
    % 'steering_angle'
    % 'ego_velocity'
    % 'longitudinal_acceleration'
    % 'relative_yaw_angle'

    egoLatDev   = getEl('lateral_deviation');
    headwaySig  = getEl('headway');
    relVelSig   = getEl('relative_velocity');
    steerSig    = getEl('steering_angle');
    egoVelSig   = getEl('ego_velocity');
    lonAccSig   = getEl('longitudinal_acceleration');
    relYawSig   = getEl('relative_yaw_angle');

    % Example: print last values (end of scenario)
    kEnd = numel(egoLatDev.Time);
    fprintf('\n📈 Final-step ego / MPC-related signals:\n');
    fprintf('  lateral_deviation          = %.3f m\n',   egoLatDev.Data(kEnd));
    fprintf('  headway                    = %.3f m\n',   headwaySig.Data(kEnd));
    fprintf('  relative_velocity          = %.3f m/s\n', relVelSig.Data(kEnd));
    fprintf('  steering_angle             = %.3f rad\n', steerSig.Data(kEnd));
    fprintf('  ego_velocity               = %.3f m/s\n', egoVelSig.Data(kEnd));
    fprintf('  longitudinal_acceleration  = %.3f m/s^2\n', lonAccSig.Data(kEnd));
    fprintf('  relative_yaw_angle         = %.3f rad\n', relYawSig.Data(kEnd));

    fprintf('\n✅ Done. Script run_lane_following_yolo11_clean finished successfully.\n');

end
