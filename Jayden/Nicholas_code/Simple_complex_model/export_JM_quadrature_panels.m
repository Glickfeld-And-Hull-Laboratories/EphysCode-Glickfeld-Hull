function allResults = export_JM_quadrature_panels(parameterSets)
% Export inspectable panels for the matched _JM four-filter complex model.
% Run: allResults = export_JM_quadrature_panels;
% Or:  allResults = export_JM_quadrature_panels([2 20 3 3.5 36 .12]);
% Columns: offset,wavelength,sigma_x,sigma_y,OFF_lag_deg,threshold.
% No spike generation: rectified outputs and energy use model units.
% Four spatial filters: original, x-Hilbert partner, and their negatives.
% Plaid components are full strength, matching _JM (not contrast-matched).
% Direction labels follow _JM's exp(+i*k*x+i*t) convention.
if nargin<1, parameterSets=[2 20 3 3.5 36 .12;2 20 3 5 36 .12]; end
validateattributes(parameterSets,{'numeric'},{'2d','real','finite','nonempty'});
assert(size(parameterSets,2)==6,'Each parameter row must contain six values.');
assert(all(all(parameterSets(:,2:4)>0))&&all(parameterSets(:,6)>=0),'Invalid sizes or threshold.');
root=fullfile(fileparts(mfilename('fullpath')),'JM_quadrature_panels');
if ~exist(root,'dir'), mkdir(root); end
allResults=cell(size(parameterSets,1),1);
for caseIndex=1:size(parameterSets,1)
    p=parameterSets(caseIndex,:); t=2*pi*(0:359)/360;
    phasePlot=rad2deg(t); directions=0:30:330; plaidPhases=[0 90 180 270];
    fine=0:.5:359.5; filterPhases=[0 90 180 270];
    folder=fullfile(root,sprintf('case_%02d_sigmaY_%g',caseIndex,p(4)));
    if ~exist(folder,'dir'), mkdir(folder); end
    H=weights(directions,p); Hfine=weights(fine,p);
    [~,~,~,g]=waveforms(H,p(6),t);
    [~,~,~,gFine]=waveforms(Hfine,p(6),t);
    [~,preferredIndex]=max(gFine); preferred=fine(preferredIndex);
    [gratingLinear,gratingRect,gratingContributions,gratingPooled]=waveforms(weights(preferred,p),p(6),t);
    gratingMetrics=metrics(gratingPooled); simpleMetrics=metrics(gratingRect(1,:));
    nullIndex=mod(preferredIndex-1+numel(fine)/2,numel(fine))+1;
    DSI=(gFine(preferredIndex)-gFine(nullIndex))/(gFine(preferredIndex)+gFine(nullIndex)+eps);
    % Panel A: the actual spatial profiles, before their OFF temporal delay.
    extent=4*max(p(3:4))+abs(p(1)); N=512;
    x=(-N/2:N/2-1)*2*extent/N; [xx,yy]=meshgrid(x);
    on=exp(-.5*((xx/p(3)).^2+(yy/p(4)).^2));
    off=exp(-.5*(((xx-p(1))/p(3)).^2+(yy/p(4)).^2));
    freq=[0:N/2-1 -N/2:-1]; mult=-1i*sign(freq); mult(N/2+1)=0;
    onQ=real(ifft(bsxfun(@times,fft(on,[],2),mult),[],2));
    offQ=real(ifft(bsxfun(@times,fft(off,[],2),mult),[],2));
    onFilters=cat(3,on,onQ,-on,-onQ); offFilters=cat(3,off,offQ,-off,-offQ);
    fig=newFigure();
    for j=1:4
        subplot(2,4,j); imagesc(x,x,onFilters(:,:,j)); axis image xy; caxis([-1 1]);
        title(sprintf('ON: %d deg filter',filterPhases(j))); xlabel('Visual deg'); ylabel('Visual deg');
        subplot(2,4,j+4); imagesc(x,x,-offFilters(:,:,j)); axis image xy; caxis([-1 1]);
        title(sprintf('Signed OFF: delay %.0f deg',p(5))); xlabel('Visual deg'); ylabel('Visual deg');
    end
    sgtitle('A: Each column is ON + signed delayed OFF; colors indicate spatial weights');
    exportPanel(fig,folder,'A_four_filter_RF_components');
    % Panel B: grating tuning and temporal classification before averaging.
    fig=newFigure(); subplot(2,2,1);
    plot(fine,gFine,'k','LineWidth',1.5); hold on; scatter(directions,g,30,'k','filled');
    xlabel('Direction label (deg)'); ylabel('Cycle-mean pooled energy'); grid on;
    title(sprintf('B: grating tuning; PD %.1f deg, DSI %.3f',preferred,DSI));
    subplot(2,2,2); plot(phasePlot,gratingLinear','LineWidth',1); grid on;
    xlabel('Temporal phase (deg)'); ylabel('Linear filter output'); filterLegend();
    subplot(2,2,3); plot(phasePlot,gratingRect','LineWidth',1); grid on;
    xlabel('Temporal phase (deg)'); ylabel('Thresholded filter output'); filterLegend();
    subplot(2,2,4); plot(phasePlot,gratingPooled,'k','LineWidth',1.7); hold on;
    yline(gratingMetrics(1),'--','F0'); grid on; xlabel('Temporal phase (deg)'); ylabel('Pooled energy');
    title(sprintf('F0 %.4g; F1 %.4g; F1/F0 %.4g',gratingMetrics(1:3)));
    exportPanel(fig,folder,'B_grating_tuning_and_F1F0');
    % Compute all polar tuning curves using cycle-mean pooled energy.
    ip=mod((0:11)+2,12)+1; im=mod((0:11)-2,12)+1;
    tuning=zeros(4,12); zp=nan(4,1); zc=zp;
    raw=zeros(4,4,360); rect=raw; contributions=raw; pooled=zeros(4,360);
    compMinus=weights(preferred-60,p); compPlus=weights(preferred+60,p);
    componentA=raw; componentB=raw;
    for ph=1:4
        relative=exp(1i*deg2rad(plaidPhases(ph)));
        [~,~,~,tuning(ph,:)]=waveforms(H(:,ip)+relative*H(:,im),p(6),t);
        [zp(ph),zc(ph)]=scores(g,tuning(ph,:));
        % Same convention as _JM: phase shift applied to PD-60 component.
        a=real(relative*compMinus*exp(1i*t)); b=real(compPlus*exp(1i*t));
        componentA(ph,:,:)=reshape(a,[1 4 360]); componentB(ph,:,:)=reshape(b,[1 4 360]);
        [r,s,e,total]=waveforms(relative*compMinus+compPlus,p(6),t);
        raw(ph,:,:)=reshape(r,[1 4 360]); rect(ph,:,:)=reshape(s,[1 4 360]);
        contributions(ph,:,:)=reshape(e,[1 4 360]); pooled(ph,:)=total;
    end
    % Panels C: component traces and linear sums, all four filters explicit.
    fig=newFigure();
    for ph=1:4
        for j=1:4
            subplot(4,4,(ph-1)*4+j);
            plot(phasePlot,squeeze(componentA(ph,j,:)),'--','Color',[.7 .4 .1]); hold on;
            plot(phasePlot,squeeze(componentB(ph,j,:)),':','Color',[.5 .3 .7]);
            plot(phasePlot,squeeze(raw(ph,j,:)),'k','LineWidth',1.2); yline(p(6),'--');
            title(sprintf('Plaid %d deg; filter %d deg',plaidPhases(ph),filterPhases(j)));
            if ph==4, xlabel('Temporal phase (deg)'); end
            if j==1, ylabel('Linear output'); end
        end
    end
    sgtitle('C: Components (dashed/dotted), linear sum (black), threshold (horizontal)');
    exportPanel(fig,folder,'C_component_inputs_and_linear_sums');
    % Panels D: individual thresholded outputs, energy contributions, pool.
    fig=newFigure(); plaidMetrics=zeros(4,5);
    for ph=1:4
        subplot(4,3,(ph-1)*3+1); plot(phasePlot,squeeze(rect(ph,:,:))');
        ylabel(sprintf('Plaid %d deg',plaidPhases(ph))); title('Thresholded outputs'); grid on;
        subplot(4,3,(ph-1)*3+2); plot(phasePlot,squeeze(contributions(ph,:,:))');
        title('Squared contributions / 2'); grid on;
        subplot(4,3,(ph-1)*3+3); plot(phasePlot,pooled(ph,:),'k','LineWidth',1.5);
        plaidMetrics(ph,:)=metrics(pooled(ph,:));
        title(sprintf('Pool: F1/F0 %.3g',plaidMetrics(ph,3))); grid on;
        if ph==4, xlabel('Temporal phase (deg)'); end
    end
    sgtitle('D: Threshold / rectify, square, pool. No actual spikes are generated.');
    exportPanel(fig,folder,'D_rectification_energy_and_pooled_output');
    % Polar plots use separately peak-scaled templates, as in _JM.
    fig=newFigure(); component=circshift(g,2)+circshift(g,-2);
    for ph=1:4
        ax=polaraxes('Parent',fig,'Position',polarPosition(ph));
        theta=deg2rad([directions 360]);
        polarplot(ax,theta,[tuning(ph,:) tuning(ph,1)],'k-o','LineWidth',1.5); hold(ax,'on');
        pat=g*max(tuning(ph,:))/max(max(g),eps);
        cmp=component*max(tuning(ph,:))/max(max(component),eps);
        polarplot(ax,theta,[pat pat(1)],'b--'); polarplot(ax,theta,[cmp cmp(1)],'r--');
        title(ax,sprintf('Plaid %d deg; Zp %.2f, Zc %.2f',plaidPhases(ph),zp(ph),zc(ph)));
        if ph==1, legend(ax,'Plaid','Pattern prediction','Component prediction','Location','bestoutside'); end
    end
    exportPanel(fig,folder,'E_polar_plaid_tuning');
    % Dense phase diagnostics use the same 12 direction samples throughout.
    densePhase=0:2:358; denseZ=nan(size(densePhase));
    for ph=1:numel(densePhase)
        [~,~,~,curve]=waveforms(H(:,ip)+exp(1i*deg2rad(densePhase(ph)))*H(:,im),p(6),t);
        [a,b]=scores(g,curve); denseZ(ph)=a-b;
    end
    fig=newFigure(); plot(densePhase,denseZ,'k','LineWidth',1.5); grid on;
    xlabel('Plaid relative phase (deg)'); ylabel('Zp - Zc');
    title(sprintf('F: mean %.3g; full range %.3g',mean(denseZ),max(denseZ)-min(denseZ)));
    exportPanel(fig,folder,'F_Z_phase_curve');
    stats=array2table([simpleMetrics;gratingMetrics;plaidMetrics], ...
        'VariableNames',{'F0','F1','F1_F0','F2_F0','F4_F0'});
    stats.Condition=["Simple preferred grating";"Complex preferred grating"; ...
        "Complex plaid 0";"Complex plaid 90";"Complex plaid 180";"Complex plaid 270"];
    writetable(stats,fullfile(folder,'response_metrics.csv'));
    results=struct('parameters',p,'filter_phases',filterPhases,'direction_labels',directions, ...
        'preferred_direction',preferred,'DSI',DSI,'temporal_phase_deg',phasePlot, ...
        'grating_tuning',g,'grating_linear',gratingLinear,'grating_rectified',gratingRect, ...
        'grating_contributions',gratingContributions,'grating_pooled',gratingPooled, ...
        'plaid_phases',plaidPhases,'plaid_component_A',componentA,'plaid_component_B',componentB, ...
        'plaid_linear',raw,'plaid_rectified',rect,'plaid_contributions',contributions, ...
        'plaid_pooled',pooled,'plaid_tuning',tuning,'Zp',zp,'Zc',zc, ...
        'dense_phase',densePhase,'dense_Zp_minus_Zc',denseZ,'metrics',stats, ...
        'RF_x_deg',x,'RF_ON',onFilters,'RF_OFF',offFilters);
    save(fullfile(folder,'results.mat'),'results'); allResults{caseIndex}=results;
    fprintf('\nCase %d: %s\n',caseIndex,folder); disp(stats);
end
% Compact main figure: same calculation, simple-cell-style presentation.
plot_JM_quadrature_simple_format(allResults,root);
end

function H=weights(theta,p)
k=2*pi/p(2);
W=.5*exp(-.5*k^2*(p(3)^2*cosd(theta).^2+p(4)^2*sind(theta).^2)) ...
    .*(1-exp(1i*k*p(1)*cosd(theta))*exp(-1i*deg2rad(p(5))));
q=sign(cosd(theta)); q(abs(cosd(theta))<1e-12)=0;
H=[W;-1i*q.*W;-W;1i*q.*W];
end

function [raw,rect,contribution,pooled,meanEnergy]=waveforms(H,threshold,t)
% Scalar direction returns four branch waveforms; tuning callers only use mean.
n=size(H,2); allPool=zeros(n,numel(t));
for j=1:4
    r=real(H(j,:).'*exp(1i*t)); s=max(0,r-threshold);
    allPool=allPool+s.^2/2;
    if n==1
        raw(j,:)=r; rect(j,:)=s; contribution(j,:)=s.^2/2; %#ok<AGROW>
    end
end
if n~=1, raw=[]; rect=[]; contribution=[]; end
pooled=allPool; meanEnergy=mean(allPool,2).';
% For multi-direction callers the fourth output is the tuning curve.
if n~=1, pooled=meanEnergy; end
end

function m=metrics(wave)
f=2*abs(fft(wave))/numel(wave); dc=mean(wave);
if dc>0, ratios=f([2 3 5])/dc; else, ratios=[NaN NaN NaN]; end
m=[dc f(2) ratios];
end

function [zp,zc]=scores(g,p)
c=circshift(g,2)+circshift(g,-2);
rp=cor(g,p); rc=cor(c,p); rt=cor(g,c);
Rp=(rp-rc*rt)/sqrt((1-rc^2)*(1-rt^2));
Rc=(rc-rp*rt)/sqrt((1-rp^2)*(1-rt^2)); zp=NaN; zc=NaN;
if isreal(Rp)&&isfinite(Rp)&&abs(Rp)<1, zp=3*atanh(Rp); end
if isreal(Rc)&&isfinite(Rc)&&abs(Rc)<1, zc=3*atanh(Rc); end
end

function r=cor(a,b)
a=a-mean(a); b=b-mean(b); den=norm(a)*norm(b);
if den==0, r=NaN; else, r=sum(a.*b)/den; end
end

function fig=newFigure()
fig=figure('Color','w','Position',[50 50 1400 850]);
end

function exportPanel(fig,folder,name)
exportgraphics(fig,fullfile(folder,[name '.png']),'Resolution',180);
savefig(fig,fullfile(folder,[name '.fig']));
end

function filterLegend()
legend('0 deg','90 deg','180 deg','270 deg','Location','best');
end

function pos=polarPosition(j)
positions=[.06 .55 .34 .34;.56 .55 .34 .34;.06 .07 .34 .34;.56 .07 .34 .34];
pos=positions(j,:);
end
