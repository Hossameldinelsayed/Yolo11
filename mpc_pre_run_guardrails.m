% mpc_pre_run_guardrails.m
model = 'HighwayLaneFollowingTestBench_y11';
blk_InValueLimiters = 'LaneFollowingController/MPC Controller/InValueLimiters';
blk_AdaptiveMPC = 'LaneFollowingController/MPC Controller/Path Following Control System/MPC Controllers/Path Following Controller with Spacing Control/Adaptive MPC Controller';
if ~bdIsLoaded(model), load_system(model); end
warning('off','Simulink:Engine:OverridingLinkParameter');
set_param(blk_InValueLimiters,'Commented','off');
set_param(blk_AdaptiveMPC,'Commented','off');
fprintf('InValueLimiters Commented = %s\n', get_param(blk_InValueLimiters,'Commented'));
fprintf('Adaptive MPC   Commented = %s\n', get_param(blk_AdaptiveMPC,'Commented'));
set_param(model,'SimulationCommand','update');
disp('OK: Model updated (compiled) with MPC guardrails ON.');
