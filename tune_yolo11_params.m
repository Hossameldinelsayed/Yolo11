% tune_yolo11_params.m
% Grid search على بارامترات YOLOv11 داخل HighwayLaneFollowingTestBench

% نتاكد إننا في فولدر المثال
cd('C:\Users\Hossa\Documents\MATLAB\Examples\R2024b\autonomous_control\HighwayLaneFollowingExample9\HighwayLaneFollowing');

% نحمل الـ workspace الأصلي في الـ base workspace
load HighwayLaneWorkspace_fromShipping.mat

% نخلي السيمولينك يستخدم YOLOv11
detectorVariant = "YOLOv11";

% قوائم البارامترات اللي هنجربها
scoreThrList = 0.40:0.05:0.80;   % ممكن تغيّرها بعدين
nmsIouList   = [0.50 0.60 0.70];
topKList     = [10 15];

results = [];
idx = 0;

for scoreThr = scoreThrList
    for nmsIou = nmsIouList
        for topK = topKList

            idx = idx + 1;
            fprintf('=== Try %d: scoreThr=%.2f, nmsIou=%.2f, topK=%d ===\n', ...
                idx, scoreThr, nmsIou, topK);

            % نبعت البارامترات للـ workspace عشان yolo11_fixed_outputs يستخدمها
            assignin('base','y11_scoreThr', single(scoreThr));
            assignin('base','y11_nmsIou',   nmsIou);
            assignin('base','y11_topK',     int32(topK));

            % نشغّل السيموليشن
            simOut = sim('HighwayLaneFollowingTestBench', ...
                "StopTime","20", ...
                "ReturnWorkspaceOutputs","on");

            % نقرأ اللوجز
            L   = simOut.logsout;
            get = @(n)L.getElement(n).Values.Data;

            TP = sum(get('True Positives Boxes'));
            FP = sum(get('False Positives Boxes'));
            FN = sum(get('False Negatives Boxes'));

            prec = TP / (TP + FP);
            rec  = TP / (TP + FN);
            F1   = 2 * prec * rec / (prec + rec);

            % نخزن النتيجة
            results(idx).scoreThr  = scoreThr; %#ok<*AGROW>
            results(idx).nmsIou    = nmsIou;
            results(idx).topK      = topK;
            results(idx).TP        = TP;
            results(idx).FP        = FP;
            results(idx).FN        = FN;
            results(idx).Precision = prec;
            results(idx).Recall    = rec;
            results(idx).F1        = F1;

            fprintf('    TP=%d, FP=%d, FN=%d, Prec=%.4f, Rec=%.4f, F1=%.4f\n', ...
                TP, FP, FN, prec, rec, F1);
        end
    end
end

% نحول النتائج لجدول في الـ base workspace
T = struct2table(results);

% نرتّب الجدول بناءً على F1 تنازلياً
T = sortrows(T, 'F1', 'descend');

% نعرض الجدول كامل
disp(T);

% نعرض أحسن صف بس
bestRow = T(1,:);
disp('========== BEST CONFIG ==========');
disp(bestRow);
