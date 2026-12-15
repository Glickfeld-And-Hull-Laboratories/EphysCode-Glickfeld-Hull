function result = lgn_selectivity(oris,f1,f1v,p)
%LGN_SELECTIVITY  Orientation/direction selectivity and RF covariance.

result.os = composi(oris,f1);
result.osv = composi(oris,f1v);
result.ds = compdsi(oris,f1);

[result.peakF1,result.prefIdx] = max(f1);
nDirections = numel(oris);
result.nullIdx = mod(result.prefIdx-1+nDirections/2,nDirections)+1;
result.orthIdx = mod([result.prefIdx-1+nDirections/4, ...
    result.prefIdx-1-nDirections/4],nDirections)+1;
nullF1 = f1(result.nullIdx);
orthF1 = mean(f1(result.orthIdx));
result.peakF1DSI = (result.peakF1-nullF1)/ ...
    max(result.peakF1+nullF1,eps);
result.peakF1OSI = (result.peakF1-orthF1)/ ...
    max(result.peakF1+orthF1,eps);
result.prefDir = oris(result.prefIdx);
result.nullDir = oris(result.nullIdx);
result.orthDirs = oris(result.orthIdx);

x = [p.xs p.xsoff];
y = [p.ys p.ysoff];
result.ar = eig(cov([x-mean(x);y-mean(y)]'))';
if numel(result.ar) == 1, result.ar = [0 result.ar]; end
end
