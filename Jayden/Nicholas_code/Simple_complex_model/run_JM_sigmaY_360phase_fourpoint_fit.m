function results = run_JM_sigmaY_360phase_fourpoint_fit(sigmaY,makePlots)
% Original JM SIMPLE-cell model: dense Zp-Zc curve versus a four-phase fit.
% Run: results = run_JM_sigmaY_360phase_fourpoint_fit;
% Optional cells: run_JM_sigmaY_360phase_fourpoint_fit([3 3.5 5 7 10]);
% No quadrature pooling, spikes, noise, or external helper files.
% Same equations as pasted rfSingleCycleStaticFigure4PhasePolarThreshold_JM.
% Dense curve: 360 measured phases, 0:359 deg. The 360-deg endpoint is
% duplicated ONLY for drawing. The fit sees ONLY 0/90/180/270 deg.
% Fit: baseline + cosineCoeff*cos(phi) + sineCoeff*sin(phi).
if nargin<1, sigmaY=3:10; end
if nargin<2, makePlots=true; end
validateattributes(sigmaY,{'numeric'},{'vector','nonempty','real','finite','positive'});
sigmaY=sigmaY(:); nCells=numel(sigmaY);
offset=2; wavelength=20; sx=3; lag=36; threshold=.12;
directions=0:30:330; phase=(0:359)'; fitPhase=[0;90;180;270]; fitIndex=fitPhase+1;
t=2*pi*(0:359)/360; k=2*pi/wavelength;
ip=mod((0:11)+2,12)+1; im=mod((0:11)-2,12)+1;
zp=nan(360,nCells); zc=zp; nearSingular=false(360,nCells); grating=zeros(12,nCells);
corrP=zp; corrC=zp; partialP=zp; partialC=zp; corrTemplates=nan(nCells,1);
gOSI=nan(nCells,1); gOSI12=gOSI;
pdDeg=gOSI; preferredGratingF1=gOSI; pdPlaidF1=zp;
for c=1:nCells
    sy=sigmaY(c);
    W=.5*exp(-.5*k^2*(sx^2*cosd(directions).^2+sy^2*sind(directions).^2)) ...
        .*(1-exp(1i*k*offset*cosd(directions))*exp(-1i*deg2rad(lag)));
    g=f1(W,threshold,t); grating(:,c)=g(:);
    % Same doubled-angle resultant definition as global_osi in the older
    % stage-ablation script. Use 1-degree tuning for the primary gOSI.
    fineDirs=0:359;
    Wfine=.5*exp(-.5*k^2*(sx^2*cosd(fineDirs).^2+sy^2*sind(fineDirs).^2)) ...
        .*(1-exp(1i*k*offset*cosd(fineDirs))*exp(-1i*deg2rad(lag)));
    fineResponse=f1(Wfine,threshold,t);
    [preferredGratingF1(c),pdIndex]=max(fineResponse);
    pdDeg(c)=fineDirs(pdIndex);
    componentDirs=pdDeg(c)+[-60 60];
    Wpd=.5*exp(-.5*k^2*(sx^2*cosd(componentDirs).^2+sy^2*sind(componentDirs).^2)) ...
        .*(1-exp(1i*k*offset*cosd(componentDirs))*exp(-1i*deg2rad(lag)));
    if sum(fineResponse)>0
        gOSI(c)=abs(sum(fineResponse.*exp(2i*deg2rad(fineDirs))))/sum(fineResponse);
    end
    if sum(g)>0, gOSI12(c)=abs(sum(g.*exp(2i*deg2rad(directions))))/sum(g); end
    component=circshift(g,2)+circshift(g,-2);
    for ph=1:360
        p=f1(W(ip)+exp(1i*deg2rad(phase(ph)))*W(im),threshold,t);
        [zp(ph,c),zc(ph,c),nearSingular(ph,c),corrP(ph,c),corrC(ph,c), ...
            partialP(ph,c),partialC(ph,c),corrTemplates(c)]=zscores(g,component,p);
        % Temporal F1 of the plaid at the preferred PATTERN direction.
        % Relative phase shifts the PD-60 component, as in the original JM.
        pdPlaidF1(ph,c)=f1(Wpd(2)+exp(1i*deg2rad(phase(ph)))*Wpd(1),threshold,t);
    end
end
z=zp-zc; samples=z(fitIndex,:);
design=[ones(4,1) cosd(fitPhase) sind(fitPhase)];
denseDesign=[ones(360,1) cosd(phase) sind(phase)];
coefficients=nan(3,nCells); fitted=nan(360,nCells);
amplitude=nan(nCells,1); peakPhase=amplitude; meanDense=amplitude;
rangeDense=amplitude; r2Dense=amplitude; r2Four=amplitude;
denseMod=amplitude; holdoutR2=amplitude; meanZc=amplitude;
holdout=true(360,1); holdout(fitIndex)=false;
finitePhases=sum(isfinite(z),1).'; validFit=all(isfinite(samples),1).';
for c=1:nCells
    if validFit(c)
        coefficients(:,c)=design\samples(:,c);
        fitted(:,c)=denseDesign*coefficients(:,c);
        amplitude(c)=hypot(coefficients(2,c),coefficients(3,c));
        peakPhase(c)=mod(atan2d(coefficients(3,c),coefficients(2,c)),360);
        if amplitude(c)<1e-12, peakPhase(c)=NaN; end
        r2Four(c)=fitR2(samples(:,c),design*coefficients(:,c));
    end
    if finitePhases(c)==360
        meanDense(c)=mean(z(:,c)); rangeDense(c)=max(z(:,c))-min(z(:,c));
        denseCoefficients=denseDesign\z(:,c);
        denseMod(c)=hypot(denseCoefficients(2),denseCoefficients(3));
        meanZc(c)=mean(zc(:,c));
        if validFit(c)
            r2Dense(c)=fitR2(z(:,c),fitted(:,c));
            holdoutR2(c)=fitR2(z(holdout,c),fitted(holdout,c));
        end
    end
end
summary=table(sigmaY,repmat(sx,nCells,1),sigmaY/sx,finitePhases,validFit, ...
    meanDense,rangeDense,coefficients(1,:).',amplitude,2*amplitude,peakPhase,r2Four,r2Dense, ...
    'VariableNames',{'SigmaY_deg','SigmaX_deg','Elongation','FinitePhases','ValidFourPhaseFit', ...
    'DenseMean','DenseFullRange','FitBaseline','FitAmplitude','FitFullRange','FitPeakPhase_deg','R2_fourPoints','R2_full360'});
summary.gOSI=gOSI; summary.gOSI_12directions=gOSI12;
summary.DenseFirstHarmonicAmplitude=denseMod;
summary.PhaseMeanZc=meanZc; summary.R2_heldout356=holdoutR2;
summary.NearSingularPhases=sum(nearSingular,1).';
summary.StableForSummary=finitePhases==360 & validFit & ~any(nearSingular,1).';
normalizedPD=nan(size(pdPlaidF1)); pdMod360=nan(nCells,1); pdMod4=pdMod360; pdHalfRange=pdMod360;
for c=1:nCells
    if isfinite(preferredGratingF1(c))&&preferredGratingF1(c)>0
        normalizedPD(:,c)=pdPlaidF1(:,c)/preferredGratingF1(c);
        pdMod360(c)=2/360*abs(sum(normalizedPD(:,c).*exp(-1i*deg2rad(phase))));
        beta=design\normalizedPD(fitIndex,c);
        pdMod4(c)=hypot(beta(2),beta(3));
        pdHalfRange(c)=(max(normalizedPD(:,c))-min(normalizedPD(:,c)))/2;
    end
end
summary.PreferredDirection_deg=pdDeg; summary.PreferredGratingF1=preferredGratingF1;
summary.PDNormalizedModulation360=pdMod360; summary.PDNormalizedModulation4=pdMod4;
summary.PDNormalizedHalfRange=pdHalfRange;
results=struct('parameters_fixed',[offset wavelength sx lag threshold],'sigma_y',sigmaY, ...
    'directions_deg',directions,'phase_deg',phase,'Zp',zp,'Zc',zc,'Zp_minus_Zc',z, ...
    'fit_phase_deg',fitPhase,'fit_samples',samples,'fit_coefficients',coefficients, ...
    'fit_Zp_minus_Zc',fitted,'grating_F1',grating,'summary',summary, ...
    'near_singular_correlations',nearSingular, ...
    'corr_p',corrP,'corr_c',corrC,'Rp',partialP,'Rc',partialC, ...
    'corr_templates',corrTemplates, ...
    'pd_plaid_F1',pdPlaidF1,'pd_plaid_normalized',normalizedPD, ...
    'fit_definition','baseline + cosineCoeff*cos(phi) + sineCoeff*sin(phi); ONLY four samples fitted');
% Numerical-only mode for downstream reports: reuse the model, do not open
% the old eight-example figure or overwrite its standalone outputs.
if ~makePlots, return; end
% Shared limits permit comparison of absolute Zp-Zc across cells.
finiteValues=[z(isfinite(z));fitted(isfinite(fitted))];
if isempty(finiteValues), sharedLimits=[-1 1];
else
    lo=min(finiteValues); hi=max(finiteValues); padding=max(.05*(hi-lo),.1);
    sharedLimits=[lo-padding hi+padding];
end
cols=min(4,nCells); rows=ceil(nCells/cols);
fig=figure('Color','w','Position',[40 40 370*cols 320*rows+65]);
layout=tiledlayout(fig,rows,cols,'TileSpacing','compact','Padding','compact');
for c=1:nCells
    ax=nexttile(layout); hold(ax,'on');
    plot(ax,[phase;360],[z(:,c);z(1,c)],'Color',[0 .35 .7],'LineWidth',1.5);
    plot(ax,[phase;360],[fitted(:,c);fitted(1,c)],'Color',[.85 .3 .1],'LineWidth',1.5);
    scatter(ax,fitPhase,samples(:,c),35,'k','filled');
    xlim(ax,[0 360]); ylim(ax,sharedLimits); xticks(ax,0:90:360); grid(ax,'on');
    xlabel(ax,'Plaid relative phase (deg)'); ylabel(ax,'Zp - Zc');
    title(ax,{sprintf('sigma_y = %g deg; elongation %.2f',sigmaY(c),sigmaY(c)/sx), ...
        sprintf('Dense range %.2f; fitted amplitude %.2f; R^2_{360} %.2f',rangeDense(c),amplitude(c),r2Dense(c))},'FontSize',9);
    if c==1
        legend(ax,'360-phase JM response','Sine fit from 4 phases','4 fit samples','Location','best','FontSize',8);
    end
end
title(layout,{'Original JM simple-cell model: dense phase curve versus four-point first-harmonic fit', ...
    'offset 2 deg; wavelength 20 deg; sigma_x 3 deg; OFF lag 36 deg; threshold 0.12'},'FontSize',12);
out=fullfile(fileparts(mfilename('fullpath')),'JM_sigmaY_360phase_fourpoint_fit');
if ~exist(out,'dir'), mkdir(out); end
save(fullfile(out,'results.mat'),'results'); writetable(summary,fullfile(out,'summary.csv'));
[phaseGrid,cellGrid]=ndgrid(phase,1:nCells);
isFitPhase=ismember(phaseGrid(:),fitPhase);
writetable(table(sigmaY(cellGrid(:)),phaseGrid(:),zp(:),zc(:),z(:),fitted(:),isFitPhase, ...
    'VariableNames',{'SigmaY_deg','PlaidPhase_deg','Zp','Zc','Zp_minus_Zc','FourPointSineFit','UsedForFit'}), ...
    fullfile(out,'phase_curves.csv'));
exportgraphics(fig,fullfile(out,'dense_vs_fourpoint_fit.pdf'),'ContentType','vector');
exportgraphics(fig,fullfile(out,'dense_vs_fourpoint_fit.png'),'Resolution',180);
savefig(fig,fullfile(out,'dense_vs_fourpoint_fit.fig'));
disp(summary); fprintf('Saved plots and numerical results to %s\n',out);
if any(finitePhases<360)
    warning('JM:UndefinedZ','Some Z scores are undefined. They remain NaN; ranges require all 360 finite phases.');
end
if any(nearSingular(:))
    warning('JM:NearSingularZ','Some correlations are near +/-1, where Fisher Z is sensitive to precision. See results.near_singular_correlations.');
end
end

function amplitude=f1(W,threshold,t)
signal=max(0,real(W(:)*exp(1i*t))-threshold);
% Literal F1 formula from original JM, including conjugate transpose.
amplitude=reshape(abs((2/numel(t))*(signal*exp(-1i*t)')),size(W));
end

function [zp,zc,nearSingular,rp,rc,Rp,Rc,rt]=zscores(g,c,p)
rp=cor(p,g); rc=cor(p,c); rt=cor(g,c);
Rp=(rp-rc*rt)/sqrt((1-rc^2)*(1-rt^2));
Rc=(rc-rp*rt)/sqrt((1-rp^2)*(1-rt^2)); zp=NaN; zc=NaN;
nearSingular=any(abs([rp rc rt Rp Rc])>1-1e-8);
% Fisher transform scaled by sqrt(12-3), matching original JM.
% Singular correlations are retained as undefined, never clipped.
if isreal(Rp)&&isfinite(Rp)&&abs(Rp)<1, zp=3*atanh(Rp); end
if isreal(Rc)&&isfinite(Rc)&&abs(Rc)<1, zc=3*atanh(Rc); end
end

function r=cor(a,b)
a=a-mean(a); b=b-mean(b); den=norm(a)*norm(b);
if den==0, r=NaN; else, r=sum(a.*b)/den; end
end

function r2=fitR2(y,predicted)
sst=sum((y-mean(y)).^2); sse=sum((y-predicted).^2);
if sst==0, r2=NaN; else, r2=1-sse/sst; end
end
