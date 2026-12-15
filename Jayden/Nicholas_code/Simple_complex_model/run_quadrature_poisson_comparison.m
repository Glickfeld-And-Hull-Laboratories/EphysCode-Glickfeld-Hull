function results = run_quadrature_poisson_comparison(nCells,nTrials,duration,peakRate,spontRate)
% Compare the same quadrature RF population with and without Poisson counts.
% Requires Statistics and Machine Learning Toolbox (poissrnd).
% Counts are independent across conditions/trials. Templates are estimated
% from noisy grating responses, not borrowed from noiseless predictions.
% Example: results=run_quadrature_poisson_comparison(300,20,1,40,2);
if nargin<1, nCells=300; end
if nargin<2, nTrials=20; end
if nargin<3, duration=1; end
if nargin<4, peakRate=40; end
if nargin<5, spontRate=2; end
validateattributes(nTrials,{'numeric'},{'scalar','integer','positive'});
validateattributes(duration,{'numeric'},{'scalar','real','finite','positive'});
validateattributes(peakRate,{'numeric'},{'scalar','real','finite','positive'});
validateattributes(spontRate,{'numeric'},{'scalar','real','finite','nonnegative'});
if exist('poissrnd','file')~=2
    error('Quadrature:Toolbox','Poisson comparison requires poissrnd (Statistics and Machine Learning Toolbox).');
end
base=run_quadrature_RF_population(nCells);
rng(29); % reproducible spike noise, separate from RF generation
% Per-cell gain: preferred sampled grating evokes peakRate above spontaneous.
% Apply this SAME gain to every grating/plaid condition for that cell.
gain=peakRate./max(base.grating,[],2);
gratingRate=spontRate+bsxfun(@times,base.grating,gain);
plaidRate=spontRate+bsxfun(@times,base.plaid,gain);
exposure=nTrials*duration;
% Sum of nTrials independent Poisson counts is exactly Poisson with the
% summed mean. This produces the exact trial-averaged count distribution
% without allocating a large trial array. Counts are not spike timestamps.
gratingCounts=poissrnd(gratingRate*exposure);
plaidCounts=poissrnd(plaidRate*exposure);
observedGrating=gratingCounts/exposure;
observedPlaid=plaidCounts/exposure;
zp=nan(nCells,numel(base.phase_deg)); zc=zp;
for c=1:nCells
    g=observedGrating(c,:);
    component=circshift(g,2)+circshift(g,-2);
    for p=1:numel(base.phase_deg)
        [zp(c,p),zc(c,p)]=score(g,component,observedPlaid(c,:,p));
    end
end
d=zp-zc; valid=all(isfinite(d),2);
baseline=nan(nCells,1); amplitude=baseline;
baseline(valid)=mean(d(valid,:),2);
amplitude(valid)=max(d(valid,:),[],2)-min(d(valid,:),[],2);
summary=base.parameters;
summary.poisson_mean=baseline; summary.poisson_range=amplitude;
summary.poisson_valid=valid;
results=struct('noiseless',base,'summary',summary,'poisson_Zp',zp, ...
    'poisson_Zc',zc,'poisson_Zp_minus_Zc',d, ...
    'expected_grating_rate',gratingRate,'expected_plaid_rate',plaidRate, ...
    'grating_counts_total',gratingCounts,'plaid_counts_total',plaidCounts, ...
    'nTrials',nTrials,'duration_seconds',duration, ...
    'peak_evoked_rate',peakRate,'spontaneous_rate',spontRate);
fig=figure('Color','w','Position',[60 60 1250 740]);
for version=1:2
    if version==1
        a=summary.mean_Zp_minus_Zc; b=summary.range_Zp_minus_Zc;
        ok=summary.valid; curve=base.Zp_minus_Zc; label='Noiseless';
    else
        a=baseline; b=amplitude; ok=valid; curve=d; label='Poisson';
    end
    subplot(2,3,(version-1)*3+1); imagesc(base.phase_deg,1:nCells,curve); colorbar;
    xlabel('Plaid phase (deg)'); ylabel('Cell'); title([label ': Zp - Zc']);
    subplot(2,3,(version-1)*3+2); scatter(summary.elongation(ok),a(ok),15,'filled');
    xlabel('Elongation'); ylabel('Mean Zp - Zc'); title([label ': baseline']); grid on;
    subplot(2,3,(version-1)*3+3); scatter(summary.elongation(ok),b(ok),15,'filled');
    xlabel('Elongation'); ylabel('Range of Zp - Zc'); title([label ': amplitude']); grid on;
end
% Identical axis limits support direct visual comparison.
for column=1:3
    a1=subplot(2,3,column); a2=subplot(2,3,column+3);
    if column==1
        limits=[min([a1.CLim a2.CLim]),max([a1.CLim a2.CLim])];
        set([a1 a2],'CLim',limits);
    else
        limits=[min([a1.YLim a2.YLim]),max([a1.YLim a2.YLim])];
        set([a1 a2],'YLim',limits);
    end
end
out=fileparts(mfilename('fullpath'));
print(fig,fullfile(out,'quadrature_poisson_comparison.png'),'-dpng','-r180');
writetable(summary,fullfile(out,'quadrature_poisson_comparison.csv'));
save(fullfile(out,'quadrature_poisson_comparison.mat'),'results');
fprintf('Finite at every phase: noiseless %d/%d; Poisson %d/%d.\n',sum(summary.valid),nCells,sum(valid),nCells);
end

function [zp,zc]=score(pattern,component,response)
rp=correlation(response,pattern); rc=correlation(response,component);
rt=correlation(pattern,component);
Rp=(rp-rc*rt)/sqrt((1-rc^2)*(1-rt^2));
Rc=(rc-rp*rt)/sqrt((1-rp^2)*(1-rt^2));
zp=NaN; zc=NaN;
if isreal(Rp)&&isfinite(Rp)&&abs(Rp)<1, zp=3*atanh(Rp); end
if isreal(Rc)&&isfinite(Rc)&&abs(Rc)<1, zc=3*atanh(Rc); end
end

function r=correlation(a,b)
a=a-mean(a); b=b-mean(b); den=norm(a)*norm(b);
if den==0, r=NaN; else, r=sum(a.*b)/den; end
end
