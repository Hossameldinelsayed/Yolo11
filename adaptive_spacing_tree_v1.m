function time_gap_ref = adaptive_spacing_tree_v1(ego_v, rel_dist, rel_vel)
% adaptive spacing policy learned offline from baseline tables
% outputs one of: 1.5, 1.7, 1.9

ego_v    = double(ego_v);
rel_dist = double(rel_dist);
rel_vel  = double(rel_vel);

if rel_vel < -0.993192
    if ego_v < 14.0615
        if rel_dist < 45.0102
            time_gap_ref = 1.9;
        else
            if rel_vel < -1.89303
                time_gap_ref = 1.9;
            else
                time_gap_ref = 1.7;
            end
        end
    else
        time_gap_ref = 1.7;
    end
else
    if rel_dist < 21.2158
        time_gap_ref = 1.9;
    else
        if rel_dist < 28.5962
            if ego_v < 13.9912
                time_gap_ref = 1.9;
            else
                if rel_vel < -0.548685
                    if ego_v < 14.0441
                        time_gap_ref = 1.9;
                    else
                        time_gap_ref = 1.5;
                    end
                else
                    time_gap_ref = 1.5;
                end
            end
        else
            time_gap_ref = 1.5;
        end
    end
end