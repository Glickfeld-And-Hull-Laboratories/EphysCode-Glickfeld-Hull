function diagnostics = plot_JM_correlation_stages(R,out)
% Decompose the PCI calculation without re-running the RF model.
% Three rows: raw Pearson correlations, partial correlations, Fisher Z.
% Columns: phase mean, first-harmonic amplitude versus gOSI and elongation.
% The elongation page also shows r between the two prediction templates.
% Both four-phase-fit and full-360-phase amplitudes are shown. Means are
% always computed over ALL 360 phases, not after a nonlinear transformation.
if nargin<2, out=pwd; end
if ~exist(out,'dir'), mkdir(out); end
fields={'corr_p','corr_c';'Rp','Rc';'Zp','Zc'};
rowNames={'Raw correlation','Partial correlation','Fisher Z score'};
T=R.summary; n=height(T); phase=R.phase_deg(:);
[found,index]=ismember(R.fit_phase_deg(:),phase);
assert(all(found),'Fitting phases must be present in the saved curves.');
X=[ones(numel(index),1) cosd(R.fit_phase_deg(:)) sind(R.fit_phase_deg(:))];
means=nan(n,2,3); mod4=means; mod360=means;
phasor4=complex(means); phasor360=phasor4;
metricTable=table(); differenceTable=table();
for stage=1:3
    for term=1:2
        assert(isfield(R,fields{stage,term}),'Missing raw/partial data: rerun the updated phase-sweep function.');
        values=R.(fields{stage,term});
        for c=1:n
            v=values(:,c);
            if all(isfinite(v))
                means(c,term,stage)=mean(v);
                phasor360(c,term,stage)=2/numel(phase)*sum(v.*exp(-1i*deg2rad(phase)));
                mod360(c,term,stage)=abs(phasor360(c,term,stage));
            end
            if all(isfinite(v(index)))
                beta=X\v(index);
                phasor4(c,term,stage)=beta(2)-1i*beta(3);
                mod4(c,term,stage)=abs(phasor4(c,term,stage));
            end
        end
        terms={'Pattern','Component'};
        block=table(T.SigmaY_deg,T.Elongation,T.gOSI,repmat(string(rowNames{stage}),n,1), ...
            repmat(string(terms{term}),n,1),means(:,term,stage),mod4(:,term,stage),mod360(:,term,stage), ...
            phasor4(:,term,stage),phasor360(:,term,stage),T.StableForSummary, ...
            'VariableNames',{'SigmaY_deg','AR','gOSI','Stage','Term','Mean360', ...
            'Modulation4','Modulation360','Harmonic4_complex','Harmonic360_complex','Stable'});
        metricTable=[metricTable;block]; %#ok<AGROW>
    end
    % Modulation of a difference is the magnitude of a PHASOR difference,
    % not the difference between the two individual modulation amplitudes.
    block=table(T.SigmaY_deg,T.gOSI,repmat(string(rowNames{stage}),n,1), ...
        means(:,1,stage)-means(:,2,stage), ...
        abs(phasor4(:,1,stage)-phasor4(:,2,stage)), ...
        abs(phasor360(:,1,stage)-phasor360(:,2,stage)), ...
        'VariableNames',{'SigmaY_deg','gOSI','Stage','MeanPatternMinusComponent', ...
        'ModulationDifference4','ModulationDifference360'});
    differenceTable=[differenceTable;block]; %#ok<AGROW>
end
% These identities must reproduce the existing PCI results exactly.
checkClose(means(:,1,3)-means(:,2,3),T.DenseMean,'PCI mean');
checkClose(abs(phasor4(:,1,3)-phasor4(:,2,3)),T.FitAmplitude,'Four-phase PCI modulation');
checkClose(abs(phasor360(:,1,3)-phasor360(:,2,3)), ...
    T.DenseFirstHarmonicAmplitude,'Dense PCI modulation');
for axisChoice=1:2
if axisChoice==1
    x=T.gOSI; xLabel='gOSI'; rows=3;
    pageTitle='S3: Where does the PCI modulation relationship emerge?';
    stem='S3_gOSI_correlation_stages';
else
    x=T.Elongation; xLabel='Elongation (sigma_y / sigma_x)'; rows=4;
    pageTitle='S5: Correlation stages versus RF elongation';
    stem='S5_elongation_correlation_stages';
end
fig=figure('Color','w','Position',[80 40 1180 1080]);
layout=tiledlayout(fig,rows,2,'TileSpacing','compact','Padding','compact');
colors=[0 .35 .7;.85 .3 .1]; stable=T.StableForSummary;
for stage=1:3
    ax=nexttile(layout); hold(ax,'on');
    for term=1:2
        plotSeries(ax,x,means(:,term,stage),stable,colors(term,:),'-',true,fields{stage,term});
    end
    xlabel(ax,xLabel); ylabel(ax,'Mean across 360 plaid phases'); grid(ax,'on');
    title(ax,[rowNames{stage} ': phase mean']); legend(ax,'Location','best','Interpreter','none');
    if stage<3, ylim(ax,[-1.05 1.05]); end
    ax=nexttile(layout); hold(ax,'on');
    for term=1:2
        plotSeries(ax,x,mod4(:,term,stage),stable,colors(term,:),'-',true, ...
            [fields{stage,term} ': 4-phase fit']);
        plotSeries(ax,x,mod360(:,term,stage),stable,colors(term,:),'--',false, ...
            [fields{stage,term} ': 360 phases']);
    end
    xlabel(ax,xLabel); ylabel(ax,'First-harmonic amplitude'); grid(ax,'on');
    title(ax,[rowNames{stage} ': phase modulation']); legend(ax,'Location','best','FontSize',8,'Interpreter','none');
end
if axisChoice==2
    ax=nexttile(layout,[1 2]); hold(ax,'on');
    plotSeries(ax,x,R.corr_templates(:),stable,[.25 .25 .25],'-',true,'r(pattern, component)');
    xlabel(ax,xLabel); ylabel(ax,'Pearson r'); ylim(ax,[-1.05 1.05]); grid(ax,'on');
    title(ax,'Correlation between pattern and component predictions (independent of plaid phase)');
    legend(ax,'Location','best');
end
title(layout,{pageTitle, ...
    'Blue: pattern; orange: component. Filled markers: stable settings; open markers: numerically flagged.', ...
    'Solid: four-phase modulation; dashed: full-cycle modulation. Only sigma_y varies.'},'FontSize',12);
exportgraphics(fig,fullfile(out,[stem '.pdf']),'ContentType','vector');
exportgraphics(fig,fullfile(out,[stem '.png']),'Resolution',200);
savefig(fig,fullfile(out,[stem '.fig']));
end
diagnostics=struct('means',means,'modulation4',mod4,'modulation360',mod360, ...
    'phasor4',phasor4,'phasor360',phasor360,'metrics',metricTable, ...
    'differences',differenceTable,'field_names',{fields}, ...
    'note','Difference modulation requires phase-aware harmonic subtraction; do not subtract amplitudes.');
% Complex harmonics remain in MAT; use real-valued columns in CSV.
csvTable=removevars(metricTable,{'Harmonic4_complex','Harmonic360_complex'});
csvTable.Harmonic4_real=real(metricTable.Harmonic4_complex);
csvTable.Harmonic4_imag=imag(metricTable.Harmonic4_complex);
csvTable.Harmonic360_real=real(metricTable.Harmonic360_complex);
csvTable.Harmonic360_imag=imag(metricTable.Harmonic360_complex);
writetable(csvTable,fullfile(out,'correlation_stage_metrics.csv'));
writetable(differenceTable,fullfile(out,'correlation_stage_differences.csv'));
writetable(table(T.SigmaY_deg,T.Elongation,T.gOSI,R.corr_templates(:), ...
    'VariableNames',{'SigmaY_deg','AR','gOSI','CorrelationBetweenTemplates'}), ...
    fullfile(out,'template_correlations.csv'));
end

function plotSeries(ax,x,y,stable,color,style,markers,label)
good=stable&isfinite(x)&isfinite(y); bad=~stable&isfinite(x)&isfinite(y);
[sorted,order]=sort(x(good)); values=y(good); values=values(order);
plot(ax,sorted,values,'Color',color,'LineStyle',style,'LineWidth',1.3,'DisplayName',label);
if markers
    scatter(ax,x(good),y(good),13,color,'filled','HandleVisibility','off');
    scatter(ax,x(bad),y(bad),28,color,'o','LineWidth',1.1,'HandleVisibility','off');
end
end

function checkClose(a,b,label)
valid=isfinite(a)&isfinite(b);
assert(any(valid),'No finite entries for %s consistency check.',label);
assert(all(abs(a(valid)-b(valid))<1e-8*(1+abs(b(valid)))), ...
    '%s does not reconstruct the existing PCI summary.',label);
end
