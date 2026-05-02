function expand_yolo_dataset_offline(srcRoot, dstRoot, copiesPerImage)
% يوسع الداتا offline من images+labels الحالية (train فقط)
% srcRoot مثال: 'synthetic_dataset_y11'
% dstRoot مثال: 'synthetic_dataset_y11_expanded_raw'
% copiesPerImage مثال: 50 => ~2000 صورة

if nargin < 1, srcRoot = 'synthetic_dataset_y11'; end
if nargin < 2, dstRoot = 'synthetic_dataset_y11_expanded_raw'; end
if nargin < 3, copiesPerImage = 50; end

srcImg = fullfile(srcRoot,'images','val');
srcLbl = fullfile(srcRoot,'labels','val');

imgs = dir(fullfile(srcImg,'*.png'));
if isempty(imgs)
    error("No PNGs found in %s", srcImg);
end

dstImg = fullfile(dstRoot,'images');
dstLbl = fullfile(dstRoot,'labels');
if ~exist(dstImg,'dir'); mkdir(dstImg); end
if ~exist(dstLbl,'dir'); mkdir(dstLbl); end

outIdx = 1;

for i = 1:numel(imgs)
    imgName = imgs(i).name;
    base = erase(imgName,'.png');
    lblPath = fullfile(srcLbl, base + ".txt");

    I = im2double(imread(fullfile(srcImg,imgName)));
    [H,W,~] = size(I);

    B = readYoloTxt(lblPath, W, H); % [N x 4] pixel [x y w h]
    if isempty(B), continue; end

    for c = 1:copiesPerImage
        rng(100000*i + c);

        aug.brightnessGain = randRange(0.75, 1.30);
        aug.brightnessBias = randRange(-0.06, 0.06);
        aug.noiseStd       = randRange(0.00, 0.02);
        aug.fogAlpha       = randRange(0.00, 0.35);

        shiftMax = randi([0 30]);
        aug.shiftX = randi([-shiftMax shiftMax]);
        aug.shiftY = randi([-shiftMax shiftMax]);

        [J, B2] = applyAug(I, B, aug, W, H);

        if isempty(B2), continue; end

        outName = sprintf("aug_%06d.png", outIdx);
        imwrite(J, fullfile(dstImg, outName));
        writeYoloTxt(fullfile(dstLbl, erase(outName,'.png') + ".txt"), B2, W, H);

        outIdx = outIdx + 1;
    end
end

fprintf("DONE: wrote %d augmented samples into %s\n", outIdx-1, dstRoot);

end

% -------- helpers --------
function B = readYoloTxt(p, W, H)
if ~exist(p,'file'), B = zeros(0,4); return; end
t = strtrim(fileread(p));
if isempty(t), B = zeros(0,4); return; end
lines = splitlines(t);
B = zeros(0,4);
for k=1:numel(lines)
    s = strtrim(lines{k});
    if s=="" , continue; end
    v = sscanf(s,'%f');
    if numel(v) < 5, continue; end
    cx=v(2); cy=v(3); ww=v(4); hh=v(5);
    x = (cx - ww/2)*W;
    y = (cy - hh/2)*H;
    w = ww*W;
    h = hh*H;
    B(end+1,:) = [x y w h]; %#ok<AGROW>
end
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

function [J,B2] = applyAug(I,B,aug,W,H)
dx=aug.shiftX; dy=aug.shiftY;
J = imtranslate(I,[dx dy],'FillValues',0);

B2 = B;
B2(:,1)=B2(:,1)+dx;
B2(:,2)=B2(:,2)+dy;

B2 = clipBoxes(B2, W, H);
if isempty(B2)
    J = I;
    B2 = clipBoxes(B, W, H);
end

J = J.*aug.brightnessGain + aug.brightnessBias;
J = min(max(J,0),1);

if aug.fogAlpha>0
    fogColor=0.9;
    F=fogColor*ones(size(J));
    a=aug.fogAlpha;
    J=(1-a)*J + a*F;
end

if aug.noiseStd>0
    J = imnoise(J,'gaussian',0,aug.noiseStd^2);
end

J = im2uint8(J);
end

function Bc = clipBoxes(B, W, H)
x=B(:,1); y=B(:,2); w=B(:,3); h=B(:,4);
x2=x+w; y2=y+h;

x=max(1,min(x,W-2));
y=max(1,min(y,H-2));
x2=max(2,min(x2,W));
y2=max(2,min(y2,H));

w=x2-x; h=y2-y;
keep=(w>4)&(h>4);
Bc=[x(keep) y(keep) w(keep) h(keep)];
end

function v = randRange(a,b)
v=a+(b-a)*rand;
end
