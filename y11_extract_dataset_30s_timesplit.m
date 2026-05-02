%% Extract 30s dataset with TIME-BASED split (NO leakage)
%% Train: 0–20s | Val: 20–30s
imgs = camLog.Data;
t = camLog.Time;
outTrain = 'dataset/train/images'; outVal = 'dataset/val/images';
labTrain = 'dataset/train/labels'; labVal = 'dataset/val/labels';
mkdir(outTrain); mkdir(outVal); mkdir(labTrain); mkdir(labVal);
for i = 1:numel(t)
  fname = sprintf('frame_%04d.png', i);
  if t(i) <= 20
    imwrite(imgs(:,:,:,i), fullfile(outTrain, fname));
    writeYoloLabelFromGT(i, fullfile(labTrain, replace(fname,'.png','.txt')));
  else
    imwrite(imgs(:,:,:,i), fullfile(outVal, fname));
    writeYoloLabelFromGT(i, fullfile(labVal, replace(fname,'.png','.txt')));
  end
end
disp('DONE: 30s dataset extracted with time-based split');
