function report = make_JM_simple_supplement(source,exampleAR)
% Focused supplement using the EXISTING JM dense-phase/four-point routine.
% Run: report=make_JM_simple_supplement;
% Reuse computed data: report=make_JM_simple_supplement(report.model);
% Reuse saved data: report=make_JM_simple_supplement('.../results.mat');
% Or supply sigma_y values: make_JM_simple_supplement(3:.1:10).
% S1: three predefined AR examples and the distribution of held-out R^2.
% Optional example targets: make_JM_simple_supplement(report.model,[1 2 3]);
% PCI=Zp-Zc (NOT the separate PC3 measure in the older afferent model).
% PCI mean=dense 360-phase mean; PCI modulation=FOUR-phase sine amplitude.
% Mean Zc is explicitly averaged over all 360 plaid phases.
% This is a one-parameter sweep, not an independently sampled population.
if nargin<1, source=3:.1:10; end
if nargin<2, exampleAR=[1 2 3]; end
validateattributes(exampleAR,{'numeric'},{'vector','numel',3,'real','finite','positive'});
if isnumeric(source)
    R=run_JM_sigmaY_360phase_fourpoint_fit(source,false);
elseif ischar(source)||isstring(source)
    saved=load(source);
    if isfield(saved,'report'), R=saved.report.model;
    elseif isfield(saved,'results'), R=saved.results;
    else, error('JM:Input','MAT file must contain results or report.'); end
else
    R=source;
end
% Older cached results contain Z scores but not the pre-Fisher stages.
% Raw correlations cannot be recovered from Zp/Zc alone; upgrade once by
% calling the same existing numerical routine, not a duplicate simulator.
if isstruct(R)&&~all(isfield(R,{'corr_p','corr_c','Rp','Rc','corr_templates','pd_plaid_F1'}))
    assert(isfield(R,'sigma_y'),'Cached results must contain sigma_y.');
    fprintf('Updating the same RF sweep to retain correlation stages and preferred-direction responses.\n');
    R=run_JM_sigmaY_360phase_fourpoint_fit(R.sigma_y,false);
end
assert(isstruct(R)&&isfield(R,'summary')&&ismember('StableForSummary',R.summary.Properties.VariableNames), ...
    'Use results from the updated run_JM_sigmaY_360phase_fourpoint_fit.');
T=R.summary; stable=T.StableForSummary;
assert(any(stable),'No numerically stable cells available. Inspect flags before plotting.');
out=fullfile(fileparts(mfilename('fullpath')),'JM_simple_supplement');
if ~exist(out,'dir'), mkdir(out); end
% Retain all numerical values. Flagged points are displayed separately;
% the primary fit/correlation summary uses the predeclared stability mask.
candidate=find(stable & isfinite(T.R2_heldout356));
assert(~isempty(candidate),'No stable curve has a defined held-out R-squared.');
% Choose by AR alone, never by how good the fit is. Report actual settings.
assert(numel(candidate)>=3,'At least three stable RF settings are needed.');
examples=zeros(1,3);
for j=1:3
    available=setdiff(candidate,examples(1:j-1),'stable');
    [~,nearest]=min(abs(T.Elongation(available)-exampleAR(j)));
    examples(j)=available(nearest);
end
fig1=figure('Color','w','Position',[70 70 1100 820]);
layout=tiledlayout(fig1,2,2,'TileSpacing','compact','Padding','compact');
phase=R.phase_deg(:); panelLetters='ABC';
for j=1:3
    example=examples(j); ax=nexttile(layout); hold(ax,'on');
    actual=R.Zp_minus_Zc(:,example); fitted=R.fit_Zp_minus_Zc(:,example);
    plot(ax,[phase;360],[actual;actual(1)],'Color',[0 .35 .7],'LineWidth',1.6);
    plot(ax,[phase;360],[fitted;fitted(1)],'Color',[.85 .3 .1],'LineWidth',1.6);
    scatter(ax,R.fit_phase_deg,R.fit_samples(:,example),35,'k','filled');
    xlim(ax,[0 360]); xticks(ax,0:90:360); grid(ax,'on');
    xlabel(ax,'Plaid relative phase (deg)'); ylabel(ax,'PCI (Zp - Zc)');
    title(ax,{sprintf('%s: AR %.2f (sigma_y = %g deg)',panelLetters(j),T.Elongation(example),T.SigmaY_deg(example)), ...
        sprintf('Held-out R^2 = %.3f',T.R2_heldout356(example))});
    if j==1
        legend(ax,'360-phase model','Four-phase sine fit','Four fitting samples','Location','best');
    end
end
ax=nexttile(layout);
quality=T.R2_heldout356(candidate);
lowerEdge=min(0,floor(min(quality)/.05)*.05);
edges=lowerEdge:.05:1;
if numel(edges)<2, edges=[lowerEdge lowerEdge+.05]; end
h=histogram(ax,quality,edges,'FaceColor',[0 .35 .7],'EdgeColor','w'); hold(ax,'on');
assert(sum(h.Values)==numel(quality),'R-squared histogram omitted a stable setting.');
xline(ax,.8,'k--','R^2 = 0.8','LabelVerticalAlignment','middle','HandleVisibility','off');
xlim(ax,[lowerEdge 1.025]); grid(ax,'on');
xlabel(ax,'Sine-fit R^2 on 356 held-out phases'); ylabel(ax,'Number of RF settings');
fractionGood=mean(quality>=.8); medianQuality=median(quality);
title(ax,{'D: Distribution of sine-fit quality', ...
    sprintf('Median %.3f; %.1f%% have R^2 >= 0.8',medianQuality,100*fractionGood)});
text(ax,.04,.94,sprintf('n = %d stable\n%d / %d settings excluded or undefined', ...
    numel(quality),height(T)-numel(quality),height(T)), ...
    'Units','normalized','VerticalAlignment','top','FontSize',9);
title(layout,{'S1: Three RF aspect ratios and sine-fit quality across the sweep', ...
    'Fit uses only 0/90/180/270 deg. Examples selected by AR; individual PCI axes are not normalized.'});
% Correlations are descriptive, not independent-cell hypothesis tests.
fig2=figure('Color','w','Position',[90 90 1100 820]);
layout=tiledlayout(fig2,2,2,'TileSpacing','compact','Padding','compact');
x={T.gOSI,T.gOSI,T.Elongation,T.gOSI};
y={T.DenseMean,T.FitAmplitude,T.gOSI,T.PhaseMeanZc};
xlabels={'gOSI','gOSI','AR (sigma_y / sigma_x)','gOSI'};
ylabels={'PCI mean (360 phases)','PCI modulation (four-phase sine amplitude)', ...
    'gOSI','Mean Zc across plaid phase'};
panelNames={'A: gOSI versus PCI mean','B: gOSI versus PCI modulation', ...
    'C: RF aspect ratio versus gOSI','D: gOSI versus mean Zc'};
correlations=table();
for j=1:4
    ax=nexttile(layout); plotGroups(ax,x{j},y{j},stable);
    keep=stable&isfinite(x{j})&isfinite(y{j});
    [pearson,spearman]=describeCorrelation(x{j}(keep),y{j}(keep));
    title(ax,{panelNames{j},sprintf('Stable: Pearson r %.3f; Spearman rho %.3f; n=%d',pearson,spearman,sum(keep))});
    xlabel(ax,xlabels{j}); ylabel(ax,ylabels{j});
    % Record both the primary stable-only and all-finite sensitivity results.
    for group=1:2
        if group==1, mask=keep; groupName="Stable only";
        else, mask=isfinite(x{j})&isfinite(y{j}); groupName="All finite (including flagged)"; end
        [rp,rs]=describeCorrelation(x{j}(mask),y{j}(mask));
        block=table(string(panelNames{j}),groupName,sum(mask),rp,rs, ...
            'VariableNames',{'Panel','Subset','N','PearsonR','SpearmanRho'});
        correlations=[correlations;block]; %#ok<AGROW>
    end
end
title(layout,{'S2: Descriptive relations within the original JM simple-cell model', ...
    'Only sigma_y varies; other parameters are fixed. No claim of independent population sampling.'});
definitions=struct('PCI','Zp-Zc','PCImean','Mean over all 360 phases', ...
    'PCImodulation','Amplitude of sinusoid fitted ONLY to 0,90,180,270 deg', ...
    'Zc','Phase-average Zc over 360 phases', ...
    'AR','sigma_y/sigma_x','gOSI','Doubled-angle vector resultant of 1-degree grating F1 tuning', ...
    'quality_mask','360 finite PCI values, finite four-phase fit, no near-singular correlation flags', ...
    'statistical_scope','Deterministic sigma_y sweep; descriptive correlations, no independence-based p-values');
report=struct('model',R,'definitions',definitions,'correlations',correlations, ...
    'representative_index',examples(2),'example_indices',examples, ...
    'example_AR_targets',exampleAR,'quality_mask',stable, ...
    'fit_quality_summary',struct('N',numel(quality),'MedianHeldoutR2',medianQuality, ...
    'FractionR2AtLeastPoint8',fractionGood,'ExcludedOrUndefined',height(T)-numel(quality)));
report.stage_diagnostics=plot_JM_correlation_stages(R,out);
% S4 is a response-level diagnostic, not a Z-score modulation measure.
fig4=figure('Color','w','Position',[110 110 720 560]);
ax=axes('Parent',fig4); plotGroups(ax,T.gOSI,T.PDNormalizedModulation360,stable);
valid=isfinite(T.gOSI)&isfinite(T.PDNormalizedModulation360);
[rp,rs]=describeCorrelation(T.gOSI(valid),T.PDNormalizedModulation360(valid));
xlabel(ax,'gOSI'); ylabel(ax,{'PD plaid phase modulation / preferred-grating F1', ...
    '(first harmonic over 360 plaid phases)'});
title(ax,{'S4: Normalized preferred-direction response modulation', ...
    sprintf('All finite responses: r %.3f; rho %.3f; n=%d',rp,rs,sum(valid)), ...
    'Orange markers indicate PCI flags, not invalid PD responses.'});
report.preferred_direction_diagnostic=struct('gOSI',T.gOSI, ...
    'normalized_modulation',T.PDNormalizedModulation360, ...
    'definition','First harmonic of plaid F1 versus relative phase at PD, divided by preferred single-grating F1', ...
    'PearsonR_all_finite',rp,'SpearmanRho_all_finite',rs);
exportFigure(fig4,out,'S4_gOSI_normalized_PD_modulation');
exportFigure(fig1,out,'S1_four_phase_fit_validation');
exportFigure(fig2,out,'S2_gOSI_PCI_AR_Zc');
writetable(T,fullfile(out,'cell_metrics.csv'));
writetable(correlations,fullfile(out,'descriptive_correlations.csv'));
save(fullfile(out,'results.mat'),'report');
disp(correlations); fprintf('Saved four supplement figures to %s\n',out);
end

function plotGroups(ax,x,y,stable)
hold(ax,'on'); valid=isfinite(x)&isfinite(y); good=valid&stable; bad=valid&~stable;
scatter(ax,x(good),y(good),24,[0 .35 .7],'filled','DisplayName','Stable');
if any(bad)
    scatter(ax,x(bad),y(bad),35,[.8 .25 .1],'o','LineWidth',1.1,'DisplayName','Numerically flagged');
end
grid(ax,'on'); box(ax,'off'); legend(ax,'Location','best','FontSize',8);
end

function [rp,rs]=describeCorrelation(x,y)
rp=NaN; rs=NaN;
if numel(x)<3||std(x)==0||std(y)==0, return; end
c=corrcoef(x,y); rp=c(1,2);
c=corrcoef(averageRanks(x),averageRanks(y)); rs=c(1,2);
end

function ranks=averageRanks(x)
% Base-MATLAB tie-aware ranks: no Statistics Toolbox required.
[sorted,index]=sort(x(:)); ranks=zeros(size(sorted)); first=1;
while first<=numel(sorted)
    last=first;
    while last<numel(sorted)&&sorted(last+1)==sorted(first), last=last+1; end
    ranks(index(first:last))=(first+last)/2; first=last+1;
end
end

function exportFigure(fig,out,name)
exportgraphics(fig,fullfile(out,[name '.pdf']),'ContentType','vector');
exportgraphics(fig,fullfile(out,[name '.png']),'Resolution',200);
savefig(fig,fullfile(out,[name '.fig']));
end
