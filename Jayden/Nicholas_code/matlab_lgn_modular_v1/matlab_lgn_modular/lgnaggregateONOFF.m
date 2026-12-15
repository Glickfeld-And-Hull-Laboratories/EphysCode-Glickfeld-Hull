function [os,osv,ds,Zp,Zc,Zpv,Zcv,ar,peakF1DSI,peakF1OSI,info] = ...
    lgnaggregateONOFF(sx,sy,nc,thresh,onoffoffset,c50,SF, ...
    lagoffset,sph,positions)
%LGNAGGREGATEONOFF  Modular ON/OFF, lagged/nonlagged feedforward model.

if nargin < 7 || isempty(SF), SF = 0.05; end
wv = 1/SF;
rfWidthX = 4*sx;
if nargin < 5 || isempty(onoffoffset), onoffoffset = [0.8*rfWidthX 0]; end
if nargin < 6 || isempty(c50), c50 = 10; end
if nargin < 8 || isempty(lagoffset), lagoffset = rfWidthX/6; end
if nargin < 9 || isempty(sph), sph = 2*pi*lagoffset/rfWidthX; end
if nargin < 10, positions = []; end

[positionStruct,positionMode] = lgn_make_positions( ...
    sx,sy,nc,onoffoffset,lagoffset,positions);
nc = numel(positionStruct.xs);

stimulus = lgn_make_stimulus(positionStruct,wv,sph,0.5);
response = lgn_compute_responses(stimulus,thresh,c50);
pattern = lgn_pattern_component(response.f1,response.pf1, ...
    response.f1v,response.pf1v);
selectivity = lgn_selectivity(stimulus.oris,response.f1, ...
    response.f1v,positionStruct);

os = selectivity.os;
osv = selectivity.osv;
ds = selectivity.ds;
Zp = pattern.Zp;
Zc = pattern.Zc;
Zpv = pattern.Zpv;
Zcv = pattern.Zcv;
ar = selectivity.ar;
peakF1DSI = selectivity.peakF1DSI;
peakF1OSI = selectivity.peakF1OSI;

info = struct;
info.positionStruct = positionStruct;
info.positionMode = positionMode;
info.xs = positionStruct.xs;
info.ys = positionStruct.ys;
info.xsoff = positionStruct.xsoff;
info.ysoff = positionStruct.ysoff;
info.xs2 = positionStruct.xs2;
info.ys2 = positionStruct.ys2;
info.xs2off = positionStruct.xs2off;
info.ys2off = positionStruct.ys2off;
info.sx = sx;
info.sy = sy;
info.nc = nc;
info.thresh = thresh;
info.c50 = c50;
info.SF = SF;
info.wv = wv;
info.rfWidthX = rfWidthX;
info.onoffoffset = onoffoffset;
info.lagoffset = lagoffset;
info.sph = sph;
info.rfCenterRandomized = false;
info.basePositionDeg = [0 0];
info.modelName = mfilename;
info.modelVersion = 'modular-orientation-v3-v1';

info = copy_fields(info,stimulus, ...
    {'grph','gramp','plph','plamp','phs','rphs'});
info = copy_fields(info,response);
info = copy_fields(info,pattern);
info = copy_fields(info,selectivity);
end


function target = copy_fields(target,source,exclude)

if nargin < 3, exclude = {}; end
names = fieldnames(source);
for fieldIndex = 1:numel(names)
    if ~ismember(names{fieldIndex},exclude)
        target.(names{fieldIndex}) = source.(names{fieldIndex});
    end
end

end
