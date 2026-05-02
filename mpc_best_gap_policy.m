function tg = mpc_best_gap_policy(win_ego_mean, win_lat_rms, win_rd_mean, win_rd_min, win_rv_mean)

    persistent mdl_loaded

    if isempty(mdl_loaded)
        S = load("mpc_best_gap_comparison_classifier.mat","mdl_cmp");
        mdl_loaded = S.mdl_cmp;
    end

    x = [ ...
        double(win_ego_mean), ...
        double(win_lat_rms), ...
        double(win_rd_mean), ...
        double(win_rd_min), ...
        double(win_rv_mean)];

    use_big_gap = predict(mdl_loaded, x);

    if use_big_gap == 1
        tg = 1.8;
    else
        tg = 1.5;
    end
end