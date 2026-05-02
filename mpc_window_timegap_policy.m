function tg = mpc_window_timegap_policy(win_ego_mean, win_lat_rms, win_rd_mean, win_rd_min, win_rv_mean, win_rv_min, win_target_lost_frac)

    persistent mdl_win_loaded

    if isempty(mdl_win_loaded)
        S = load("mpc_window_gap_classifier.mat","mdl_win");
        mdl_win_loaded = S.mdl_win;
    end

    x = [ ...
        double(win_ego_mean), ...
        double(win_lat_rms), ...
        double(win_rd_mean), ...
        double(win_rd_min), ...
        double(win_rv_mean), ...
        double(win_rv_min), ...
        double(win_target_lost_frac)];

    need_big_gap = predict(mdl_win_loaded, x);

    if need_big_gap == 1
        tg = 1.8;
    else
        tg = 1.5;
    end
end