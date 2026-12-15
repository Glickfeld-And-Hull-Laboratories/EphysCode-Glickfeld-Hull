function [p,mode] = lgn_make_positions( ...
    sx,sy,nc,onoffoffset,lagoffset,positions)
%LGN_MAKE_POSITIONS  Construct or load the four LGN populations.

ox = onoffoffset(1);
oy = onoffoffset(2);

if isempty(positions)
    mode = 'random';
    p.xs = normrnd(0,sx,1,nc);
    p.ys = normrnd(0,sy,1,nc);
    p.xsoff = normrnd(ox,sx,1,nc);
    p.ysoff = normrnd(oy,sy,1,nc);
    p.xs2 = normrnd(lagoffset,sx,1,nc);
    p.ys2 = normrnd(0,sy,1,nc);
    p.xs2off = normrnd(ox+lagoffset,sx,1,nc);
    p.ys2off = normrnd(oy,sy,1,nc);
elseif isstruct(positions)
    mode = 'structure';
    p = positions;
    fields = {'xs','ys','xsoff','ysoff','xs2','ys2','xs2off','ys2off'};
    for fieldIndex = 1:numel(fields)
        p.(fields{fieldIndex}) = p.(fields{fieldIndex})(:)';
    end
else
    mode = 'numeric_ON';
    p.xs = positions(:,1)';
    p.ys = positions(:,2)';
    nc = size(positions,1);
    p.xsoff = normrnd(ox,sx,1,nc);
    p.ysoff = normrnd(oy,sy,1,nc);
    p.xs2 = normrnd(lagoffset,sx,1,nc);
    p.ys2 = normrnd(0,sy,1,nc);
    p.xs2off = normrnd(ox+lagoffset,sx,1,nc);
    p.ys2off = normrnd(oy,sy,1,nc);
end

end
