function helperSLHighwayLaneFollowingSetup(varargin)
% Wrapper to keep the example scripts working in this project snapshot.
% It redirects setup to the available FVSensorFusion helpers and opens y11 testbench.

% 1) Ensure FVSensorFusion TestBench helpers are on path
rootDir = fileparts(fileparts(mfilename('fullpath'))); % .../HighwayLaneFollowingExample9
fvTB = fullfile(rootDir,'FVSensorFusion','TestBench');
if exist(fvTB,'dir'), addpath(fvTB); end
rehash;

% 2) If ForwardVehicleSensorFusion setup helper exists, call it (optional)
if exist('helperSLForwardVehicleSensorFusionSetup','file')==2
    try
        helperSLForwardVehicleSensorFusionSetup();
    catch
        % ignore: project may already be configured
    end
end

% 3) Open the YOLOv11 testbench if present, else fall back to shipping testbench
if exist('HighwayLaneFollowingTestBench_y11.slx','file')==4 || exist('HighwayLaneFollowingTestBench_y11','file')==4
    open_system('HighwayLaneFollowingTestBench_y11');
elseif exist('HighwayLaneFollowingTestBench.slx','file')==4 || exist('HighwayLaneFollowingTestBench','file')==4
    open_system('HighwayLaneFollowingTestBench');
end

% 4) Apply scenario if user passed scenarioFcnName (same signature as MathWorks helper)
if ~isempty(varargin)
    try
        p = inputParser;
        addParameter(p,'scenarioFcnName','',@(s)ischar(s)||isstring(s));
        parse(p,varargin{:});
        sc = string(p.Results.scenarioFcnName);
        if strlength(sc)>0
            try
                set_param(bdroot,'scenarioFcnName',sc);
            catch
                % ignore if parameter not found
            end
        end
    catch
    end
end
end
