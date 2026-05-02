function prepare_y11_split(rootDir, trainRatio)
% تقسيم صور + لابل إلى train / val لفورمات YOLO
% rootDir   = 'y11_synth_dataset_simple'
% trainRatio= 0.8 (يعني 80% تدريب)

    if nargin < 1
        rootDir = 'y11_synth_dataset_simple';
    end
    if nargin < 2
        trainRatio = 0.8;
    end

    imgDir = fullfile(rootDir,'images');
    lblDir = fullfile(rootDir,'labels');

    % فولدرات الهدف
    imgTrainDir = fullfile(imgDir,'train');
    imgValDir   = fullfile(imgDir,'val');
    lblTrainDir = fullfile(lblDir,'train');
    lblValDir   = fullfile(lblDir,'val');

    % إنشاء الفولدرات لو مش موجودة
    if ~exist(imgTrainDir,'dir'); mkdir(imgTrainDir); end
    if ~exist(imgValDir,'dir');   mkdir(imgValDir);   end
    if ~exist(lblTrainDir,'dir'); mkdir(lblTrainDir); end
    if ~exist(lblValDir,'dir');   mkdir(lblValDir);   end

    % قراءة كل الصور
    imgs = dir(fullfile(imgDir,'*.png'));
    n = numel(imgs);
    if n == 0
        error('لا توجد صور في %s', imgDir);
    end

    % Shuffle
    idx = randperm(n);
    nTrain = floor(trainRatio * n);

    trainIdx = idx(1:nTrain);
    valIdx   = idx(nTrain+1:end);

    % نقل ملفات train
    for k = trainIdx
        imgName = imgs(k).name;
        [~,base,~] = fileparts(imgName);
        lblName = [base '.txt'];

        movefile(fullfile(imgDir,imgName), fullfile(imgTrainDir,imgName), 'f');
        if exist(fullfile(lblDir,lblName),'file')
            movefile(fullfile(lblDir,lblName), fullfile(lblTrainDir,lblName), 'f');
        end
    end

    % نقل ملفات val
    for k = valIdx
        imgName = imgs(k).name;
        [~,base,~] = fileparts(imgName);
        lblName = [base '.txt'];

        movefile(fullfile(imgDir,imgName), fullfile(imgValDir,imgName), 'f');
        if exist(fullfile(lblDir,lblName),'file')
            movefile(fullfile(lblDir,lblName), fullfile(lblValDir,lblName), 'f');
        end
    end

    fprintf('Split done: %d train, %d val.\n', numel(trainIdx), numel(valIdx));
end
