function results = run_JM_poisson_comparison(nTrials,parameters,peakRate,cycleSeconds,spontRate)
% Poisson spike-count counterpart of the _JM threshold-linear simple cell.
% Each trial contains one full cycle. Counts are sampled in 360 phase bins.
% Example: results=run_JM_poisson_comparison(20,[2 20 3 3.5 36 .12]);
% parameters: offset,wavelength,sigma_x,sigma_y,lag_deg,threshold.
% Sweeps sigma_y; other parameters fixed. Base MATLAB; no toolbox needed.
if nargin<1, nTrials=20; end
if nargin<2, parameters=[2 20 3 3.5 36 .12]; end
if nargin<3, peakRate=40; end
if nargin<4, cycleSeconds=1; end
if nargin<5, spontRate=2; end
validateattributes(nTrials,{'numeric'},{'scalar','integer','positive'});
validateattributes(parameters,{'numeric'},{'vector','numel',6,'real','finite'});
assert(all(parameters(2:4)>0)&&parameters(6)>=0,'Wavelength and sigmas must be positive; threshold nonnegative.');
validateattributes(peakRate,{'numeric'},{'scalar','real','finite','positive'});
validateattributes(cycleSeconds,{'numeric'},{'scalar','real','finite','positive'});
validateattributes(spontRate,{'numeric'},{'scalar','real','finite','nonnegative'});
previous=rng; cleanup=onCleanup(@() rng(previous)); %#ok<NASGU>
rng(53);
elongation=unique([linspace(1,3,51),3.5/parameters(3),5/parameters(3),parameters(4)/parameters(3)]);
phase=0:6:354; dirs=0:30:330; N=360; t=2*pi*(0:N-1)/N;
dt=cycleSeconds/N; basis=exp(-1i*t).';
delta=nan(numel(elongation),numel(phase),2);
gratingF1=zeros(numel(elongation),12,2);
plaidF1=zeros(numel(elongation),12,numel(phase),2);
gains=nan(numel(elongation),1);
for c=1:numel(elongation)
    sy=parameters(3)*elongation(c); k=2*pi/parameters(2);
    W=.5*exp(-.5*k^2*(parameters(3)^2*cosd(dirs).^2+sy^2*sind(dirs).^2)) ...
        .*(1-exp(1i*k*parameters(1)*cosd(dirs))*exp(-1i*deg2rad(parameters(5))));
    signal=max(0,real(W(:)*exp(1i*t))-parameters(6));
    % Same gain for every direction and plaid phase of this RF.
    % Calibrate to the peak sampled grating waveform above spontaneous rate.
    if max(signal(:))==0, continue; end
    gain=peakRate/max(signal(:)); gains(c)=gain;
    [g,gNoise]=responses(signal,gain);
    gratingF1(c,:,1)=g; gratingF1(c,:,2)=gNoise;
    ip=mod((0:11)+2,12)+1; im=mod((0:11)-2,12)+1;
    for ph=1:numel(phase)
        Z=W(ip)+exp(1i*deg2rad(phase(ph)))*W(im);
        signal=max(0,real(Z(:)*exp(1i*t))-parameters(6));
        [p,pNoise]=responses(signal,gain);
        plaidF1(c,:,ph,1)=p; plaidF1(c,:,ph,2)=pNoise;
        delta(c,ph,1)=score(g,p);
        delta(c,ph,2)=score(gNoise,pNoise);
    end
end
baseline=nan(numel(elongation),2); amplitude=baseline;
for version=1:2
    d=delta(:,:,version); valid=all(isfinite(d),2);
    baseline(valid,version)=mean(d(valid,:),2);
    amplitude(valid,version)=max(d(valid,:),[],2)-min(d(valid,:),[],2);
end
results=struct('parameters',parameters,'elongation',elongation(:), ...
    'phase_deg',phase,'directions_deg',dirs,'Zp_minus_Zc',delta, ...
    'baseline',baseline,'amplitude',amplitude,'grating_F1',gratingF1, ...
    'plaid_F1',plaidF1,'nTrials',nTrials,'cycle_seconds',cycleSeconds, ...
    'peak_evoked_rate',peakRate,'spontaneous_rate',spontRate,'gain',gains, ...
    'version_labels',{{'noiseless','Poisson'}},'seed',53);
fig=figure('Color','w','Position',[80 80 1150 680]);
subplot(2,2,1); plot(elongation,baseline,'LineWidth',1.5); grid on;
xlabel('sigma_y / sigma_x'); ylabel('Mean Zp - Zc'); legend('Noiseless','Poisson');
subplot(2,2,2); plot(elongation,amplitude,'LineWidth',1.5); grid on;
xlabel('sigma_y / sigma_x'); ylabel('Range of Zp - Zc'); legend('Noiseless','Poisson');
[~,example]=min(abs(elongation-parameters(4)/parameters(3)));
subplot(2,2,3); plot(phase,squeeze(delta(example,:,:)),'LineWidth',1.5); grid on;
xlabel('Relative plaid phase (deg)'); ylabel('Zp - Zc'); legend('Noiseless','Poisson');
title(sprintf('Selected sigma_y = %.3g',parameters(3)*elongation(example)));
subplot(2,2,4); plot(dirs,squeeze(gratingF1(example,:,:)),'-o','LineWidth',1.5); grid on;
xlabel('Grating direction (deg)'); ylabel('F1 (spikes/s)'); legend('Noiseless','Poisson');
out=fileparts(mfilename('fullpath'));
save(fullfile(out,'JM_poisson_comparison.mat'),'results');
writetable(table(elongation(:),baseline(:,1),baseline(:,2),amplitude(:,1),amplitude(:,2), ...
    'VariableNames',{'elongation','mean_noiseless','mean_poisson','range_noiseless','range_poisson'}), ...
    fullfile(out,'JM_poisson_comparison.csv'));
print(fig,fullfile(out,'JM_poisson_comparison.png'),'-dpng','-r180');

    function [f,fNoise]=responses(signal,gain)
        rate=spontRate+gain*signal;
        % Aggregate independent trials in each bin: exact Poisson additivity.
        counts=poissonCounts(rate*dt*nTrials);
        psth=counts/(dt*nTrials);
        f=((2/N)*abs(rate*basis)).';
        fNoise=((2/N)*abs(psth*basis)).';
    end
end

function d=score(g,p)
c=circshift(g,2)+circshift(g,-2);
rp=cor(g,p); rc=cor(c,p); rt=cor(g,c);
Rp=(rp-rc*rt)/sqrt((1-rc^2)*(1-rt^2));
Rc=(rc-rp*rt)/sqrt((1-rp^2)*(1-rt^2));
d=NaN;
if isreal(Rp)&&isreal(Rc)&&isfinite(Rp)&&isfinite(Rc)&&abs(Rp)<1&&abs(Rc)<1
    d=3*(atanh(Rp)-atanh(Rc));
end
end

function r=cor(a,b)
a=a-mean(a); b=b-mean(b); den=norm(a)*norm(b);
if den==0, r=NaN; else, r=sum(a.*b)/den; end
end

function counts=poissonCounts(lambda)
pieces=max(1,ceil(max(lambda(:))/15)); mu=lambda/pieces;
counts=zeros(size(lambda));
for j=1:pieces
    u=rand(size(mu)); prob=exp(-mu); cumulative=prob;
    draw=zeros(size(mu)); active=u>cumulative;
    while any(active(:))
        draw(active)=draw(active)+1;
        prob(active)=prob(active).*mu(active)./draw(active);
        cumulative(active)=cumulative(active)+prob(active);
        active=u>cumulative;
    end
    counts=counts+draw;
end
end
