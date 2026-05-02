%% diag_long_horizon.m
% Long-horizon diagnosis: ego speed, brake/throttle, lead distance
% Put this in a .m file (NOT Command Window), then run it.

clear; clc;

%% 1) Set your model name here (Simulink model)
% مثال: mdl = 'HighwayLaneFollowingTestBench';
mdl = bdroot;
if isempty(mdl)
    error('Open your Simulink model first, then run this script.');
end

%% 2) Simulation stop time (seconds)
stopTime = 30;                 % عدّلها 30/60/120
set_param(mdl,'StopTime',num2str(stopTime));

%% 3) Make sure signals are logged to logsout
% لو المشروع عندك أصلاً شغال log يبقى سيبها
set_param(mdl,'SignalLogging','on');
set_param(mdl,'SignalLoggingName','logsout');

%% 4) Run simulation
out = sim(mdl);

%% 5) Get logsout robustly
if isprop(out,'logsout') && ~isempty(out.logsout)
    logsout = out.logsout;
else
    % sometimes logsout is in base workspace
    try
        logsout = evalin('base','logsout');
    catch
        error('logsout not found. Ensure Signal Logging is enabled and logsout exists.');
    end
end

%% 6) Extract signals (robust name matching)
% Adjust patterns if needed. These patterns try to catch common names.
vEgo      = pickTS(logsout, {'ego.*speed','vehicle.*speed','v_ego','speed'});
vRef      = pickTS(logsout, {'v_ref','ref.*speed','desired.*speed','set.*speed','target.*speed'});
brakeCmd  = pickTS(logsout, {'brake','decel','accel.*neg','long.*brake'});
throtCmd  = pickTS(logsout, {'throttle','throt','accel.*cmd','long.*throttle','gas'});
leadDist  = pickTS(logsout, {'lead.*dist','range','headway','rel.*dist','d_lead'});
relSpeed  = pickTS(logsout, {'rel.*speed','lead.*rel.*speed','closing.*speed','dv'});

%% 7) Plot key diagnostics
figure('Name','Long-horizon diagnosis','Color','w');

% --- Ego speed & reference
subplot(3,1,1);
plotTS(vEgo); hold on;
if ~isempty(vRef), plotTS(vRef); legend('v_{ego}','v_{ref}','Location','best'); 
else, legend('v_{ego}','Location','best'); end
grid on; ylabel('m/s'); title('Speed');

% --- Brake / Throttle
subplot(3,1,2);
hasAny = false;
if ~isempty(throtCmd), plotTS(throtCmd); hasAny=true; hold on; end
if ~isempty(brakeCmd), plotTS(brakeCmd); hasAny=true; hold on; end
grid on; ylabel('cmd'); title('Throttle / Brake');
if hasAny
    lg = {};
    if ~isempty(throtCmd), lg{end+1}='throttle'; end
    if ~isempty(brakeCmd), lg{end+1}='brake'; end
    legend(lg,'Location','best');
end

% --- Lead distance
subplot(3,1,3);
plotTS(leadDist); hold on;
grid on; ylabel('m'); xlabel('time (s)'); title('Lead distance / headway');

%% 8) Quick “degradation start” heuristic
% Idea: find first time ego speed drops below (initial mean - dropThreshold)
if ~isempty(vEgo)
    t = vEgo.Time(:);
    x = vEgo.Data(:);
    t0Mask = t <= min(5, t(end));
    v0 = mean(x(t0Mask),'omitnan');       % baseline first 5s mean speed
    dropThreshold = 2.0;                 % m/s drop from initial mean (tune)
    idx = find(x < (v0 - dropThreshold), 1, 'first');

    if ~isempty(idx)
        fprintf('\n[DIAG] Degradation start approx at t = %.2f s (v_ego dropped > %.1f m/s from initial mean)\n', ...
            t(idx), dropThreshold);
    else
        fprintf('\n[DIAG] No strong degradation detected with threshold %.1f m/s within stopTime.\n', dropThreshold);
    end
end

%% 9) Print what signals were found
fprintf('\n[FOUND]\n');
printFound('vEgo',vEgo);
printFound('vRef',vRef);
printFound('brakeCmd',brakeCmd);
printFound('throtCmd',throtCmd);
printFound('leadDist',leadDist);
printFound('relSpeed',relSpeed);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Local helper functions (allowed in script files in new MATLAB versions)
function ts = pickTS(logsout, patterns)
% pickTS: pick a timeseries from logsout by matching element name with regex patterns
    ts = [];
    if isempty(logsout) || ~isa(logsout,'Simulink.SimulationData.Dataset')
        return;
    end

    names = cell(1,logsout.numElements);
    for i = 1:logsout.numElements
        try
            names{i} = logsout.get(i).Name;
        catch
            names{i} = "";
        end
    end

    % Try patterns in order
    for p = 1:numel(patterns)
        pat = patterns{p};
        idx = find(~cellfun(@isempty, regexpi(names, pat)), 1, 'first');
        if ~isempty(idx)
            el = logsout.get(idx);
            % Try to fetch timeseries
            try
                if isa(el.Values,'timeseries')
                    ts = el.Values;
                else
                    % In case it's a SimulationData.Signal with Values containing timeseries
                    ts = el.Values;
                end
            catch
                ts = [];
            end
            if ~isempty(ts), return; end
        end
    end
end

function plotTS(ts)
% plotTS: plot timeseries safely
    if isempty(ts)
        plot(nan,nan);
        return;
    end
    try
        plot(ts.Time, squeeze(ts.Data));
    catch
        % if Data is multi-dim, plot first column
        d = ts.Data;
        if ismatrix(d)
            plot(ts.Time, d(:,1));
        else
            plot(ts.Time, squeeze(d(:,1)));
        end
    end
end

function printFound(label, ts)
    if isempty(ts)
        fprintf(' - %-9s : NOT FOUND\n', label);
    else
        fprintf(' - %-9s : FOUND (size=%s)\n', label, mat2str(size(ts.Data)));
    end
end
