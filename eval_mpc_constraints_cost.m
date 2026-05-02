function objective = eval_mpc_constraints_cost(x)

    % Apply candidate constraints to base workspace
    assignin('base','default_spacing', x.default_spacing);
    assignin('base','time_gap',        x.time_gap);
    assignin('base','min_ac',          x.min_ac);
    assignin('base','max_ac',          x.max_ac);

    % Run simulation
    simOut = sim('HighwayLaneFollowingTestBench_y11','ReturnWorkspaceOutputs','on');

    % Pull logged signals
    logs = simOut.logsout;
    collision = logs.get("collision").Values.Data;
    ego_v     = logs.get("ego_velocity").Values.Data;
    lat_dev   = logs.get("lateral_deviation").Values.Data;
    rel_d     = logs.get("relative_distance").Values.Data;
    rel_v     = logs.get("relative_velocity").Values.Data;
    ax        = logs.get("longitudinal_acceleration").Values.Data;

    % Valid-only mask for target-present samples
    valid = isfinite(rel_d) & (rel_d > 0) & (rel_d < 10000);

    % Metrics
    M.collision_flag              = any(collision > 0);
    M.min_ego_speed               = min(ego_v);
    M.rms_lateral_deviation       = rms(lat_dev);
    M.rms_relative_distance_valid = rms(rel_d(valid));
    M.rms_relative_velocity_valid = rms(rel_v(valid));
    M.max_abs_acceleration        = max(abs(ax));

    % Scalar cost
    objective = ...
        5*double(M.collision_flag) + ...
        2*M.rms_lateral_deviation + ...
        0.5*M.rms_relative_distance_valid + ...
        0.5*M.rms_relative_velocity_valid + ...
        0.2*M.max_abs_acceleration - ...
        0.05*M.min_ego_speed;
end