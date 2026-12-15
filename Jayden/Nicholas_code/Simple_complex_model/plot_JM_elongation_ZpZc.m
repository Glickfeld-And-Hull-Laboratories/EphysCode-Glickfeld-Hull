function results = plot_JM_elongation_ZpZc()
% Sweep the supplied _JM model without opening its per-condition figures.
% Baseline = mean(Zp-Zc); amplitude = max(Zp-Zc)-min(Zp-Zc).
% All numerical conventions match the pasted _JM function, including its
% 12-direction templates and 360-sample thresholded F1 calculation.
elongation = unique([linspace(1,3,101), 3.5/3, 5/3]);
phase = 0:1:359; % half-open full cycle; no duplicate 360-degree endpoint
offset = 2; wv = 20; sx = 3; lag = 36; threshold = 0.12;
dirs = 0:30:330;
t = 2*pi*(0:359)/360;
k = 2*pi/wv;
delta = nan(numel(elongation),numel(phase));
for j = 1:numel(elongation)
    sy = sx*elongation(j);
    W = 0.5*exp(-0.5*k^2*(sx^2*cosd(dirs).^2 + sy^2*sind(dirs).^2)) ...
        .*(1-exp(1i*k*offset*cosd(dirs))*exp(-1i*deg2rad(lag)));
    pattern = f1jm(W,threshold,t);
    component = circshift(pattern,2)+circshift(pattern,-2);
    shiftP = mod((0:11)+2,12)+1;
    shiftM = mod((0:11)-2,12)+1;
    for p = 1:numel(phase)
        plaid = f1jm(W(shiftP)+exp(1i*deg2rad(phase(p)))*W(shiftM),threshold,t);
        cp = corrcoef(plaid,pattern); cc = corrcoef(plaid,component);
        ct = corrcoef(component,pattern);
        rp = cp(1,2); rc = cc(1,2); rt = ct(1,2);
        Rp = (rp-rc*rt)/sqrt((1-rc^2)*(1-rt^2));
        Rc = (rc-rp*rt)/sqrt((1-rp^2)*(1-rt^2));
        % _JM's ztrans_right uses only the first correlation argument.
        delta(j,p) = sqrt(12-3)*(atanh(Rp)-atanh(Rc));
    end
end
if ~isreal(delta) || any(~isfinite(delta(:)))
    error('JM:InvalidZ','Nonfinite/complex Z values; inspect degenerate correlations.');
end
baseline = mean(delta,2);
amplitude = max(delta,[],2)-min(delta,[],2);
results = struct('elongation',elongation(:),'sigma_y',sx*elongation(:), ...
    'phase_deg',phase,'Zp_minus_Zc',delta,'baseline',baseline, ...
    'amplitude',amplitude,'parameters',[offset wv sx lag threshold]);
fig = figure('Color','w','Position',[100 100 1000 430]);
subplot(1,2,1); plot(elongation,baseline,'k-','LineWidth',1.8);
ylabel('Mean Zp - Zc across phase'); title('Baseline'); decorate();
subplot(1,2,2); plot(elongation,amplitude,'k-','LineWidth',1.8);
ylabel('max(Zp - Zc) - min(Zp - Zc)'); title('Amplitude (peak-to-peak range)'); decorate();
out = fileparts(mfilename('fullpath'));
save(fullfile(out,'JM_elongation_ZpZc_results.mat'),'results');
print(fig,fullfile(out,'JM_elongation_ZpZc.png'),'-dpng','-r200');
writetable(table(elongation(:),sx*elongation(:),baseline,amplitude, ...
    'VariableNames',{'elongation','sigma_y','mean_Zp_minus_Zc','range_Zp_minus_Zc'}), ...
    fullfile(out,'JM_elongation_ZpZc.csv'));
end

function amp = f1jm(W,threshold,t)
% Preserve the supplied _JM implementation, including conjugate transpose.
s = max(0,real(W(:)*exp(1i*t))-threshold);
amp = reshape(abs((2/numel(t))*(s*exp(-1i*t)')),size(W));
end

function decorate()
xlabel('RF elongation (sigma_y / sigma_x)'); grid on; box off;
xline(3.5/3,'--','sigma_y = 3.5');
xline(5/3,'--','sigma_y = 5');
end
