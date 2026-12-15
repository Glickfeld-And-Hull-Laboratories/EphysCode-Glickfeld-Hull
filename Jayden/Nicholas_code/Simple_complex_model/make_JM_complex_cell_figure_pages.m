function results = make_JM_complex_cell_figure_pages(showFigures,individualPages)
% Construction first (sy=3.5), then matched plaid demonstrations (sy=3.5,5).
% Default: TWO figures, construction + paired cell comparison.
% Optional individual pages: make_JM_complex_cell_figure_pages(true,true).
% Run: results = make_JM_complex_cell_figure_pages;
% Export without opening windows: make_JM_complex_cell_figure_pages(false);
% Uses plot_JM_quadrature_simple_format.m for the compact comparison layout.
if nargin<1, showFigures=true; end
if nargin<2, individualPages=false; end
out=fullfile(fileparts(mfilename('fullpath')),'JM_complex_figure_pages');
if ~exist(out,'dir'), mkdir(out); end
sets=[2 20 3 3.5 36 .12;2 20 3 5 36 .12];
results=cell(2,1); manifest=cell(0,3); page=0;
for c=1:2, results{c}=calculate(sets(c,:)); end
if ~individualPages
    compactFigures(results,out,showFigures);
    return;
end
colors=lines(4); r=results{1}; t=r.timeDeg;
% PART 1: use a preferred single grating, so complex-cell classification is
% tested from temporal waveforms before any cycle averaging.
for j=1:4
    [f,ax]=canvas(sprintf('Construction: filter %d deg',90*(j-1)));
    imagesc(ax,r.x,r.x,r.RF(:,:,j)); axis(ax,'image'); axis(ax,'xy');
    clim=max(abs(r.RF(:))); caxis(ax,[-clim clim]);
    colormap(ax,redBlue()); xlabel(ax,'x (visual deg)'); ylabel(ax,'y (visual deg)');
    finish(f,ax,sprintf('01_construction_RF_%03d',90*(j-1)), ...
        'ON minus OFF spatial profile before temporal delay. OFF retains its 36-deg lag; 180/270 are sign reversals.');
end
[f,ax]=canvas('Construction: four linear filter responses');
plot(ax,t,r.gratingRaw','LineWidth',1.4); filterLegend(ax);
temporal(ax,'Linear response (model units)');
finish(f,ax,'01_construction_linear','Preferred single grating. Colors identify FILTER phase, not plaid phase.');
[f,ax]=canvas('Construction: threshold and rectify each filter');
plot(ax,t,r.gratingRect','LineWidth',1.4); filterLegend(ax);
temporal(ax,'Thresholded response (model units)');
finish(f,ax,'01_construction_rectified','s_j(t) = max(0, r_j(t) - 0.12). No spike generator.');
[f,ax]=canvas('Construction: square each thresholded response');
plot(ax,t,r.gratingEnergy','LineWidth',1.4); filterLegend(ax);
temporal(ax,'Contribution to energy');
finish(f,ax,'01_construction_squared','Each contribution is s_j(t)^2 / 2. All four contributions enter the pool.');
[f,ax]=canvas('Construction: pooled complex-cell response');
plot(ax,t,r.gratingPool,'k','LineWidth',1.7); hold(ax,'on'); yline(ax,mean(r.gratingPool),'--','F0');
temporal(ax,'Pooled energy'); m=metrics(r.gratingPool);
finish(f,ax,'01_construction_pooled',sprintf('Pool = sum_j s_j^2 / 2. F0 %.4g; F1 %.4g; F1/F0 %.3g; F4/F0 %.3g.',m(1),m(2),m(3),m(5)));
% Shared scales across BOTH RF sizes and all four plaid phases.
linearLimit=0; poolLimit=0; radialLimit=0;
for c=1:2
    q=results{c};
    linearLimit=max(linearLimit,max(abs([q.componentA(:);q.componentB(:);q.raw(:)])));
    poolLimit=max(poolLimit,max(q.pool(:)));
    radialLimit=max(radialLimit,max([q.gratingTuning(:);q.plaidTuning(:)]));
end
linearLimit=max(linearLimit,eps); poolLimit=max(poolLimit,eps); radialLimit=max(radialLimit,eps);
for c=1:2
    r=results{c}; prefix=sprintf('02_sy_%g',sets(c,4));
    [f,ax]=canvas(sprintf('Grating tuning: sigma_y = %g deg',sets(c,4)));
    plot(ax,r.dirs,r.gratingTuning,'k-o','LineWidth',1.5,'MarkerFaceColor','k'); hold(ax,'on');
    selected=[r.PD-60 r.PD r.PD+60];
    for j=1:3
        direction=mod(selected(j),360); [~,~,~,wave]=outputs(weights(direction,sets(c,:)),sets(c,6),r.t);
        plot(ax,direction,mean(wave),'ro','MarkerFaceColor','r');
        labels={'C-','A (PD)','C+'}; text(ax,direction,mean(wave),['  ' labels{j}],'FontSize',11);
    end
    xlim(ax,[0 360]); xticks(ax,0:60:360); ylim(ax,[0 radialLimit*1.15]);
    xlabel(ax,'Direction label (deg)'); ylabel(ax,'Cycle-mean pooled energy'); grid(ax,'on');
    finish(f,ax,[prefix '_grating_tuning'],'A: preferred grating response; C-/C+: separate gratings at PD-60 and PD+60 deg.');
    [f,ax]=canvas(sprintf('Preferred-grating output: sigma_y = %g deg',sets(c,4)));
    plot(ax,t,r.gratingPool,'k','LineWidth',1.6); temporal(ax,'Pooled energy');
    m=metrics(r.gratingPool);
    finish(f,ax,[prefix '_grating_waveform'],sprintf('PD %.1f deg. F0 %.4g; F1 %.4g; F1/F0 %.3g; F4/F0 %.3g.',r.PD,m(1),m(2),m(3),m(5)));
    for ph=1:4
        phase=r.phases(ph); color=colors(ph,:); stem=sprintf('%s_plaid_%03d',prefix,phase);
        context=sprintf('sigma_y %g deg; plaid relative phase %d deg',sets(c,4),phase);
        [f,ax]=canvas(['Components: ' context]);
        plot(ax,t,squeeze(r.componentA(ph,1,:)),'-','Color',[.55 .55 .55],'LineWidth',1.5); hold(ax,'on');
        plot(ax,t,squeeze(r.componentB(ph,1,:)),'--','Color',[.55 .55 .55],'LineWidth',1.5);
        temporal(ax,'Linear component response'); ylim(ax,[-linearLimit linearLimit]);
        legend(ax,'PD-60 deg (phase shifted)','PD+60 deg (reference)','Location','best');
        finish(f,ax,[stem '_C_components'],'Representative 0-deg filter. Both component responses are computed separately in ALL four filters.');
        [f,ax]=canvas(['Linear sum: ' context]);
        plot(ax,t,squeeze(r.raw(ph,1,:)),'k','LineWidth',1.5); hold(ax,'on'); yline(ax,sets(c,6),':','threshold');
        temporal(ax,'Linear sum (model units)'); ylim(ax,[-linearLimit linearLimit]);
        finish(f,ax,[stem '_C_linear_sum'],'Representative 0-deg filter. Within each filter: component sum -> threshold/rectify -> square.');
        [f,ax]=canvas(['Complex-cell output: ' context]);
        plot(ax,t,r.pool(ph,:),'k','LineWidth',1.6); hold(ax,'on');
        yline(ax,mean(r.pool(ph,:)),'--','Color',color); temporal(ax,'Pooled energy'); ylim(ax,[0 poolLimit*1.1]);
        finish(f,ax,[stem '_D_pooled_output'],'ALL four filters contribute: sum_j max(0,r_j-threshold)^2 / 2. Dashed line = response used for tuning (cycle mean).');
        f=figurePage(['Plaid direction tuning: ' context]);
        ax=polaraxes('Parent',f,'Units','normalized','Position',[.24 .25 .52 .51]);
        theta=deg2rad([r.dirs 360]);
        polarplot(ax,theta,[r.gratingTuning r.gratingTuning(1)],'k-','LineWidth',1.4); hold(ax,'on');
        curve=r.plaidTuning(ph,:); polarplot(ax,theta,[curve curve(1)],'-o','Color',color,'LineWidth',1.5);
        rlim(ax,[0 radialLimit*1.05]); thetaticks(ax,[0 90 180 270]);
        title(ax,sprintf('sigma_y %g; plaid phase %d deg',sets(c,4),phase),'FontSize',12);
        finish(f,ax,[stem '_D_polar_tuning'],'Black: single-grating tuning; color: plaid tuning. Same pooled-energy units and radial limits across cases.');
    end
end
save(fullfile(out,'results.mat'),'results');
metricTable=table();
for c=1:2
    q=results{c}; values=[metrics(q.gratingPool);zeros(4,5)];
    for ph=1:4, values(ph+1,:)=metrics(q.pool(ph,:)); end
    block=array2table(values,'VariableNames',{'F0','F1','F1_F0','F2_F0','F4_F0'});
    block.SigmaY=repmat(sets(c,4),5,1);
    block.Stimulus=["Preferred grating";"Plaid 0";"Plaid 90";"Plaid 180";"Plaid 270"];
    metricTable=[metricTable;block]; %#ok<AGROW>
end
writetable(metricTable,fullfile(out,'response_metrics.csv'));
writetable(cell2table(manifest,'VariableNames',{'Page','Filename','Caption'}),fullfile(out,'panel_index.csv'));
fprintf('Exported %d separate figure pages to %s\n',page,out);

    function f=figurePage(name)
        visibility='off'; if showFigures, visibility='on'; end
        f=figure('Name',name,'NumberTitle','off','Visible',visibility,'Color','w', ...
            'Units','pixels','Position',[80 80 960 780],'PaperUnits','inches', ...
            'PaperSize',[8 6.5],'PaperPosition',[0 0 8 6.5],'PaperPositionMode','manual','InvertHardcopy','off');
    end
    function [f,ax]=canvas(name)
        f=figurePage(name); ax=axes('Parent',f,'Units','normalized','Position',[.19 .26 .65 .49]);
        title(ax,name,'FontSize',12,'Interpreter','none'); set(ax,'FontSize',11);
    end
    function finish(f,ax,name,caption)
        page=page+1; name=sprintf('%02d_%s',page,name);
        annotation(f,'textbox',[.08 .055 .84 .11],'String',caption,'Interpreter','none', ...
            'EdgeColor','none','HorizontalAlignment','center','FontSize',10);
        drawnow;
        if ~isa(ax,'matlab.graphics.axis.PolarAxes')
            for iteration=1:3
                ti=get(ax,'TightInset'); safe=[.10 .23 .80 .64];
                pos=[safe(1)+ti(1) safe(2)+ti(2) safe(3)-ti(1)-ti(3) safe(4)-ti(2)-ti(4)];
                assert(all(pos(3:4)>0),'Labels do not fit on figure page.');
                set(ax,'Position',pos); drawnow;
            end
        end
        print(f,fullfile(out,[name '.pdf']),'-dpdf','-painters');
        print(f,fullfile(out,[name '.png']),'-dpng','-r180');
        savefig(f,fullfile(out,[name '.fig']));
        manifest(end+1,:)={page,name,caption};
        if ~showFigures, close(f); end
    end
end

function compactFigures(results,out,showFigures)
r=results{1};
filterColors=jm_quadrature_filter_colors();
f=figure('Color','w','Name','1: Complex-cell construction (sy=3.5)', ...
    'NumberTitle','off','Position',[50 50 1300 720]);
for j=1:4
    ax=subplot(2,4,j,'Parent',f);
    imagesc(ax,r.x,r.x,r.RF(:,:,j)); axis(ax,'image'); axis(ax,'xy');
    caxis(ax,[-max(abs(r.RF(:))) max(abs(r.RF(:)))]); colormap(ax,redBlue());
    title(ax,sprintf('Filter %d deg',90*(j-1))); xlabel(ax,'Visual deg');
    set(ax,'Box','on','LineWidth',1.8,'XColor',filterColors(j,:),'YColor',filterColors(j,:));
end
t=r.timeDeg;
ax=subplot(2,4,5,'Parent',f); set(ax,'ColorOrder',filterColors); plot(ax,t,r.gratingRaw');
temporal(ax,'Linear response'); title(ax,'1. Four filter outputs');
ax=subplot(2,4,6,'Parent',f); set(ax,'ColorOrder',filterColors); plot(ax,t,r.gratingRect');
temporal(ax,'Thresholded response'); title(ax,'2. Threshold / rectify');
ax=subplot(2,4,7,'Parent',f); set(ax,'ColorOrder',filterColors); plot(ax,t,r.gratingEnergy');
temporal(ax,'Energy contribution'); title(ax,'3. Square each / 2');
ax=subplot(2,4,8,'Parent',f); plot(ax,t,r.gratingPool,'k','LineWidth',1.5);
temporal(ax,'Pooled energy'); m=metrics(r.gratingPool);
title(ax,{'4. Sum all four',sprintf('F1/F0 %.3g; F4/F0 %.3g',m(3),m(5))});
sgtitle(f,{'Construction: sigma_y = 3.5 deg; preferred single grating', ...
    'Top: spatial profiles before OFF delay. Bottom colors: filters 0/90/180/270 deg. OFF lag = 36 deg.'});
exportgraphics(f,fullfile(out,'01_complex_cell_construction.pdf'),'ContentType','vector');
exportgraphics(f,fullfile(out,'01_complex_cell_construction.png'),'Resolution',180);
savefig(f,fullfile(out,'01_complex_cell_construction.fig'));
if ~showFigures, close(f); end
% Adapt calculated arrays to the existing presentation-only renderer.
displayResults=cell(size(results));
metricTable=table();
for c=1:numel(results)
    q=results{c};
    displayResults{c}=struct('parameters',q.parameters,'temporal_phase_deg',q.timeDeg, ...
        'RF_x_deg',q.x,'RF_ON',q.RF,'RF_OFF',zeros(size(q.RF)), ...
        'direction_labels',q.dirs,'grating_tuning',q.gratingTuning, ...
        'grating_pooled',q.gratingPool,'preferred_direction',q.PD, ...
        'plaid_component_A',q.componentA,'plaid_component_B',q.componentB, ...
        'plaid_linear',q.raw,'plaid_pooled',q.pool,'plaid_tuning',q.plaidTuning, ...
        'plaid_phases',q.phases);
    values=[metrics(q.gratingPool);zeros(4,5)];
    for ph=1:4, values(ph+1,:)=metrics(q.pool(ph,:)); end
    block=array2table(values,'VariableNames',{'F0','F1','F1_F0','F2_F0','F4_F0'});
    block.SigmaY=repmat(q.parameters(4),5,1);
    block.Stimulus=["Preferred grating";"Plaid 0";"Plaid 90";"Plaid 180";"Plaid 270"];
    metricTable=[metricTable;block]; %#ok<AGROW>
end
f=plot_JM_quadrature_simple_format(displayResults,out,false);
set(f,'Name','2: Complex-cell plaid comparison (sy=3.5 and 5)','NumberTitle','off');
if ~showFigures, close(f); end
save(fullfile(out,'results.mat'),'results');
writetable(metricTable,fullfile(out,'response_metrics.csv'));
fprintf('Created two grouped figures: construction, then paired plaid comparison.\nOutputs: %s\n',out);
end

function r=calculate(p)
t=2*pi*(0:359)/360; dirs=0:30:330; phases=[0 90 180 270];
fine=0:.5:359.5; [~,~,~,pool]=outputs(weights(fine,p),p(6),t);
[~,index]=max(mean(pool,2)); PD=fine(index);
[gRaw,gRect,gEnergy,gPool]=outputs(weights(PD,p),p(6),t);
[~,~,~,g]=outputs(weights(dirs,p),p(6),t);
componentA=zeros(4,4,360); componentB=componentA; raw=componentA;
plaidPool=zeros(4,360); tuning=zeros(4,12);
for ph=1:4
    a=exp(1i*deg2rad(phases(ph)))*weights(PD-60,p); b=weights(PD+60,p);
    componentA(ph,:,:)=reshape(real(a*exp(1i*t)),[1 4 360]);
    componentB(ph,:,:)=reshape(real(b*exp(1i*t)),[1 4 360]);
    [linear,~,~,output]=outputs(a+b,p(6),t); raw(ph,:,:)=reshape(linear,[1 4 360]); plaidPool(ph,:)=output;
    [~,~,~,output]=outputs(weights(dirs+60,p)+exp(1i*deg2rad(phases(ph)))*weights(dirs-60,p),p(6),t);
    tuning(ph,:)=mean(output,2).';
end
extent=4*max(p(3:4))+abs(p(1)); N=512; x=(-N/2:N/2-1)*2*extent/N; [xx,yy]=meshgrid(x);
on=exp(-.5*((xx/p(3)).^2+(yy/p(4)).^2)); off=exp(-.5*(((xx-p(1))/p(3)).^2+(yy/p(4)).^2));
base=on-off; freq=[0:N/2-1 -N/2:-1]; mult=-1i*sign(freq); mult(N/2+1)=0;
partner=real(ifft(bsxfun(@times,fft(base,[],2),mult),[],2));
r=struct('parameters',p,'t',t,'timeDeg',rad2deg(t),'dirs',dirs,'phases',phases,'PD',PD, ...
    'x',x,'RF',cat(3,base,partner,-base,-partner),'gratingRaw',gRaw,'gratingRect',gRect, ...
    'gratingEnergy',gEnergy,'gratingPool',gPool,'gratingTuning',mean(g,2).', ...
    'componentA',componentA,'componentB',componentB,'raw',raw,'pool',plaidPool,'plaidTuning',tuning);
% Verify the displayed component sums and the actual energy-pooling operation.
assert(max(abs(raw(:)-componentA(:)-componentB(:)))<1e-10,'Component sum mismatch.');
assert(max(abs(gPool-sum(gEnergy,1)))<1e-10,'Pooling mismatch.');
end

function H=weights(theta,p)
k=2*pi/p(2); W=.5*exp(-.5*k^2*(p(3)^2*cosd(theta).^2+p(4)^2*sind(theta).^2)) ...
    .*(1-exp(1i*k*p(1)*cosd(theta))*exp(-1i*deg2rad(p(5))));
q=sign(cosd(theta)); q(abs(cosd(theta))<1e-12)=0;
H=[W;-1i*q.*W;-W;1i*q.*W];
end

function [raw,rect,energy,pool]=outputs(H,threshold,t)
pool=zeros(size(H,2),numel(t)); raw=[]; rect=[]; energy=[];
for j=1:4
    a=real(H(j,:).'*exp(1i*t)); b=max(0,a-threshold); e=b.^2/2; pool=pool+e;
    if size(H,2)==1, raw(j,:)=a; rect(j,:)=b; energy(j,:)=e; end %#ok<AGROW>
end
end

function m=metrics(wave)
f=2*abs(fft(wave))/numel(wave); dc=mean(wave);
if dc>0, ratios=f([2 3 5])/dc; else, ratios=[NaN NaN NaN]; end
m=[dc f(2) ratios];
end

function temporal(ax,label)
xlim(ax,[0 360]); xticks(ax,0:90:360); xlabel(ax,'Temporal phase (deg)'); ylabel(ax,label); grid(ax,'on');
end

function filterLegend(ax)
legend(ax,'0 deg','90 deg','180 deg','270 deg','Location','best');
end

function cmap=redBlue()
n=128; cmap=[linspace(0,1,n)' linspace(0,1,n)' ones(n,1);ones(n,1) linspace(1,0,n)' linspace(1,0,n)'];
end

function colors = jm_quadrature_filter_colors()
% Consistent identity colors: rows correspond to filters 0,90,180,270 deg.
colors=[.04 .12 .30; .08 .29 .51; .12 .47 .67; .35 .66 .82];
end