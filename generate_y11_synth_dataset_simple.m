function generate_y11_synth_dataset_simple(outRoot)
% بسيط: يشتغل على السيناريو الحالي فقط
% ويطلع صور + YOLO TXT من camLog و vehicle_boxes_truth

    if nargin < 1
        outRoot = 'y11_synth_dataset_simple';
    end

    mdl = 'HighwayLaneFollowingTestBench';

    % خليك في نفس فولدر الموديل
    here = fileparts(mfilename('fullpath'));
    cd(here);

    % فولدر الخرج
    if ~exist(outRoot,'dir')
        mkdir(outRoot);
    end
    imgDir = fullfile(outRoot,'images');
    lblDir = fullfile(outRoot,'labels');
    if ~exist(imgDir,'dir'); mkdir(imgDir); end
    if ~exist(lblDir,'dir'); mkdir(lblDir); end

    % شغّل Simulation واحدة
    simOut = sim(mdl,'ReturnWorkspaceOutputs','on');

    % --- GT من logsout ---
    logs = simOut.logsout;
    gtSig = logs.get('vehicle_boxes_truth');
    gtTS  = gtSig.Values;     % timeseries
    gt    = gtTS.Data;        % غالباً [N x 4 x Nf] أو [4 x N x Nf]

    % ظبط شكل الـ GT ليبقى [N x 4 x numFrames]
    if size(gt,2) == 4
        % [N x 4 x F] جاهزة
    elseif size(gt,1) == 4
        % [4 x N x F] -> [N x 4 x F]
        gt = permute(gt,[2 1 3]);
    else
        error('شكل vehicle_boxes_truth مش متوقع.');
    end

    % --- الكاميرا من camLog في الـ base workspace ---
    if ~evalin('base','exist(''camLog'',''var'')')
        error('camLog مش موجود في base workspace. تأكد إن بلوك To Workspace اسمه camLog.');
    end
    camTS = evalin('base','camLog');   % timeseries
    cam   = camTS.Data;                % [H x W x 3 x numFrames_cam]

    numFrames_cam = size(cam,4);
    numFrames_gt  = size(gt, 3);
    numFrames     = min(numFrames_cam,numFrames_gt);

    fprintf('Using %d frames (cam & GT).\n',numFrames);

    % لوب على الفريمات بدون Augmentation
    for f = 1:numFrames
        I = cam(:,:,:,f);       % صورة
        B = gt(:,:,f);          % صناديق [N x 4] = [x y w h]

        % شيل الصناديق الفاضية (w<=0 أو h<=0)
        B = B(B(:,3) > 0 & B(:,4) > 0, :);
        if isempty(B)
            continue;
        end

        [H,W,~] = size(I);

        % اسماء الملفات
        imgName = sprintf('f%05d.png',f);
        imgPath = fullfile(imgDir,imgName);
        lblPath = fullfile(lblDir,strrep(imgName,'.png','.txt'));

        % اكتب الصورة
        imwrite(I,imgPath);

        % اكتب YOLO label
        writeYoloLabelFile(lblPath,B,H,W);
    end

    fprintf('DONE. images in %s, labels in %s\n',imgDir,lblDir);
end


function writeYoloLabelFile(lblPath,B,H,W)
% B: [N x 4] = [x y w h] in pixels
% YOLO: class cx cy w h (normalized)

    fid = fopen(lblPath,'w');
    if isempty(B)
        fclose(fid);
        return;
    end

    for i = 1:size(B,1)
        x = B(i,1); y = B(i,2); w = B(i,3); h = B(i,4);

        cx = (x + w/2) / W;
        cy = (y + h/2) / H;
        nw = w / W;
        nh = h / H;

        fprintf(fid,'0 %.6f %.6f %.6f %.6f\n',cx,cy,nw,nh);
    end
    fclose(fid);
end
