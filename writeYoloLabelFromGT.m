function writeYoloLabelFromGT(frameIdx, outLabelPath)
% GT comes as numeric array: [N x 4 x T] = [x y w h] pixels

gt = evalin('base','groundTruthVehicles');   % timeseries
A  = gt.Data;                                % N x 4 x T

N = size(A,1);
T = size(A,3);
if frameIdx > T
    fid=fopen(outLabelPath,'w'); fclose(fid); 
    return;
end

imgW = 1024; imgH = 768;

fid = fopen(outLabelPath,'w');

for k = 1:N
    bbox = squeeze(A(k,:,frameIdx)); % [x y w h]
    if all(bbox==0) || any(isnan(bbox))
        continue;
    end

    xc = (bbox(1)+bbox(3)/2)/imgW;
    yc = (bbox(2)+bbox(4)/2)/imgH;
    w  = bbox(3)/imgW;
    h  = bbox(4)/imgH;

    fprintf(fid,'0 %.6f %.6f %.6f %.6f\n',xc,yc,w,h);
end

fclose(fid);
end
