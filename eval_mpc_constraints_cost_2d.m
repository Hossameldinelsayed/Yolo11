function objective = eval_mpc_constraints_cost_2d(x)

    assignin('base','default_spacing', x.default_spacing);
    assignin('base','time_gap',        x.time_gap);
    assignin('base','min_ac', -3);
assignin('base','max_ac',  2);

    simOut = sim('HighwayLaneFollowingTestBench_y11','ReturnWorkspaceOutputs','on');

    logs = simOut.logsout;
    collision = logs.get("collision").Values.Data;
    ego_v     = logs.get("ego_velocity").Values.Data;
    lat_dev   = logs.get("lateral_deviation").Values.Data;
    rel_d     = logs.get("relative_distance").Values.Data;
    rel_v     = logs.get("relative_velocity").Values.Data;
    ax        = logs.get("longitudinal_acceleration").Values.Data;

    valid = isfinite(rel_d) & (rel_d > 0) & (rel_d < 10000);

    M.collision_flag              = any(collision > 0);
    M.min_ego_speed               = min(ego_v);
    M.rms_lateral_deviation       = rms(lat_dev);
    M.rms_relative_distance_valid = rms(rel_d(valid));
    M.rms_relative_velocity_valid = rms(rel_v(valid));
    M.max_abs_acceleration        = max(abs(ax));

 objective = ...
    8*double(M.collision_flag) + ...
    6*M.rms_lateral_deviation + ...
    0.35*M.rms_relative_distance_valid + ...
    1.2*M.rms_relative_velocity_valid + ...
    0.15*M.max_abs_acceleration - ...
    0.03*M.min_ego_speed;
end