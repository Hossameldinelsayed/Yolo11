function b_out = yolo11_rescale_to_frame(b_in, netHW, frameHW)
% Rescale [x y w h] from network input size (netHW=[H W]) to frame size.
% Converts from 0-based (YOLO-style) to 1-based pixel coordinates.

b_out = double(b_in);
if isempty(b_out), return; end

Hn = netHW(1); Wn = netHW(2);
Hf = frameHW(1); Wf = frameHW(2);

sx = Wf / Wn;
sy = Hf / Hn;

% scale x,w by sx ; y,h by sy
b_out(:,1) = b_out(:,1) * sx;   % x
b_out(:,3) = b_out(:,3) * sx;   % w
b_out(:,2) = b_out(:,2) * sy;   % y
b_out(:,4) = b_out(:,4) * sy;   % h

% --- +1 origin shift: YOLO 0-based -> MATLAB 1-based ---
b_out(:,1:2) = b_out(:,1:2) + 1;

% round + keep positive sizes
b_out(:,1:2) = round(b_out(:,1:2));
b_out(:,3:4) = max(round(b_out(:,3:4)),1);

% clamp strictly inside image (defensive)
b_out(:,1) = min(max(b_out(:,1),1), Wf-1);
b_out(:,2) = min(max(b_out(:,2),1), Hf-1);
b_out(:,3) = min(b_out(:,3), Wf - b_out(:,1));
b_out(:,4) = min(b_out(:,4), Hf - b_out(:,2));
b_out(:,3) = max(b_out(:,3),1);
b_out(:,4) = max(b_out(:,4),1);
end
