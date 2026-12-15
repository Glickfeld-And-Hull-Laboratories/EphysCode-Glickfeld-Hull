%% Z baseline and modulation distributions for Figure 3 simulated cells
clear; close all; clc

binWidth = 0.1;  % <-- CHANGE ONLY THIS NUMBER TO CHANGE HISTOGRAM BIN SIZE

scriptDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(scriptDir);
resultsDir = fullfile(projectDir,'lgn_results','figure3_search');
load(fullfile(resultsDir,'figure3_simulation.mat'),'candidates','cfg')

phaseIndex = cfg.phaseIdx;  % Figure 3 phases: 0, 90, 180, and 270 degrees
nCells = numel(candidates);
deltaZ = nan(nCells,numel(phaseIndex));
for cellIndex = 1:nCells
    deltaZ(cellIndex,:) = ...
        candidates(cellIndex).Zp(phaseIndex)-candidates(cellIndex).Zc(phaseIndex);
end

zBaseline = mean(deltaZ,2);
zModulation = max(deltaZ,[],2)-min(deltaZ,[],2);
use = all(isfinite(deltaZ),2);
zBaseline = zBaseline(use);
zModulation = zModulation(use);
deltaZ = deltaZ(use,:);

phaseDeg = (phaseIndex-1)*45;
design = [ones(numel(phaseDeg),1),cosd(phaseDeg(:)),sind(phaseDeg(:))];
coefficient = design\deltaZ';
fitBaseline = coefficient(1,:)';
fitAmplitude = hypot(coefficient(2,:)',coefficient(3,:)');

baselineEdges = make_edges([zBaseline;fitBaseline],binWidth);
modulationEdges = make_edges([zModulation;fitAmplitude],binWidth);

fig = figure('Color','w','Units','inches','Position',[1 1 7.0 5.2], ...
    'Renderer','painters');
layout = tiledlayout(fig,2,2,'Padding','compact','TileSpacing','compact');

ax1 = nexttile(layout);
histogram(ax1,zBaseline,baselineEdges,'Normalization','probability', ...
    'FaceColor',[0.30 0.45 0.75],'EdgeColor','w','LineWidth',0.35);
xlabel(ax1,'Mean Z_p-Z_c');
ylabel(ax1,'Fraction of simulated cells');
title(ax1,sprintf('Direct baseline  (bin width = %.2g)',binWidth));
format_axis(ax1)

ax2 = nexttile(layout);
histogram(ax2,zModulation,modulationEdges,'Normalization','probability', ...
    'FaceColor',[0.84 0.36 0.27],'EdgeColor','w','LineWidth',0.35);
xlabel(ax2,'max(Z_p-Z_c) - min(Z_p-Z_c)');
ylabel(ax2,'Fraction of simulated cells');
title(ax2,sprintf('Direct phase range  (bin width = %.2g)',binWidth));
format_axis(ax2)

ax3 = nexttile(layout);
histogram(ax3,fitBaseline,baselineEdges,'Normalization','probability', ...
    'FaceColor',[0.30 0.45 0.75],'EdgeColor','w','LineWidth',0.35);
xlabel(ax3,'Sine-fit baseline, B');
ylabel(ax3,'Fraction of simulated cells');
title(ax3,'Sine-fit Z baseline');
format_axis(ax3)

ax4 = nexttile(layout);
histogram(ax4,fitAmplitude,modulationEdges,'Normalization','probability', ...
    'FaceColor',[0.84 0.36 0.27],'EdgeColor','w','LineWidth',0.35);
xlabel(ax4,'Sine-fit amplitude, sqrt(C^2+S^2)');
ylabel(ax4,'Fraction of simulated cells');
title(ax4,'Sine-fit Z modulation amplitude');
format_axis(ax4)

linkaxes([ax1 ax3],'xy')
linkaxes([ax2 ax4],'xy')

outStem = fullfile(resultsDir,sprintf( ...
    'FIGURE3_Z_BASELINE_MODULATION_HISTOGRAM_BIN_%g',binWidth));
exportgraphics(fig,[outStem '.pdf'],'ContentType','vector', ...
    'BackgroundColor','white');
exportgraphics(fig,[outStem '.png'],'Resolution',300, ...
    'BackgroundColor','white');

write_histogram_table(zBaseline,baselineEdges, ...
    [outStem '_baseline_counts.csv']);
write_histogram_table(zModulation,modulationEdges, ...
    [outStem '_modulation_counts.csv']);
write_histogram_table(fitBaseline,baselineEdges, ...
    [outStem '_sine_fit_baseline_counts.csv']);
write_histogram_table(fitAmplitude,modulationEdges, ...
    [outStem '_sine_fit_amplitude_counts.csv']);
comparison = table(zBaseline,zModulation,fitBaseline,fitAmplitude, ...
    'VariableNames',{'DirectMeanBaseline','DirectPhaseRange', ...
    'SineFitBaseline','SineFitAmplitude'});
writetable(comparison,[outStem '_per_cell_values.csv'])
zmean = fitBaseline;
zmod = fitAmplitude;
save([outStem '_per_cell_values.mat'],'zmean','zmod', ...
    'zBaseline','zModulation','fitBaseline','fitAmplitude', ...
    'deltaZ','phaseDeg','use')
fprintf('Plotted %d Figure 3 simulated cells.\n',numel(zBaseline))
fprintf('Saved histogram outputs to:\n%s\n',resultsDir)


function edges = make_edges(values,binWidth)
lo = floor(min(values)/binWidth)*binWidth;
hi = ceil(max(values)/binWidth)*binWidth;
if hi==lo, hi = lo+binWidth; end
edges = lo:binWidth:(hi+binWidth);
end


function format_axis(ax)
set(ax,'FontName','Arial','FontSize',8,'LineWidth',0.75, ...
    'TickDir','out','Box','off');
grid(ax,'off')
end


function write_histogram_table(values,edges,file)
count = histcounts(values,edges)';
binLeft = edges(1:end-1)';
binRight = edges(2:end)';
binCenter = (binLeft+binRight)/2;
fraction = count/numel(values);
writetable(table(binLeft,binRight,binCenter,count,fraction),file)
end
