function J = compute_cost_J(logsout, tg_min)
%COMPUTE_COST_J Composite cost for tracking + safety from logsout
    if nargin < 2, tg_min = 0.8; end

    e_y    = logsout.get("lateral_deviation").Values.Data;
    e_lane = logsout.get("lane_lateral_offset").Values.Data;
    tg     = logsout.get("time_gap").Values.Data;

    rms_ey    = rms(e_y, "omitnan");
    rms_elane = rms(e_lane, "omitnan");

    viol = max(0, tg_min - tg);
    pen  = mean(viol.^2, "omitnan");

    w1 = 1.0;
    w2 = 0.5;
    lambda = 50;

    J = w1*rms_ey + w2*rms_elane + lambda*pen;

    fprintf("rms_lat=%.6f | rms_lane=%.6f | pen=%.6f | J=%.6f\\n", ...
        rms_ey, rms_elane, pen, J);
end
