function [B,S] = yolo11_detect_entry(Frame)
% Wrapper: YOLOv11 Python bridge
% Outputs:
%   B [15x4] double  [x y w h]
%   S [15x1] single  confidence

    [Boxes, ScoresAll, ~] = yolo11_py_detect_entry(Frame);

    % تثبيت البوكسات
    B = double(Boxes);
    if size(B,2) ~= 4
        B = zeros(15,4,'double');
    end

    % ✅ FIX: collapse class scores → single confidence
    % ScoresAll: [15 x 4]
    if ndims(ScoresAll) == 2 && size(ScoresAll,2) > 1
        S = single(max(ScoresAll, [], 2));
    else
        S = single(ScoresAll);
    end

    % تثبيت الأبعاد
    if numel(S) ~= 15
        S = zeros(15,1,'single');
    else
        S = reshape(S,15,1);
    end
end
