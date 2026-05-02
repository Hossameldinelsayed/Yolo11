function J = mpc_cost_fn(x)
% x: struct-like input from bayesopt (table row)
% returns scalar cost J

mdl = 'HighwayLaneFollowingTestBench_y11';
blk = 'LaneFollowingController/MPC Controller/Path Following Control System/MPC Controllers/Path Following Controller with Spacing Control/Adaptive MPC Controller';

% --- 1) Load model
if ~bdIsLoaded(mdl), load_system(mdl); end

% --- 2) Read block UserData and apply candidate parameters
ud = get_param(blk,'UserData');

% Example decision variables (ابدأ بمتغيرين فقط عشان يبقى stable):
ud.Wy(3)  = x.Wy3;     % lateral tracking weight (output #3)
ud.Wdu(2) = x.Wdu2;    % steering-rate weight (example)

set_param(blk,'UserData',ud);

try
    % --- 3) Update then simulate
    set_param(mdl,'SimulationCommand','update');
    simOut = sim(mdl,'ReturnWorkspaceOutputs','on');

    % --- 4) Objective: RMS lateral deviation
    ts = simOut.logsout.get('lateral_deviation').Values;
    rms_lat = rms(ts.Data(:));

    % --- 5) Add safety penalty if needed (اختياري)
    % e.g., if too large deviation -> penalize
    J = rms_lat;

catch
    % If anything fails (solver fail, instability, etc.) => big penalty
    J = 1e3;
end
end
