function result = lgn_pattern_component(f1,pf1,f1v,pf1v)
%LGN_PATTERN_COMPONENT  Pattern/component correlations and partial Z scores.

nPlaid = size(pf1,1);
fields = {'Rp','Rc','Rpv','Rcv','corrPred','corrPredV', ...
    'Zp','Zc','Zpv','Zcv'};
for fieldIndex = 1:numel(fields)
    result.(fields{fieldIndex}) = zeros(1,nPlaid);
end
result.corrPred(:) = NaN;
result.corrPredV(:) = NaN;

for plaidIndex = 1:nPlaid
    [result.Rp(plaidIndex),result.Rc(plaidIndex)] = ...
        plcomptest(f1,pf1(plaidIndex,:),120);
    result.Zp(plaidIndex) = ztrans_right( ...
        [result.Rp(plaidIndex),result.Rc(plaidIndex)],12);
    result.Zc(plaidIndex) = ztrans_right( ...
        [result.Rc(plaidIndex),result.Rp(plaidIndex)],12);

    [result.Rpv(plaidIndex),result.Rcv(plaidIndex)] = ...
        plcomptest(f1v,pf1v(plaidIndex,:),120);
    result.Zpv(plaidIndex) = ztrans_right( ...
        [result.Rpv(plaidIndex),result.Rcv(plaidIndex)],12);
    result.Zcv(plaidIndex) = ztrans_right( ...
        [result.Rcv(plaidIndex),result.Rpv(plaidIndex)],12);
end

result.pf1Range = max(pf1,[],2)-min(pf1,[],2);
result.pf1Std = std(pf1,0,2);
end
