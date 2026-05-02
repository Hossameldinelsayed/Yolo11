function iou = bbox_iou_xywh(b1, b2)
% b1, b2: [x y w h] (pixels)
b1 = double(b1(:)'); b2 = double(b2(:)');

ax1 = b1(1); ay1 = b1(2); ax2 = b1(1)+b1(3); ay2 = b1(2)+b1(4);
bx1 = b2(1); by1 = b2(2); bx2 = b2(1)+b2(3); by2 = b2(2)+b2(4);

ix1 = max(ax1,bx1); iy1 = max(ay1,by1);
ix2 = min(ax2,bx2); iy2 = min(ay2,by2);

iw = max(0, ix2-ix1); ih = max(0, iy2-iy1);
inter = iw*ih;

areaA = max(0,ax2-ax1)*max(0,ay2-ay1);
areaB = max(0,bx2-bx1)*max(0,by2-by1);

den = areaA + areaB - inter;
if den <= 0, iou = 0; else, iou = inter/den; end
end
