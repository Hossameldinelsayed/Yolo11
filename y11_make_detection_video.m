function y11_make_detection_video()
% Make a video of YOLOv11-GT detections on the Highway Lane Following Test Bench
%
% Output: yolo11_GT_detections.mp4 in the current folder

%% 1) Go to project folder
cd('C:\Users\Hossa\Documents\MATLAB\Examples\R2024b\autonomous_control\HighwayLaneFollowingExample9\HighwayLaneFollowing');

%% 2) Load workspace (MPC, fusion, etc.)
load HighwayLaneWorkspace_fromShipping.mat

%% 3) Use YOLOv11 detector
detectorVariant = "YOLOv11";

%% 4) Run simulation (20 seconds)
mdl = 'HighwayLaneFollowingTestBench';
simOut = sim(mdl, ...
    "StopTime","20", ...
    "ReturnWorkspaceOutputs","on");

% Camera timeseries (Forward-facing camera)
camTS = simOut.camLog;     % timeseries: H x W x 3 x N

%% 5) Prepare video writer
outVideoName = 'yolo11_GT_detections.mp4';
vw = VideoWriter(outVideoName, 'MPEG-4');
vw.FrameRate = 20;  % نفس تقريبا الفريم ريت بتاع السيموليشن
open(vw);

%% 6) Loop over frames and run YOLOv11 (Python bridge)
data = [];  % لو عايز تستخدمه بعدين في stateful stuff، دلوقتي مش هنستعمله

numFrames = size(camTS.Data, 4);
fprintf('Writing detection video... Total frames = %d\n', numFrames);

for k = 1:numFrames

    frame = camTS.Data(:,:,:,k);  % H x W x 3 (uint8 غالباً)

    % --- YOLOv11 GT detector (Python bridge) ---
    [Boxes, Scores, Labels] = yolo11_py_detect_entry(frame);

    % اختار بس البوكسات اللي ليها score > 0 (عشان الـ 15-ثابت)
    keep = Scores > 0;
    B = Boxes(keep, :);
    S = Scores(keep);
    L = Labels(keep);

    % --- Overlay detections on the frame ---
    frameOut = frame;
    if ~isempty(B)
        % rectangles
        frameOut = insertShape(frameOut, 'Rectangle', B, ...
            'Color', 'green', 'LineWidth', 2);

        % text (score + label)
        labelsStr = strings(numel(S),1);
        for i = 1:numel(S)
            if i <= numel(L) && ~ismissing(L(i))
                labelsStr(i) = sprintf('%s %.2f', string(L(i)), S(i));
            else
                labelsStr(i) = sprintf('veh %.2f', S(i));
            end
        end

        frameOut = insertText(frameOut, B(:,1:2), labelsStr, ...
            'FontSize', 14, 'BoxColor', 'black', 'TextColor', 'white');
    end

    % --- Write frame to video ---
    writeVideo(vw, frameOut);

    if mod(k,20) == 0
        fprintf('Processed frame %d / %d\n', k, numFrames);
    end
end

%% 7) Close video
close(vw);
fprintf('Done. Video saved as: %s\n', outVideoName);

end
