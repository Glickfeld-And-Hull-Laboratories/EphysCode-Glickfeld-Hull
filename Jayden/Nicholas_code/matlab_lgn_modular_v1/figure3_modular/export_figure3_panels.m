%% Export Figure 3 C-E from saved model responses; no simulation is rerun.
clear; close all; clc; clear functions
scriptPath = mfilename('fullpath');
if isempty(scriptPath), scriptDir = pwd; else, scriptDir = fileparts(scriptPath); end
addpath(scriptDir,'-begin'); rehash
fprintf('Using panel C code: %s\n',which('fig3_panel_c'))
fprintf('Using polar code:   %s\n',which('fig3_plot_polar'))
resultFile = fullfile('lgn_results','figure3_search','figure3_simulation.mat');
outDir = fullfile('lgn_results','figure3_search','panels');
if ~exist(outDir,'dir'), mkdir(outDir); end
load(resultFile,'plotCells')

patternIndex = find(strcmp({plotCells.class},'PDS'),1);
componentIndex = find(strcmp({plotCells.class},'CDS'),1);
cells = plotCells([patternIndex componentIndex]); s = fig3_style;

fig3_panel_c(cells,fullfile(outDir,'Figure3_C_grid_03Hz.pdf'),s)
fig3_panel_d(cells,fullfile(outDir,'Figure3_D_separated.pdf'),s)
fig3_panel_e_cell(cells(1),1,fullfile(outDir,'Figure3_E_cell1_03Hz.pdf'),s)
fig3_panel_e_cell(cells(2),2,fullfile(outDir,'Figure3_E_cell2_03Hz.pdf'),s)
