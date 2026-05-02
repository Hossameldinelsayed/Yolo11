function extract_frames_from_testbench_video(videoPath, outDir, stride)
% Extract frames from TestBench recorded video to build sources across full scene
% videoPath: path to forwardFacingCamera.mp4 (or your saved video)
% outDir: output folder for images
% stride: take every Nth frame (e.g., 3 or 5)

if nargin<1 || videoPath==""
    videoPath = "forwardFacingCamera.mp4";
end
if nargin<2 || outDir==""
    outDir = "y11_sources_fullscene_from_video";
end
if nargin<3, stride = 3; end

if ~exist(videoPath,'file')
    error("Video not found: %s", videoPath);
end

imgDir = fullfile(outDir,'images');
if ~exist(imgDir,'dir'); mkdir(imgDir); end

vr = VideoReader(videoPath);
k = 0; outIdx = 0;

% optional: save mapping frame->time
meta = zeros(0,2); % [outIdx, timeSec]

while hasFrame(vr)
    frame = readFrame(vr);
    k = k + 1;

    if mod(k-1, stride) ~= 0
        continue;
    end

    outIdx = outIdx + 1;
    fn = sprintf("src_%06d.png", outIdx);
    imwrite(frame, fullfile(imgDir, fn));

    meta(end+1,:) = [outIdx, vr.CurrentTime]; %#ok<AGROW>
end

writematrix(meta, fullfile(outDir,"frame_time_map.csv"));
fprintf("DONE: extracted %d frames to %s (stride=%d)\n", outIdx, outDir, stride);
fprintf("Saved mapping: %s\n", fullfile(outDir,"frame_time_map.csv"));

end
