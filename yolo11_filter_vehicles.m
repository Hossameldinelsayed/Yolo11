function [b, s] = yolo11_filter_vehicles(b_all, s_all, lcat)
% YOLOv11 filter (BYPASS MODE) — for debugging
% الهدف: نلغي أي فلترة تمامًا عشان نعرف المشكلة من detector ولا من الفلتر

% لو مفيش ديتكشن خالص
if isempty(b_all)
    b = zeros(0,4,'double');
    s = zeros(0,1,'single');
    return;
end

% رجّع الديتكشنز كما هي (بدون thresholds / size filter / cap / sorting)
b = double(b_all);   % [N x 4] = [x y w h] بالبكسل
s = single(s_all);   % [N x 1] = scores
[b, s] = yolo11_temporal_gate(b, s);

end
