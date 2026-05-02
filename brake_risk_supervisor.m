function [early_flag, trigger_flag, diag, C] = brake_risk_supervisor(rel_dist, rel_vel, C)
% brake_risk_supervisor
% Two-stage explainable supervisory logic
%
% Usage:
%   C = brake_risk_supervisor();
%   [early_flag, trigger_flag, diag, C] = brake_risk_supervisor(rel_dist, rel_vel);
%   [early_flag, trigger_flag, diag, C] = brake_risk_supervisor(rel_dist, rel_vel, C);

    % --- return config only ---
    if nargin == 0
        early_flag = local_config();
        return
    end

    % --- default config ---
    if nargin < 3 || isempty(C)
        C = local_config();
    end

    rel_dist = double(rel_dist);
    rel_vel  = double(rel_vel);

    % ---------- Stage 1: early alert ----------
    cond_dist = isfinite(rel_dist) && (rel_dist <= C.early_relDistThr);
    cond_vel  = isfinite(rel_vel)  && (rel_vel  <= C.early_relVelThr);
    early_flag = cond_dist && cond_vel;

    % ---------- Stage 2: brake trigger ----------
    ttc = inf;
    if isfinite(rel_dist) && isfinite(rel_vel) && (rel_vel < 0)
        ttc = rel_dist / max(-rel_vel, eps);
    end

    trigger_flag = isfinite(ttc) && (ttc <= C.trigger_ttcThr);

    % ---------- diagnostics ----------
    diag = struct();
    diag.cond_dist = cond_dist;
    diag.cond_vel  = cond_vel;
    diag.ttc       = ttc;
end

function C = local_config()
    C.name = 'rule_2stage_supervisor_v1';

    % Stage 1: early alert
    C.early_relVelThr  = -1.25;
    C.early_relDistThr = 48.0;

    % Stage 2: brake trigger
    C.trigger_ttcThr = 16.0;

    C.notes = [
        "Two-stage explainable supervisor"
        "Stage1 = early alert from rel_vel + rel_dist"
        "Stage2 = brake trigger from TTC"
    ];
end