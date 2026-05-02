function generate_y11_sources_fullscene(outRoot, stride)
% Extract source frames across the FULL scenario duration
% Uses logged camera + GT already available in TestBench logs (vehicle_boxes_truth)
%
% outRoot: folder name
% stride: take every Nth frame (e.g., 3 or 5)

if nargin<1, outRoot="y11_sources_fullscene"; end
if nargin<2, stride=3; end

outImg = fullfile(outRoot,'images','train');
outLbl = fullfile(outRoot,'labels','train');
if ~exist(outImg,'dir'); mkdir(outImg); end
if ~exist(outLbl,'dir'); mkdir(outLbl); end

% Run once to get logs (use your existing working TestBench)
simOut = sim('HighwayLaneFollowingTestBench','ReturnWorkspaceOutputs','on');
L = simOut.logsout;

% Find camera frames signal (try common names)
cam = [];
names = string(L.getElementNames);
cands = ["camera","cam","camLog","FrontCamera","camera_frames","video"];
for k=1:numel(cands)
    idx = find(contains(lower(names), lower(cands(k))), 1);
    if ~isempty(idx)
        cam = L.get(names(idx)).Values;
        break;
    end
end
if isempty(cam)
    error("Camera signal not found in logsout. Check logged signals names.");
end

% Ground-truth vehicle boxes (already in your logs list)
gt = L.get('vehicle_boxes_truth').Values;

N = numel(cam.Time);
count = 0;

for t = 1:stride:N
    I = cam.Data(:,:,:,t);
    if isempty(I), continue; end
    I = uint8(I);

    % gt format varies; handle as [num x 4] in pixels if possible
    B = gt.Data(:,:,t);
    B = squeeze(B);

    % keep valid boxes (w,h > 0)
    if isempty(B), continue; end
    if size(B,2) ~= 4, continue; end

    keep = (B(:,3)>1) & (B(:,4)>1);
    B = B(keep,:);
    if isempty(B), continue; end

    count = count + 1;
    fname = sprintf("src_%06d.png",count);
    imwrite(I, fullfile(outImg,fname));

    % write YOLO txt (class 0 vehicle)
    [H,W,~]=size(I);
    writeYoloTxt(fullfile(outLbl, erase(fname,'.png')+".txt"), B, W, H);
end

fprintf("DONE: extracted %d source frames across full scene into %s\n", count, outRoot);

end

function writeYoloTxt(p, B, W, H)
fid=fopen(p,'w');
for i=1:size(B,1)
    x=B(i,1); y=B(i,2); w=B(i,3); h=B(i,4);
    cx=(x+w/2)/W; cy=(y+h/2)/H; ww=w/W; hh=h/H;
    fprintf(fid,"0 %.6f %.6f %.6f %.6f\n",cx,cy,ww,hh);
end
fclose(fid);
end
