function fig = plot_JM_quadrature_simple_format(allResults,outputFolder,exportIndividuals)
% Compact comparison figure from export_JM_quadrature_panels results.
% Recomputes isolated PD +/-60 pooled waveforms using the same JM model.
% Can also reload saved results:
%   s=load('.../results.mat'); plot_JM_quadrature_simple_format({s.results},pwd);
if ~iscell(allResults), allResults={allResults}; end
if nargin<2, outputFolder=pwd; end
if nargin<3, exportIndividuals=true; end
if ~exist(outputFolder,'dir'), mkdir(outputFolder); end
n=numel(allResults);
fig=figure('Color','w','Position',[20 30 1000*n 1500]);
rowColors=[.85 .1 .3;0 .6 .85;.9 .6 .1;.5 .25 .7];
filterColors=jm_quadrature_filter_colors();
% One set of physical scales for ALL cases. No per-cell peak normalization.
inputMax=eps; outputMax=eps; radialMax=eps; gratingMax=eps;
rfExtent=eps; rfColor=eps; componentMax=eps; componentPools=cell(n,1);
for caseIndex=1:n
    r=allResults{caseIndex};
    componentPools{caseIndex}=pooledComponents(r.parameters,r.preferred_direction,r.temporal_phase_deg);
    componentMax=max(componentMax,max(componentPools{caseIndex}(:)));
    inputMax=max([inputMax;r.parameters(6);abs(r.plaid_component_A(:)); ...
        abs(r.plaid_component_B(:));abs(r.plaid_linear(:))]);
    outputMax=max([outputMax;r.plaid_pooled(:)]);
    radialMax=max([radialMax;r.plaid_tuning(:);r.grating_tuning(:)]);
    gratingMax=max([gratingMax;r.grating_tuning(:);mean(componentPools{caseIndex},2)]);
    rfExtent=max(rfExtent,max(abs(r.RF_x_deg)));
    spatial=r.RF_ON-r.RF_OFF; rfColor=max(rfColor,max(abs(spatial(:))));
end
for caseIndex=1:n
    r=allResults{caseIndex}; t=r.temporal_phase_deg;
    panelFolder=fullfile(outputFolder,sprintf('case_%02d_individual_PDFs',caseIndex));
    if ~exist(panelFolder,'dir'), mkdir(panelFolder); end
    % Every panel uses the same normalized local layout within its case.
    for j=1:4
        column=mod(j-1,2); row=floor((j-1)/2);
        ax=axes('Parent',fig,'Position',position([.045+column*.165 .865-row*.105 .13 .08]));
        spatial=r.RF_ON(:,:,j)-r.RF_OFF(:,:,j);
        imagesc(ax,r.RF_x_deg,r.RF_x_deg,spatial); axis(ax,'image'); axis(ax,'xy');
        caxis(ax,[-rfColor rfColor]); xlim(ax,[-rfExtent rfExtent]); ylim(ax,[-rfExtent rfExtent]);
        colormap(ax,redBlue());
        title(ax,sprintf('A: %d deg',90*(j-1)),'FontSize',9,'Color',filterColors(j,:));
        set(ax,'FontSize',7,'Box','on','LineWidth',1.8, ...
            'XColor',filterColors(j,:),'YColor',filterColors(j,:));
        if row==1, xlabel(ax,'Visual deg'); end
        singlePDF(ax,panelFolder,sprintf('A_RF_%03d_deg',90*(j-1)), ...
            'Spatial profile before OFF delay; opposite phases are sign reversals.');
    end
    boxText([.02 .725 .34 .025], ...
        'RF border shade identifies the matching filter trace in C.',8);
    % Portrait-like tuning panel: narrower and taller than the prior layout.
    ax=axes('Parent',fig,'Position',position([.44 .775 .23 .17]));
    gratingAx=ax;
    relativeDirections=-180:.5:180;
    denseTuning=responseAmplitude(pooledAtDirections(r.parameters,r.preferred_direction+relativeDirections,t));
    plot(ax,relativeDirections,denseTuning,'k-','LineWidth',1.5);
    hold(ax,'on');
    sampledRelative=mod(r.direction_labels-r.preferred_direction+180,360)-180;
    sampledAmplitude=responseAmplitude(pooledAtDirections(r.parameters,r.direction_labels,t));
    plot(ax,sampledRelative,sampledAmplitude,'ko','MarkerFaceColor','k','LineStyle','none');
    componentDirections=mod(r.preferred_direction+[-60 60],360);
    plot(ax,[-60 60],responseAmplitude(componentPools{caseIndex}),'ko','MarkerFaceColor','k');
    ylim(ax,[0 .2]); yticks(ax,0:.05:.2);
    xlim(ax,[-180 180]); xticks(ax,-180:60:180); xlabel(ax,'Direction relative to PD (deg)');
    ylabel(ax,'Response amplitude (F0 + F1, a.u.)'); title(ax,'B: Grating response'); set(ax,'FontSize',9);
    % Separate component gratings, each processed through ALL FOUR filters.
    insetHandles=gobjects(1,2);
    for componentIndex=1:2
        inset=axes('Parent',fig,'Position',position([.455+(componentIndex-1)*.13 .865 .065 .04]));
        insetHandles(componentIndex)=inset;
        plot(inset,t,componentPools{caseIndex}(componentIndex,:),'Color',[.45 .45 .45],'LineWidth',1);
        xlim(inset,[0 360]); ylim(inset,[0 componentMax*1.1]);
        set(inset,'XTick',[],'YTick',[],'Box','off');
        labels={'PD - 60 deg','PD + 60 deg'};
        title(inset,labels{componentIndex},'FontSize',7);
        singlePDF(inset,panelFolder,sprintf('B_inset_component_%d_pooled',componentIndex), ...
            sprintf('Separate grating at %.1f deg; four-filter pooled energy. Shared waveform scale.',componentDirections(componentIndex)));
    end
    singlePDF(gratingAx,panelFolder,'B_grating_direction_tuning', ...
        'Amplitude = F0 (DC) + F1 of the pooled waveform. Insets: separate PD +/-60 grating responses. Polar plots still use mean energy.',insetHandles);
    dc=mean(r.grating_pooled); f=2*abs(fft(r.grating_pooled))/numel(t);
    if dc>0, ratio=f(2)/dc; else, ratio=NaN; end
    boxText([.72 .80 .25 .10],sprintf('PD %.1f deg; PD F1/F0 = %.3g. B uses F0+F1; polar plots use F0. Insets: pooled components.', ...
        r.preferred_direction,ratio),9);
    p=r.parameters;
    boxText([.02 .955 .95 .04],sprintf('JM matched quadrature: sigma_x %.1f deg, sigma_y %.1f deg',p(3:4)),13);
    boxText([.02 .705 .95 .025],sprintf('offset %.1f deg | wavelength %.1f deg | OFF lag %.0f deg | threshold %.2f', ...
        p(1),p(2),p(5),p(6)),9);
    boxText([.02 .675 .24 .035],'C: Linear sums',11);
    boxText([.27 .675 .24 .035],'After thresholding',11);
    boxText([.53 .675 .20 .035],'D: Pooled output',11);
    boxText([.79 .675 .19 .035],'Plaid tuning',11);
    boxText([.02 .630 .40 .045], ...
        'Left: add PD-60 and PD+60 within each filter. Right: threshold each sum. Trace shades match RF borders; scales identical.',8);
    for ph=1:4
        y=.50-(ph-1)*.145; color=rowColors(ph,:);
        boxText([.015 y+.105 .22 .025],sprintf('Plaid phase %d deg',r.plaid_phases(ph)),9,color);
        a=squeeze(r.plaid_component_A(ph,:,:));
        b=squeeze(r.plaid_component_B(ph,:,:));
        linear=a+b;
        expected=squeeze(r.plaid_linear(ph,:,:));
        assert(max(abs(linear(:)-expected(:)))<1e-10, ...
            'PanelC:LinearMismatch','Component pairs do not reconstruct the linear sums.');
        ax=axes('Parent',fig,'Position',position([.045 y-.005 .18 .115])); hold(ax,'on');
        for filterIndex=1:4
            plot(ax,t,linear(filterIndex,:),'-', ...
                'Color',filterColors(filterIndex,:),'LineWidth',1.2);
        end
        yline(ax,p(6),':','T','Color',[.5 .5 .5],'FontSize',7);
        formatWave(ax,[-inputMax inputMax],ph);
        yticks(ax,linspace(-inputMax,inputMax,5));
        ylabel(ax,'Linear response','FontSize',8);
        singlePDF(ax,panelFolder,sprintf('C_linear_sums_plaid_%03d_deg',r.plaid_phases(ph)), ...
            sprintf('Plaid phase %d deg. Each trace is the within-filter sum of the two components. Blue shades match RF borders; dotted line is threshold.',r.plaid_phases(ph)));
        ax=axes('Parent',fig,'Position',position([.285 y-.005 .18 .115])); hold(ax,'on');
        % Build thresholded plaid branches from the two LINEAR components.
        % Threshold is applied once per summed branch, not per component.
        rectified=max(0,linear-p(6));
        for filterIndex=1:4
            plot(ax,t,rectified(filterIndex,:),'-', ...
                'Color',filterColors(filterIndex,:),'LineWidth',1.2);
        end
        % Same amplitude units, limits AND ticks as before thresholding.
        % Leave the negative half visible so rectification is not rescaled.
        formatWave(ax,[-inputMax inputMax],ph);
        yticks(ax,linspace(-inputMax,inputMax,5));
        ylabel(ax,'Thresholded response','FontSize',8);
        % Guard against displaying a processing order inconsistent with D.
        reconstructedPool=sum(rectified.^2,1)/2;
        assert(max(abs(reconstructedPool-r.plaid_pooled(ph,:)))<1e-10, ...
            'PanelC:PoolingMismatch','Panel C does not reconstruct the pooled response.');
        singlePDF(ax,panelFolder,sprintf('C_summed_rectified_filters_plaid_%03d_deg',r.plaid_phases(ph)), ...
            sprintf('Plaid phase %d deg: s_j=max(0,r_j,+60+r_j,-60-T). Blue shades identify filters 0/90/180/270 deg, matching RF borders.',r.plaid_phases(ph)));
        boxText([.475 y+.015 .06 .08],sprintf('square\n+ pool\n->'),7);
        ax=axes('Parent',fig,'Position',position([.54 y .18 .10]));
        plot(ax,t,r.plaid_pooled(ph,:),'k','LineWidth',1.4); hold(ax,'on');
        yline(ax,mean(r.plaid_pooled(ph,:)),'--','Color',color);
        formatWave(ax,[0 max(outputMax*1.1,eps)],ph);
        ylabel(ax,'Energy','FontSize',8);
        singlePDF(ax,panelFolder,sprintf('D_pooled_output_plaid_%03d_deg',r.plaid_phases(ph)), ...
            sprintf('Plaid phase %d deg; four thresholded and squared outputs pooled. Dashed: cycle mean.',r.plaid_phases(ph)));
        ax=polaraxes('Parent',fig,'Position',position([.79 y-.005 .17 .12]));
        theta=deg2rad([r.direction_labels 360]);
        polarplot(ax,theta,[r.grating_tuning r.grating_tuning(1)],'k-','LineWidth',1); hold(ax,'on');
        curve=r.plaid_tuning(ph,:);
        polarplot(ax,theta,[curve curve(1)],'-','Color',color,'LineWidth',1.5);
        rlim(ax,[0 radialMax*1.05]); rticklabels(ax,{}); thetaticks(ax,[0 90 180 270]);
        set(ax,'FontSize',7);
        if isfield(r,'Zp') && isfield(r,'Zc')
            title(ax,sprintf('Zp-Zc %.2f',r.Zp(ph)-r.Zc(ph)),'FontSize',8);
        else
            title(ax,sprintf('Plaid phase %d deg',r.plaid_phases(ph)),'FontSize',8);
        end
        singlePDF(ax,panelFolder,sprintf('E_polar_tuning_plaid_%03d_deg',r.plaid_phases(ph)), ...
            sprintf('Plaid phase %d deg; black: grating; color: plaid. Shared energy scale.',r.plaid_phases(ph)));
    end
    boxText([.025 .001 .94 .022], ...
        'Polar: black = grating; color = plaid (same energy scale). Dashed output line = cycle mean.',8);
end
exportgraphics(fig,fullfile(outputFolder,'MAIN_complex_simple_format.png'),'Resolution',200);
exportgraphics(fig,fullfile(outputFolder,'MAIN_complex_simple_format.pdf'),'ContentType','vector');
savefig(fig,fullfile(outputFolder,'MAIN_complex_simple_format.fig'));

    function pos=position(local)
        pos=[(caseIndex-1+local(1))/n local(2) local(3)/n local(4)];
    end
    function singlePDF(varargin)
        if exportIndividuals, writeSinglePDF(varargin{:}); end
    end
    function boxText(local,str,fontSize,color)
        if nargin<4, color=[0 0 0]; end
        annotation(fig,'textbox',position(local),'String',str,'EdgeColor','none', ...
            'FontSize',fontSize,'Color',color,'Interpreter','tex', ...
            'HorizontalAlignment','left','VerticalAlignment','middle','Margin',0);
    end
end

function pool=pooledComponents(p,PD,timeDeg)
pool=pooledAtDirections(p,PD+[-60 60],timeDeg);
end

function pool=pooledAtDirections(p,theta,timeDeg)
k=2*pi/p(2); t=deg2rad(timeDeg(:).');
W=.5*exp(-.5*k^2*(p(3)^2*cosd(theta).^2+p(4)^2*sind(theta).^2)) ...
    .*(1-exp(1i*k*p(1)*cosd(theta))*exp(-1i*deg2rad(p(5))));
q=sign(cosd(theta)); q(abs(cosd(theta))<1e-12)=0;
H=[W;-1i*q.*W;-W;1i*q.*W]; pool=zeros(numel(theta),numel(t));
for j=1:4
    s=max(0,real(H(j,:).'*exp(1i*t))-p(6));
    pool=pool+s.^2/2;
end
end

function writeSinglePDF(sourceAx,folder,name,caption,sourceInsets)
% Export a FULL fixed-size PDF page, not a tight crop of the source axes.
% A fresh canvas leaves generous room for tick labels, titles and captions.
f=figure('Visible','off','Color','w','Units','pixels','Position',[50 50 960 780], ...
    'PaperUnits','inches','PaperSize',[8 6.5],'PaperPosition',[0 0 8 6.5], ...
    'PaperPositionMode','manual','InvertHardcopy','off');
if nargin<5, sourceInsets=[]; end
if strcmp(name,'B_grating_direction_tuning')
    set(f,'Position',[50 50 600 840],'PaperSize',[5 7],'PaperPosition',[0 0 5 7]);
end
cleanup=onCleanup(@() close(f)); %#ok<NASGU>
a=copyobj(sourceAx,f);
set(a,'Units','normalized','Position',[.22 .25 .56 .51],'FontSize',11);
if isa(a,'matlab.graphics.axis.PolarAxes')
    % Polar angle ticks extend outside Position; the extra margin is intentional.
    set(a,'Position',[.23 .23 .54 .54]);
else
    xlabel(a,sourceAx.XLabel.String,'FontSize',11);
    ylabel(a,sourceAx.YLabel.String,'FontSize',11);
    if isempty(a.XLabel.String), xlabel(a,'Temporal phase (deg)'); end
    if isempty(a.YLabel.String), ylabel(a,'Filter response (model units)'); end
    if contains(name,'inset')
        xlabel(a,'Temporal phase (deg)'); ylabel(a,'Pooled energy');
        set(a,'XTick',[0 90 180 270 360],'YTickMode','auto');
    elseif contains(name,'plaid')
        set(a,'XTick',[0 90 180 270 360],'XTickLabelMode','auto');
    end
end
annotation(f,'textbox',[.10 .06 .80 .10],'String',caption,'Interpreter','none', ...
    'FontSize',10,'EdgeColor','none','HorizontalAlignment','center');
drawnow;
% Fit Cartesian labels inside a safe page rectangle after MATLAB lays out text.
if ~isa(a,'matlab.graphics.axis.PolarAxes')
    for pass=1:3
        ti=get(a,'TightInset'); safe=[.10 .20 .80 .66];
        if strcmp(name,'B_grating_direction_tuning')
            safe=[.24 .20 .68 .66];
        elseif startsWith(name,'C_overlaid')
            safe=[.30 .20 .40 .66];
        end
        width=safe(3)-ti(1)-ti(3); height=safe(4)-ti(2)-ti(4);
        if width<=0 || height<=0, error('PanelPDF:Layout','Labels do not fit on PDF page.'); end
        set(a,'Position',[safe(1)+ti(1) safe(2)+ti(2) width height]); drawnow;
    end
end
% Preserve B's waveform insets as part of its exported figure page.
mainOriginal=sourceAx.Position; mainCopy=a.Position;
for j=1:numel(sourceInsets)
    old=sourceInsets(j).Position;
    relative=[(old(1:2)-mainOriginal(1:2))./mainOriginal(3:4),old(3:4)./mainOriginal(3:4)];
    insetCopy=copyobj(sourceInsets(j),f);
    set(insetCopy,'Units','normalized','Position', ...
        [mainCopy(1:2)+relative(1:2).*mainCopy(3:4),relative(3:4).*mainCopy(3:4)]);
end
print(f,fullfile(folder,[name '.pdf']),'-dpdf','-painters');
end

function amplitude=responseAmplitude(pool)
% F0/DC and F1 are in the same units; this is a sum, not F1/F0.
N=size(pool,2); t=2*pi*(0:N-1)/N;
F0=mean(pool,2); F1=(2/N)*abs(pool*exp(-1i*t).');
amplitude=F0+F1;
end

function formatWave(ax,limits,row)
xlim(ax,[0 360]); ylim(ax,limits); box(ax,'off');
set(ax,'FontSize',7,'XTick',[0 180 360]);
if row==4, xlabel(ax,'Temporal phase (deg)'); else, set(ax,'XTickLabel',[]); end
end

function cmap=redBlue()
n=128;
cmap=[linspace(0,1,n)' linspace(0,1,n)' ones(n,1); ...
    ones(n,1) linspace(1,0,n)' linspace(1,0,n)'];
end

function colors = jm_quadrature_filter_colors()
% Consistent identity colors: rows correspond to filters 0,90,180,270 deg.
colors=[.04 .12 .30; .08 .29 .51; .12 .47 .67; .35 .66 .82];
end