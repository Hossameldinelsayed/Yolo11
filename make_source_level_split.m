function make_source_level_split(srcRoot, dstRoot, trainRatio)
% Split by ORIGINAL source frames (before augmentation)
% srcRoot should have images/train + labels/train (the original 40)
% Output:
%  dstRoot/orig/images/train|val
%  dstRoot/orig/labels/train|val

if nargin<1, srcRoot='synthetic_dataset_y11'; end
if nargin<2, dstRoot='synthetic_dataset_y11_srcsplit'; end
if nargin<3, trainRatio=0.8; end

srcImg = fullfile(srcRoot,'images','train');
srcLbl = fullfile(srcRoot,'labels','train');

imgs = dir(fullfile(srcImg,'*.png'));
assert(~isempty(imgs),"No source images found in %s",srcImg);

N = numel(imgs);
idx = randperm(N);
nTr = round(trainRatio*N);
trIdx = idx(1:nTr);
vaIdx = idx(nTr+1:end);

outImgTr = fullfile(dstRoot,'orig','images','train');
outImgVa = fullfile(dstRoot,'orig','images','val');
outLblTr = fullfile(dstRoot,'orig','labels','train');
outLblVa = fullfile(dstRoot,'orig','labels','val');

if ~exist(outImgTr,'dir'); mkdir(outImgTr); end
if ~exist(outImgVa,'dir'); mkdir(outImgVa); end
if ~exist(outLblTr,'dir'); mkdir(outLblTr); end
if ~exist(outLblVa,'dir'); mkdir(outLblVa); end

for k=1:numel(trIdx)
    f = imgs(trIdx(k)).name;
    b = erase(f,'.png');
    copyfile(fullfile(srcImg,f), fullfile(outImgTr,f));
    copyfile(fullfile(srcLbl,b+".txt"), fullfile(outLblTr,b+".txt"));
end

for k=1:numel(vaIdx)
    f = imgs(vaIdx(k)).name;
    b = erase(f,'.png');
    copyfile(fullfile(srcImg,f), fullfile(outImgVa,f));
    copyfile(fullfile(srcLbl,b+".txt"), fullfile(outLblVa,b+".txt"));
end

fprintf("Source-level split done: %d train sources, %d val sources -> %s\n",numel(trIdx),numel(vaIdx),dstRoot);
end
