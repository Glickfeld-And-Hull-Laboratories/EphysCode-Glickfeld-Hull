close all; clear all; clc;
base = '\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara';
summaryDir = fullfile(base, 'Analysis', 'Neuropixel', 'CrossOri', 'RandDirRandPhase', 'summaries');
doPlot = 1;
ds = 'NP_CrossOri_RandDirRandPhase_exptlist';
svName = 'randPhase';
eval(ds)
rc = behavConstsAV;
sampRate = 30000;
nexp = size(expt,2);
%max_dist = 10;

mouse_list = [];
nCells_list = [];
totCells = [];

PtTratio_all = [];
PtTdist_all = [];
slope_all = [];

refViolations_all = [];
nSpikesUsed_all = [];

depth_all = [];
channel_all = [];

F1F0_all = [];

Rp_all = [];
Rc_all = [];
Zp_all = [];
Zc_all = [];

amp_all = [];
b_all = [];
PCI_yfit = [];
PCI_sse = [];
PCI_rsq = [];

ZpZcPWdist_all = [];
plaid_corr_all = [];

gDSI_all = [];
DSI_all = [];
DSI_prefdir = [];
dir_yfit = [];
dir_sse = [];
dir_rsq = [];
k1_all = [];

L4top_all = [];
L4bot_all = [];

resp_ind_dir_all = [];
avg_resp_dir_all = [];
avg_resp_dir_f1dc_all = [];
avg_resp_dir_f1_all = [];
avg_resp_dir_dc_all = [];
avg_resp_dir_phaseSwap_all = [];

f1_all_N = [];
dc_all_N = [];

ind_sigRF_all = [];
totalSpikesUsed_all = [];
avgImgs_all = [];
avgImgZscore_all = [];
avgImgZscoreThresh_all = [];
cells_sigRFbyTime_On_all = [];
cells_sigRFbyTime_Off_all = [];
localConMap_data_all = [];
localConMap_map_all = [];
bestTimePoint_all = [];

azs_all = [];
els_all = [];
layer_all = [];

bottomOfBrainDepth = [];
bottomOfBrainDepth(1)   = -1100; %13
bottomOfBrainDepth(2)   = -1100; %18
bottomOfBrainDepth(3)   = -1100; %19
bottomOfBrainDepth(4)   = -1100; %20
bottomOfBrainDepth(5)   = -1300; %21
bottomOfBrainDepth(6)   = -1100; %22
bottomOfBrainDepth(7)   = -1300; %23
bottomOfBrainDepth(8)   = -1100; %24
bottomOfBrainDepth(9)   = -1300; %25
bottomOfBrainDepth(10)  = -1300; %26
bottomOfBrainDepth(11)  = -1300; %27
bottomOfBrainDepth(12)  = -1200; %28
bottomOfBrainDepth(13)  = -1100; %29
bottomOfBrainDepth(14)  = -1000; %30
bottomOfBrainDepth(15)  = -1500; %31

% V1 -- 11 13 18 19 20 21 22 23 24 25 26 28

% V1 -- 13 18 19 20 21 22 23 24 25 26 27 28 29 30 31, throwing out 11 for RF position,
% throwing out 24 because eye camera frames collected ~= timestamps of frames

expts = [13 18 19 20 21 22 23 24 25 26 27 28 29 30 31];

start=1;
fprintf(['Starting NP summary script... \n' num2str(length(expts)) ' experiments in list... \n' ])
for iexp                = expts   
    mouse               = expt(iexp).mouse;
    mouse_list          = strvcat(mouse_list, mouse);
    date                = expt(iexp).date;
    probeTipDepth       = expt(iexp).z;
    load(fullfile(base, 'Analysis\Neuropixel', date, [date '_' mouse '_spikeAnalysis.mat']))
    load(fullfile(base, 'Analysis\Neuropixel', date, [date '_' mouse '_unitStructs.mat']))
    load(fullfile(base, 'Analysis\Neuropixel', date, [date '_' mouse '_F1F0.mat']))
    load(fullfile(base, 'Analysis\Neuropixel', date, [mouse '_' date '_fitsSG.mat']))
    load(fullfile(base, 'Analysis\Neuropixel', date, [date '_' mouse '_stimData.mat']))
    load(fullfile(base, 'Analysis\Neuropixel', date, [mouse '-' date '_spatialRFs.mat']))
    load(fullfile(base, 'Analysis\Neuropixel', date, [date '_' mouse '_stimStruct.mat']))
    load(fullfile(base, 'Analysis\Neuropixel', date, [date '_' mouse '_layerStruct.mat']))


    L4_DepthShal_AlignedToSurface = L4_DepthShal; clear L4_DepthShal;
    L4_DepthDeep_AlignedToSurface = L4_DepthDeep; clear L4_DepthDeep;
    L4_DepthShal = L4_DepthShal_AlignedToSurface+firstChInBrain*20/2;
    L4_DepthDeep = L4_DepthDeep_AlignedToSurface+firstChInBrain*20/2;
    L56_DepthDeep = bottomOfBrainDepth(start)+firstChInBrain*20/2;


    indexpt = intersect(resp_ind_dir, find(DSI>.5));

    fprintf([mouse ' ' date ', nCells=' num2str(length(indexpt)) ', totCells=' num2str(nCells) '\n'])

    ind_sigRF_all               = [ind_sigRF_all; ind_sigRF];
    cells_sigRFbyTime_On_all    = [cells_sigRFbyTime_On_all; cells_sigRFbyTime_On];
    cells_sigRFbyTime_Off_all   = [cells_sigRFbyTime_Off_all; cells_sigRFbyTime_Off];
    totalSpikesUsed_all         = [totalSpikesUsed_all, totalSpikesUsed];
    avgImgs_all                 = [avgImgs_all; averageImagesAll];
    avgImgZscore_all            = [avgImgZscore_all; averageImageZscore];
    avgImgZscoreThresh_all      = [avgImgZscoreThresh_all; averageImageZscoreThresh];
    localConMap_data_all        = [localConMap_data_all; localConMap_data];
    localConMap_map_all         = [localConMap_map_all; localConMap_map];
    bestTimePoint_all           = [bestTimePoint_all; bestTimePoint];

    stimEl                      = stimStruct.stimElevation;
    stimAz                      = stimStruct.stimAzimuth;
    
    nCells_list                 = [nCells_list, nCells];
    totCells                    = sum(nCells_list(1:end-1));

    PtTratio_all                = [PtTratio_all, waveformStruct.PtTratio];
    PtTdist_all                 = [PtTdist_all, waveformStruct.PtTdist];
    slope_all                   = [slope_all, waveformStruct.slope];

    refViolations_all           = [refViolations_all, spikingStruct.refViolations];
    nSpikesUsed_all             = [nSpikesUsed_all, spikingStruct.nSpikesUsed];
    
    depths                      = [goodUnitStruct.depth] + probeTipDepth;
    depth_all                   = [depth_all, depths];
    channel_all                 = [channel_all, goodUnitStruct.channel];

    L4top = L4_DepthShal+probeTipDepth;
    L4bot = L4_DepthDeep+probeTipDepth;
    L56bot = L56_DepthDeep+probeTipDepth;

    for ic = 1:nCells
            if depths(ic) > L4top
                layer(ic) = 3;
            elseif depths(ic) < L4bot && depths(ic) > L56bot
                layer(ic) = 5;
            elseif depths(ic) <= L4top && depths(ic) >= L4bot
                layer(ic) = 4;
            else
                layer(ic) = NaN;
            end
    end
    layer_all = [layer_all, layer];
    
    % Expand to per-cell vectors
    L4top_cells = repmat(L4top, 1, nCells);
    L4bot_cells = repmat(L4bot, 1, nCells);
    
    % Append to global arrays
    L4top_all = [L4top_all, L4top_cells];
    L4bot_all = [L4bot_all, L4bot_cells];

    clear layer L4top_cells L4bot_cells

    F1F0_all                    = [F1F0_all; f1overf0mat];

    Rp_all                      = [Rp_all, Rp];
    Rc_all                      = [Rc_all, Rc];
    Zp_all                      = [Zp_all, Zp];
    Zc_all                      = [Zc_all, Zc];

    amp_all                     = [amp_all; amp_hat_all];
    b_all                       = [b_all; b_hat_all];
    PCI_yfit                    = [PCI_yfit; yfit_all];
    PCI_sse                     = [PCI_sse; sse_all];
    PCI_rsq                     = [PCI_rsq; R_square_all];

    ZpZcPWdist_all              = [ZpZcPWdist_all, ZpZcPWdist];
    plaid_corr_all              = [plaid_corr_all, plaid_corr];

    gDSI_all                    = [gDSI_all, gDSI];
    DSI_all                     = [DSI_all, DSI];
    DSI_prefdir                 = [DSI_prefdir, DSI_maxInd];
    dir_yfit                    = [dir_yfit, dir_yfit_all];
    dir_sse                     = [dir_sse; dir_sse_all];
    dir_rsq                     = [dir_rsq; dir_R_square_all];
    k1_all                      = [k1_all; k1_hat_all];

    azs_all                     = [azs_all; azs'];
    els_all                     = [els_all; els'];

    resp_ind_dir_all            = [resp_ind_dir_all; totCells+resp_ind_dir];
    avg_resp_dir_all            = [avg_resp_dir_all; avg_resp_dir];
    avg_resp_dir_f1dc_all       = [avg_resp_dir_f1dc_all; avg_resp_dir_f1dc];
    avg_resp_dir_f1_all         = [avg_resp_dir_f1_all; avg_resp_dir_f1];
    avg_resp_dir_dc_all         = [avg_resp_dir_dc_all; avg_resp_dir_dc];
    avg_resp_dir_phaseSwap_all       = [avg_resp_dir_phaseSwap_all; avg_resp_dir_phaseSwap];

    f1_all_N = [f1_all_N; f1_all];
    dc_all_N = [dc_all_N; dc_all];


    % analyze RF locations per experiment 
        ind_RF = find(ind_sigRF>0);

        azAvg = mean(els(ind_RF),"omitnan")*2; % switch to get correct az and el
        azStd = std(els(ind_RF),'omitnan')*2;
        elAvg = mean(azs(ind_RF),"omitnan")*2;
        elStd = std(els(ind_RF),'omitnan')*2;
        elMax = 29*2;
        elAvg_flip = elMax - elAvg;
        D  = 30;   % stimulus diameter
        r = D/2;

    %     figure; movegui('center')
    %         d = hypot((azAvg*2) - (stimAz+52), (elAvg_flip) - (stimEl+29));
    %         subplot 432
    %             h2 = scatter(azAvg,elAvg_flip);
    %             hold on
    %             ylim([0 29*2])
    %             xlim([0 52*2])
    %             errorbar(azAvg,elAvg_flip,azStd,'Color',[.7 .7 .7],"LineStyle","none")
    %             errorbar(azAvg,elAvg_flip,elStd,"horizontal",'Color',[.7 .7 .7],"LineStyle","none")
    %             set(gca,'TickDir','out'); box off;  grid off
    %             sgtitle([mouse ', ' num2str(length(ind_RF)) '/' num2str(nCells) ' cells, ' num2str(round(d,1)) ' deg diff (hypot)'])
    %             subtitle('st dev')
    %             rectangle('Position',[(stimAz+52)-r, (stimEl+29)-r, D, D],'Curvature',[1 1], 'EdgeColor','k', 'LineWidth',1.5);
    % print(fullfile(['\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_Staff\home\sara\Analysis\Neuropixel\', date, [ '\' date '-' mouse '_RFpopulationCenterAlignment.pdf']]),'-dpdf','-bestfit');
    start=start+1;
end

fprintf('Saving output... \n')

totalCells = totCells+nCells;
ind = intersect(resp_ind_dir_all, find(DSI_all>.5));
outDir=('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_Staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase');

analysisDir=('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_Staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase');
save(...
    fullfile([analysisDir '\CrossOri_randDirFourPhase_summary.mat']), ...
        'azs_all', ...
        'els_all', ...
        'layer_all',...
        'ind_sigRF_all', ...
        'cells_sigRFbyTime_On_all', ...
        'cells_sigRFbyTime_Off_all', ...
        'totalSpikesUsed_all', ...
        'avgImgs_all', ...
        'avgImgZscore_all', ...
        'avgImgZscoreThresh_all', ...
        'localConMap_data_all', ...
        'localConMap_map_all', ...
        'bestTimePoint_all', ...
        'stimEl', ...
        'stimAz', ...
        'nCells_list', ...
        'totCells', ...
        'PtTratio_all', ...
        'PtTdist_all', ...
        'slope_all', ...
        'refViolations_all', ...
        'nSpikesUsed_all', ...
        'depth_all', ...
        'channel_all', ...
        'F1F0_all', ...
        'Rp_all', ...
        'Rc_all', ...
        'Zp_all', ...
        'Zc_all', ...
        'amp_all', ...
        'b_all', ...
        'PCI_yfit', ...
        'PCI_sse', ...
        'PCI_rsq', ...
        'ZpZcPWdist_all', ...
        'plaid_corr_all', ...
        'gDSI_all', ...
        'DSI_all', ...
        'DSI_prefdir', ...
        'dir_yfit', ...
        'dir_sse', ...
        'dir_rsq', ...
        'k1_all', ...
        'L4top_all', ...
        'L4bot_all', ...
        'resp_ind_dir_all', ...
        'avg_resp_dir_f1dc_all', ...
        'avg_resp_dir_f1_all', ...
        'avg_resp_dir_dc_all', ...
        'avg_resp_dir_phaseSwap_all', ...
        'avg_resp_dir_all', ...
        'f1_all_N', ...
        'dc_all_N', ...
        'totalCells', ...
        'mouse_list', ...
        'expts' ...
)

fprintf('Done. \n')

%%
% ====================================
% plotting
% ====================================



%% refractory period violations

    refFrac = refViolations_all ./ nSpikesUsed_all * 100;
    floorVal = 1e-5; % corresponds to 0.001% in percent units
    refFrac(refFrac == 0) = floorVal;
    
    edges = logspace(log10(floorVal), 1, 40);   % Log-spaced bins for histogram (fraction units) from 0.001% to 100%

figure; hold on
    subplot 211
        histogram(refFrac, edges, 'FaceColor',[0.5 0.5 0.5], 'EdgeColor','none');
        set(gca, 'XScale', 'log','tickdir','out');
        xlim([floorVal, 10]); % up to 10 (1000%) or adjust if needed
        xlabel('Refractory period violations (%)');
        ylabel('Number of units');
        meanVal = mean(refFrac);
        xline(meanVal, '--k', sprintf('Mean = %.2f%%', meanVal), 'LabelOrientation','horizontal');
        xline(1, '--r', '1% Threshold', 'LabelOrientation','horizontal');
        xticks([floorVal, 1e-2, 1e-1, 1, 10]);
        xticklabels({'0.001', '0.01', '0.1', '1', '10'});
        refFracInc = length(find(refFrac<1));
        subtitle(['All cells. ' num2str(refFracInc) '/' num2str(length(refFrac)) ' < 1%'])
     subplot 212
        histogram(refFrac(ind), edges, 'FaceColor',[0.5 0.5 0.5], 'EdgeColor','none');
        set(gca, 'XScale', 'log','tickdir','out');
        xlim([floorVal, 10]); % up to 10 (1000%) or adjust if needed
        xlabel('Refractory period violations (%)');
        ylabel('Number of units');
        meanVal = mean(refFrac(ind));
        xline(meanVal, '--k', sprintf('Mean = %.2f%%', meanVal), 'LabelOrientation','horizontal');
        xline(1, '--r', '1% Threshold', 'LabelOrientation','horizontal');
        xticks([floorVal, 1e-2, 1e-1, 1, 10]);
        xticklabels({'0.001', '0.01', '0.1', '1', '10'});
        refFracInc = length(find(refFrac(ind)<1));
        subtitle(['Included cells. ' num2str(refFracInc) '/' num2str(length(refFrac(ind))) ' < 1%'])
    sgtitle('Refractory period violations')
    print(fullfile([outDir, '\randDirFourPhase_CrossOri_mouse_refractoryPeriodViolations.pdf']),'-dpdf','-bestfit');


figure;
    subplot 211
        histogram(refFrac, edges, 'FaceColor',[0.8 0.8 0.8], 'EdgeColor','none');
        meanVal = mean(refFrac);
        xline(meanVal, '--k', sprintf('Mean = %.2f%%', meanVal), 'LabelOrientation','horizontal'); hold on
        refFracInc = length(find(refFrac<1));
     subplot 211
        histogram(refFrac(ind), edges, 'FaceColor',[0.5 0.5 0.5], 'EdgeColor','none');
        set(gca, 'XScale', 'log','tickdir','out');
        xlim([floorVal, 10]); % up to 10 (1000%) or adjust if needed
        xlabel('Refractory period violations (%)');
        ylabel('Number of units');
        meanVal = mean(refFrac(ind));
        xline(meanVal, '--k', sprintf('Mean = %.2f%%', meanVal), 'LabelOrientation','horizontal');
        xline(1, '--r', '1% Threshold', 'LabelOrientation','horizontal');
        xticks([floorVal, 1e-2, 1e-1, 1, 10]);
        xticklabels({'0.001', '0.01', '0.1', '1', '10'});
        axis square
        refFracInc = length(find(refFrac(ind)<1));
        subtitle(['Included cells. ' num2str(refFracInc) '/' num2str(length(refFrac(ind))) ' < 1%'])
    sgtitle('Refractory period violations')
    print(fullfile([outDir, '\randDirFourPhase_CrossOri_mouse_refractoryPeriodViolations_1plot.pdf']),'-dpdf','-bestfit');


%% Fast spiking v regular spiking 

ind_depth = find(depth_all>800);


figure;
    subplot(4,3,1)
        scatter(PtTratio_all, PtTdist_all*1000, 10,'filled')
        ylabel('peak to trough dist (ms)')
        ylim([0 1])
        xlabel('peak to trough ratio')
        subtitle('all cells')
    subplot(4,3,2)
        scatter(PtTratio_all(ind_depth), PtTdist_all(ind_depth)*1000, 10,'filled')
        ylabel('peak to trough dist (ms)')
        ylim([0 1])
        xlabel('peak to trough ratio')
        subtitle('depth > -1200um')
    subplot(4,3,3)
        scatter(PtTratio_all(ind), PtTdist_all(ind)*1000, 10,'filled')
        ylabel('peak to trough dist (ms)')
        ylim([0 1])
        xlabel('peak to trough ratio')
        subtitle('resp to gratings & dsi > 0.5')

    subplot(4,3,4)
        scatter(gDSI_all,PtTdist_all*1000, 10, 'filled')
        ylabel('peak to trough dist (ms)')
        ylim([0 1])
        xlabel('gDSI_all')
    subplot(4,3,5)
        scatter(gDSI_all(ind_depth),PtTdist_all(ind_depth)*1000, 10, 'filled')
        ylabel('peak to trough dist (ms)')
        ylim([0 1])
        xlabel('gDSI_all')
    subplot(4,3,6)
        scatter(gDSI_all(ind),PtTdist_all(ind)*1000, 10, 'filled')
        ylabel('peak to trough dist (ms)')
        ylim([0 1])
        xlabel('gDSI_all')

    subplot(4,3,7)
        scatter(PtTratio_all, slope_all*1000, 10, 'filled')
        ylabel('slope')
        xlabel('peak to trough ratio')
    subplot(4,3,8)
        scatter(PtTratio_all(ind_depth), slope_all(ind_depth)*1000, 10, 'filled')
        ylabel('slope')
        xlabel('peak to trough ratio')
    subplot(4,3,9)
        scatter(PtTratio_all(ind), slope_all(ind)*1000, 10, 'filled')
        ylabel('slope')
        xlabel('peak to trough ratio')

    print(fullfile([outDir, '\randDirFourPhase_CrossOri_mouse_FS.pdf']),'-dpdf','-bestfit');





%%


[ZpZcStruct] = getZpZcStruct(avg_resp_dir_all, 'alignedTestDir');

plotZpZc4PhasePopulation(ZpZcStruct,ind,12)
sgtitle('Pattern direction selective cells at four phases')

print(fullfile([outDir, '\randDirFourPhase_CrossOri_mouse_ZpZcpopulation.pdf']),'-dpdf','-bestfit');

%%

figure;
    subplot 331
        cdfplot(amp_all(ind))
    subplot 332
        cdfplot(b_all(ind))
    subplot 333
        cdfplot(PCI_rsq(ind))


print(fullfile([outDir, '\randDirFourPhase_CrossOri_mouse_Summary.pdf']),'-dpdf','-bestfit');


%%

figure;
    pattpeak = max(PCI_yfit,[],2);    

    ind1 = intersect(find(Zp_all(1,:)>1.28),find(Zp_all(1,:)-Zc_all(1,:)>1.28));
    ind2 = intersect(find(Zp_all(2,:)>1.28),find(Zp_all(2,:)-Zc_all(2,:)>1.28));
    ind3 = intersect(find(Zp_all(3,:)>1.28),find(Zp_all(3,:)-Zc_all(3,:)>1.28));
    ind4 = intersect(find(Zp_all(4,:)>1.28),find(Zp_all(4,:)-Zc_all(4,:)>1.28));
    pattern1 = intersect(ind1,ind);
    pattern2 = intersect(ind2,ind);
    pattern3 = intersect(ind3,ind);
    pattern4 = intersect(ind4,ind);
    p = [pattern1; pattern2; pattern3; pattern4];
    [C,ia,ic] = unique(p);    
    a_counts = accumarray(ic,1);

    p1 = C(find(a_counts==1),:);
    p2 = C(find(a_counts==2),:);
    p3 = C(find(a_counts==3),:);
    p4 = C(find(a_counts==4),:);

    c1 = [0.9375    0.7813    0.7813];
    c2 = [0.9023    0.5742    0.5625];
    c3 = [0.8320    0.3672    0.3398];
    c4 = [0.7266    0.1094    0.1094];
    
    subplot(2,2,1)
        scatter(-amp_all(ind),pattpeak(ind),[],'filled')
        hold on
        scatter(-amp_all(p1),pattpeak(p1),[],c1,'filled')
        scatter(-amp_all(p2),pattpeak(p2),[],c2,'filled')
        scatter(-amp_all(p3),pattpeak(p3),[],c3,'filled')
        scatter(-amp_all(p4),pattpeak(p4),[],c4,'filled')
        ylabel('Mean pattern index (Zp-Zc)')
        xlabel('Spatial invariance (-amp)')
        ylim([-4 6])
        xlim([-6 0])
        set(gca,'TickDir','out'); axis square

print(fullfile([outDir, '\randDirFourPhase_CrossOri_mouse_SummaryLikeNicholas.pdf']),'-dpdf','-bestfit');




%% Which cells have an RF?

indCortex = find(depth_all>800);

ind_sigRF = sum(cells_sigRFbyTime_On_all,2)+sum(cells_sigRFbyTime_Off_all,2);
listnc  = 1:size(cells_sigRFbyTime_On_all,1);
indRF_pix     = listnc(ind_sigRF>0)';
indRF_con = find(bestTimePoint_all(:,2)>1);

indRF_pix = intersect(indRF_pix,indCortex);
indRF_con = intersect(indRF_con,indCortex);


indRFint = unique([indRF_pix; indRF_con]);

idxInt = intersect(indRF_pix, indRF_con);
idxMask = setdiff(indRF_pix, indRF_con);
idxCon = setdiff(indRF_con,indRF_pix);

pie_int = length(idxInt)/length(indCortex);
pie_mask = length(idxMask)/length(indCortex);
pie_con = length(idxCon)/length(indCortex);
pie_non = (length(indCortex) - (length(idxInt)+length(idxMask)+length(idxCon)))/length(indCortex);

pie_data = [pie_mask; pie_int; pie_con; pie_non];
pie_labl = ["mask"; "int"; "con"; "none"];
tbl = table(pie_data,pie_labl);

figure; subplot 331; piechart(tbl, "pie_data", "pie_labl")
movegui('center')
print(fullfile('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs\best_STA_timepoint', 'RFdetection_piechart.pdf'), '-dpdf','-fillpage')



% look specifically at cells included as direction-selective

% indRF_pix     = listnc(ind_sigRF>0)';
% indRF_con = find(bestTimePoint_all(:,2)>1);
% 
% indRF_pix = intersect(indRF_pix,ind);
% indRF_con = intersect(indRF_con,ind);
% 
% indRFint = unique([indRF_pix; indRF_con]);
% 
% idxInt = intersect(indRF_pix, indRF_con);
% idxMask = setdiff(indRF_pix, indRF_con);
% idxCon = setdiff(indRF_con,indRF_pix);
% 
% pie_int = length(idxInt)/length(ind);
% pie_mask = length(idxMask)/length(ind);
% pie_con = length(idxCon)/length(ind);
% pie_non = (length(ind) - (length(idxInt)+length(idxMask)+length(idxCon)))/length(ind);
% 
% pie_data = [pie_mask; pie_int; pie_con; pie_non];
% pie_labl = ["mask"; "int"; "con"; "none"];
% tbl = table(pie_data,pie_labl);
% 
% figure; subplot 331; piechart(tbl, "pie_data", "pie_labl")
% movegui('center')
% print(fullfile('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs\best_STA_timepoint', 'RFdetection_piechart.pdf'), '-dpdf','-fillpage')



%% Which time point is the best RF?

% Calculate best it by taking max zscore of how image
for ic = 1:totalCells
    for it = 2:4
        avgImgZscore(it,:,:) = squeeze(avgImgZscore_all(ic,it,:,:));     % Grab avg zscore STA images for time points 0.04 0.07 and 0.1
    end

    % ==== FINDS BEST TIME WINDOW USING MAX ZSCORE ====  
    [m, it_best] = max(sum(sum(abs(avgImgZscore(:,:,:)),2),3),[],1);      % which of the three has the max cumulative zscore?
    
    bestTimePoint_all(ic,3) = it_best;
    bestTimePoint_all(ic,4) = m;
end


% Calculate best it by taking zscore threshold mask and taking highest
% cumulative CI value
for ic = 1:totalCells
    for it = 2:4
        pixMask             = imgaussfilt(abs(squeeze(avgImgZscoreThresh_all(ic,it,:,:))),3);
        conMap              = squeeze(localConMap_map_all(ic, it, :,:));
        maskMap             = pixMask.*conMap;
        maskMap_sum(ic,it)  = mean(maskMap(:));
    end
    
    [m, it_best] = max(maskMap_sum(ic,:),[],2);

    bestTimePoint_all(ic,5) = it_best;
    bestTimePoint_all(ic,6) = m;
    
end



% Plot agreement of the 3 methods
figure; 
    subplot 421
        A = bestTimePoint_all(indRFint, [1 3 5]);
        M1 = A(:,1);  M2 = A(:,2);  M3 = A(:,3);
        pairAgree = [
            mean(M1 == M2 & M2 == M3);                 % all three agree
            mean(M1 ~= M2 & M1 ~= M3 & M2 ~= M3);       % all three different
            mean(M1 == M2);
            mean(M1 == M3);
            mean(M2 == M3);
            ];
        labels = ["All 3 same"; "All 3 different"; "M1=M2"; "M1=M3"; "M2=M3"];
        bar(pairAgree);  ylim([0 1])
        xticklabels(labels);
        ylabel("Fraction of Units");
    print(fullfile('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs\best_STA_timepoint', 'bargraph_agreementOfBestSTAtimeTechniques.pdf'), '-dpdf','-fillpage')

idx_allAgree = find( ...
    bestTimePoint_all(:,1) == bestTimePoint_all(:,3) & ...
    bestTimePoint_all(:,3) == bestTimePoint_all(:,5) );
best_idx = intersect(idxInt, idx_allAgree);




% plot best STA timepoints for the 3 measurements
for ii = 1:length(indRFint)
    ic = indRFint(ii);

    avgImgZscore = squeeze(avgImgZscore_all(ic,:,:,:));     % Grab avg zscore STA images for all time points

    figure;
        is = 1;
        for it = 2:4
            subplot(6,3,is)
                imagesc(medfilt2(imgaussfilt(squeeze(avgImgZscore(it,:,:)),1))); colormap('gray'); clim([-4 4])
                set(gca, 'XTick', [], 'YTick', [])
                set(gca, 'Box', 'off')
                is=is+1;
        end

    movegui('center')
    sgtitle(['cell ' num2str(ic) ', itCon = ' num2str(bestTimePoint_all(ic,1)) ', itPix = ' num2str(bestTimePoint_all(ic,3)) ', itMask = ' num2str(bestTimePoint_all(ic,5))])
    print(fullfile('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs\best_STA_timepoint', [num2str(ii) '_cell' num2str(ic) '.pdf']), '-dpdf','-fillpage')
    close all
end


%% plot example cells for how the zscore threshold mask covers the local contrast map 

for ic = 546
    figure;
    ax = gca;
    movegui('center')
    for it = 2:4
        subplot(6,3,it-1)
            imagesc(squeeze(localConMap_data_all(ic,it,:,:))); colormap('gray'); set(gca,'CLim',[-4 4])
        subplot(6,3,it-1+3)
            imagesc(squeeze(localConMap_map_all(ic,it,:,:))); colormap('gray');  set(gca,'CLim',[0 7])
        subplot(6,3,it-1+6)
            conmap = squeeze(localConMap_map_all(ic,it,:,:));
            histogram(conmap(:),[0:.28:7]); hold on; xline(quantile(conmap(:),0.9)); axis square; ylim([0 700]); xlim([0 7])
            subtitle([num2str(quantile(conmap(:),0.9))])
        subplot(6,3,it-1+9)
            imagesc(squeeze(avgImgZscoreThresh_all(ic,it,:,:))); colormap('gray'); 

        pixMask             = imgaussfilt(abs(squeeze(avgImgZscoreThresh_all(ic,it,:,:))),3);
        conMap              = squeeze(localConMap_map_all(ic, it, :,:));
        maskMap             = pixMask.*conMap;
        maskMap_sum(ic,it)  = mean(maskMap(:));

        subplot(6,3,it-1+12)
            imagesc(pixMask); colormap('gray'); set(gca,'CLim',[0 0.5])
            if it == 2; colorbar; end
        subplot(6,3,it-1+15)
            imagesc(maskMap); colormap('gray'); set(gca,'CLim',[0 3])
            if it == 2; colorbar; end
    end
    sgtitle(['cell ' num2str(ic)])
    print(fullfile('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs\best_STA_timepoint', ['exampleCell' num2str(ic) '.pdf']), '-dpdf','-fillpage')
    
end

%% fit RF with activecontour/Gabor filter and plot all cell information
close all

doGabor = 0;
indF = idxInt;


% Initialize for activecontour fit
    STAimage = zeros([length(indF) 29 52]);
    r = [];
    rsqAC = [];
    rsqACsm = [];
    it_all = [];
    ACfit = [];

if doGabor == 1
    % Initialize for gabor fit
        gaborpatch = [];
        gaborfit = struct();
        rsqGabor = [];
        options.visualize = 0;
        options.parallel = 0;
        options.shape   = 'elliptical';
        options.runs    = 48;
end

for ii = 1:length(indF)
    ic = indF(ii);
    
    for it = 1:5
        avgImgZscore(it,:,:) = squeeze(avgImgZscore_all(ic,it,:,:));     % Grab avg zscore STA images for all time points
    end

    it_sigRFon  = find(cells_sigRFbyTime_On_all(ic,:)>0);        % which time points did I find a RF subunit?
    it_sigRFoff = find(cells_sigRFbyTime_Off_all(ic,:)>0);
    it_sigRF    = unique([it_sigRFon, it_sigRFoff]);
    
    it_best = bestTimePoint_all(ic,1);
    it_all(ii) = it_best;

    zscoreSTA_bestit    = squeeze(avgImgZscore(it_all(ii),:,:));  
    zscoreSTA_filt      = medfilt2(imgaussfilt(zscoreSTA_bestit,1));                        % zscore STA to use for fits, Rsq, etc

    [az, el] = getRFcenter(zscoreSTA_filt);
    azs(ii) = az;
    els(ii) = el;

    maskOn = zeros(29,52);
    maskOff = zeros(29,52);
    Lon = zeros(29,52);
    Loff = zeros(29,52);

    if ismember(it_best, it_sigRFon)      % if there are any on subunits at the chosen time point...
        [bw]            = findRFsubunit(zscoreSTA_filt,1);
        maskOn(:,:)     = bw;
        [B,Lon]         = bwboundaries(maskOn,'noholes');
    end

    if ismember(it_best, it_sigRFoff)
        [bw]            = findRFsubunit(zscoreSTA_filt,2);
        maskOff(:,:)    = bw;
        [B,Loff]        = bwboundaries(maskOff,'noholes');
    end

    STAimage(ii,:,:)    = zscoreSTA_filt;

    AC = (Lon - Loff);
    AC_sm= imgaussfilt(AC,2);

    rsq  = getRsqLinearRegress_SG(zscoreSTA_filt, AC);
    rsq_sm = getRsqLinearRegress_SG(zscoreSTA_filt, AC_sm);
    ACfit(ii,:,:) = AC;
    ACfitsm(ii,:,:) = AC_sm;
    rsqAC(ii) = rsq;
    rsqACsm(ii) = rsq_sm;


    if doGabor == 1
        results             = fit2dGabor_SG(zscoreSTA_filt,options);
        gaborfit(ii).fit    = results.fit;
        gaborpatch(ii,:,:)  = results.patch;
        rsqGabor(ii)        = results.r2;
    end
end

% 
% save( ...
%     fullfile(['\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs\', ...
%         ['NPsummary_gaborFits_Contrast90STAtime.mat']]), ...
%         'gaborfit', ...
%         'gaborpatch', ...
%         'rsqGabor', ...
%         'ACfit', ...
%         'rsqAC'...
%     );

load( ...
    fullfile(['\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs\', ...
        ['NPsummary_gaborFits_Contrast90STAtime.mat']]));

%% Plot STAs and fits

% Initialize for polar plots
x       = [-150:30:180];
x_rad   = deg2rad(x);
[avg_resp_grat, avg_resp_plaid] = getAlignedGratPlaidTuning(avg_resp_dir_all);

for ii = 1:length(indF)
    ic = indF(ii);
 
    avgImgZscore = squeeze(avgImgZscore_all(ic,:,:,:));     % Grab avg zscore STA images for all time points

    figure;
        subplot(6,3,1)
            for im = 1:4
                polarplot([x_rad x_rad(1)], [avg_resp_plaid(ic,:,im) avg_resp_plaid(ic,1,im)])
                hold on
            end
            polarplot([x_rad x_rad(1)], [avg_resp_grat(ic,:) avg_resp_grat(ic,1)],'k', 'LineWidth',2) 
        for it = 1:5
            subplot(6,3,it+1)
                imagesc(medfilt2(imgaussfilt(squeeze(avgImgZscore(it,:,:)),1))); colormap('gray');  set(gca,'CLim',[-4 4])
        end
        subplot(6,3,7)
            imagesc(squeeze(ACfit(ii,:,:))); colormap('gray'); clim([-1 1])
            subtitle(['activecontour fit - rsq: ' num2str(round(rsqAC(ii),2))])
         subplot(6,3,8)
            imagesc(squeeze(ACfitsm(ii,:,:))); colormap('gray');  clim([-1 1]) 
            subtitle(['activecontour fit smooth - rsq: ' num2str(round(rsqACsm(ii),2))])
         subplot(6,3,9)
            imagesc(squeeze(gaborpatch(ii,:,:))); colormap('gray');   
            subtitle(['gabor fit - rsq: ' num2str(round(rsqGabor(ii),2))])
         subplot(6,3,10)
            threshImg = squeeze(avgImgZscoreThresh_all(ic,it_all(ii),:,:));
            imagesc(threshImg); colormap('gray');   
            subtitle(['timepoint ' num2str(it_all(ii))])
         subplot(6,3,11)
            threshImg = squeeze(avgImgs_all(ic,it_all(ii),:,:));  set(gca,'CLim',[170 180]); colorbar
            imagesc(threshImg); colormap('gray');   
            subtitle(['STA, timepoint ' num2str(it_all(ii))])
         subplot(6,3,12)
            threshImg = squeeze(avgImgZscore_all(ic,it_all(ii),:,:));  set(gca,'CLim',[-7 7]); colorbar
            imagesc(threshImg); colormap('gray');   
            subtitle(['STA, timepoint ' num2str(it_all(ii))])

    movegui('center')
    sgtitle(['cell ' num2str(ic) ', nspikesUsed ' num2str(totalSpikesUsed_all(ic))])
    print(fullfile('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs', [num2str(ii) '_cell' num2str(ic) '.pdf']), '-dpdf','-fillpage')
    close all
end


%% Crop STA

ind = intersect(resp_ind_dir_all, find(DSI_all>.5));
ind_DS = intersect(indF,ind);

for ii = 1:(length(ind_DS))
    ic = ind_DS(ii);
    avgImgZscore = squeeze(avgImgZscore_all(ic,:,:,:));     % Grab avg zscore STA images for all time points
    data = medfilt2(imgaussfilt(squeeze(avgImgZscore(bestTimePoint_all(ic,1),:,:)),1));
    [el, az, elWM, azWM] = getRFcenter(data); % reversed because of how I had swapped xDim and yDim for the image
    sideLength = 20;
    [data_cropped] = cropRFtoCenter(azWM, elWM, data, sideLength);
    STA_cropped(:,:,ii) = data_cropped;
end

%% Run gabor on cropped STAs
% run gabor on cropped
    gaborpatch = [];
    gaborfit = struct();
    rsqGabor = [];
    options.visualize = 0;
    options.parallel = 0;
    options.shape   = 'elliptical';
    options.runs    = 48;

for ii = [1:38 40:length(ind_DS)]
    % Initialize for gabor fit
    results             = fit2dGabor_SG(STA_cropped(:,:,ii),options);
    gaborfit(ii).fit    = results.fit;
    gaborpatch(ii,:,:)  = results.patch;
    rsqGabor(ii)        = results.r2;
end

results_crop    = results;
gaborfit_crop   = gaborfit;
gaborpatch_crop = gaborpatch;
rsqGabor_crop   = rsqGabor;


%% plot

for ii = 1:length(ind_DS)
    if ii~=39
    ic = ind_DS(ii);
 
    avgImgZscore = squeeze(avgImgZscore_all(ic,:,:,:));     % Grab avg zscore STA images for all time points

    % figure;
        subplot(7,3,1)
            for im = 1:4
                polarplot([x_rad x_rad(1)], [avg_resp_plaid(ic,:,im) avg_resp_plaid(ic,1,im)])
                hold on
            end
            polarplot([x_rad x_rad(1)], [avg_resp_grat(ic,:) avg_resp_grat(ic,1)],'k', 'LineWidth',2) 
        for it = 1:5
            subplot(7,3,it+1)
                imagesc(medfilt2(imgaussfilt(squeeze(avgImgZscore(it,:,:)),1))); colormap('gray'); set(gca,'CLim',[-4 4])
        end
        iif = find(indF == ic);
        subplot(7,3,7)
            imagesc(squeeze(ACfit(iif,:,:))); colormap('gray'); clim([-1 1])
            subtitle(['activecontour fit - rsq: ' num2str(round(rsqAC(iif),2))])
         subplot(7,3,8)
            imagesc(squeeze(ACfitsm(iif,:,:))); colormap('gray');  clim([-1 1]) 
            subtitle(['activecontour fit smooth - rsq: ' num2str(round(rsqACsm(iif),2))])
         subplot(7,3,9)
            imagesc(squeeze(gaborpatch(iif,:,:))); colormap('gray');   
            subtitle(['gabor fit - rsq: ' num2str(round(rsqGabor(iif),2))])
         subplot(7,3,10)
            threshImg = squeeze(avgImgZscoreThresh_all(ic,it_all(iif),:,:));
            imagesc(threshImg); colormap('gray');   
            subtitle(['timepoint ' num2str(it_all(iif))])
         subplot(7,3,11)
            threshImg = squeeze(avgImgs_all(ic,it_all(iif),:,:));  set(gca,'CLim',[170 180]); colorbar
            imagesc(threshImg); colormap('gray');   
            subtitle(['STA, timepoint ' num2str(it_all(iif))])
         subplot(7,3,12)
            threshImg = squeeze(avgImgZscore_all(ic,it_all(iif),:,:));  set(gca,'CLim',[-7 7]); colorbar
            imagesc(threshImg); colormap('gray');   
            subtitle(['STA, timepoint ' num2str(it_all(iif))])
         subplot(7,3,13)
             data = medfilt2(imgaussfilt(squeeze(avgImgZscore(bestTimePoint_all(ic,1),:,:)),1));
             imagesc(medfilt2(imgaussfilt(squeeze(avgImgZscore(bestTimePoint_all(ic,1),:,:)),1))); set(gca,'CLim',[-4 4])
             [el, az] = getRFcenter(data); % reversed because of how I had swapped xDim and yDim for the image
             hold on
             plot(az, el, 'm.', 'MarkerSize', 10); hold on 
         subplot(7,3,14)
             sideLength = 20;
             [data_cropped] = cropRFtoCenter(az, el, data, sideLength);
             imagesc(data_cropped); colormap('gray'); set(gca,'CLim',[-4 4]); axis square
             subtitle('weighted mean')
             STA_cropped(:,:,ii) = data_cropped;
        if ii ~= 39
        subplot(7,3,15)
            imagesc(squeeze(gaborpatch_crop(ii,:,:))); colormap('gray'); axis square
            subtitle(['gabor fit - rsq: ' num2str(round(rsqGabor_crop(ii),2))])
        subplot(7,3,16)
            [params, DoGOn_modelRF(ii,:,:), fitInfo] = fitDoG2D(data_cropped);
            DoGOn_rsq(ii)  = getRsqLinearRegress_SG(data_cropped, squeeze(DoGOn_modelRF(ii,:,:)));
                 imagesc(squeeze(DoGOn_modelRF(ii,:,:))); colormap('gray'); set(gca,'CLim',[-2 2]); axis square
                 subtitle(['DoG - rsq ' num2str(round(DoGOn_rsq(ii),2))])
        subplot(7,3,17)
            [params, DoGOff_modelRF(ii,:,:), fitInfo] = fitDoG2D(-data_cropped);
            DoGOff_rsq(ii)  = getRsqLinearRegress_SG(data_cropped, -squeeze(DoGOff_modelRF(ii,:,:)));
                 imagesc(-squeeze(DoGOff_modelRF(ii,:,:))); colormap('gray'); set(gca,'CLim',[-2 2]); axis square
                 subtitle(['inv DoG - rsq ' num2str(round(DoGOff_rsq(ii),2))])
        subplot(7,3,18)
            [params, nonConDoG_modelRF(ii,:,:), fitInfo] = fitNonConcentricEllipticalDoG(data_cropped);
            nonConDoG_rsq(ii)  = getRsqLinearRegress_SG(data_cropped, squeeze(nonConDoG_modelRF(ii,:,:)));
                 imagesc(squeeze(nonConDoG_modelRF(ii,:,:))); colormap('gray'); set(gca,'CLim',[-2 2]); axis square
                 subtitle(['noncon DoG - rsq ' num2str(round(nonConDoG_rsq(ii),2))])
        end
    movegui('center')
    sgtitle(['cell ' num2str(ic) ', nspikesUsed ' num2str(totalSpikesUsed_all(ic))])
    print(fullfile('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs\direction_selective', [num2str(ii) '_cell' num2str(ic) '.pdf']), '-dpdf','-fillpage')
    close all
    else
    end
end


figure;
    subplot(3,2,1)
        scatter(nonConDoG_rsq([1:38 40:end]),rsqGabor_crop([1:38 40:end]), 20, 'filled'); hold on
        subtitle('Rsq')
        xlabel('nonconentric DoG')
        ylabel('gabor')
        ylim([0 1])
        xlim([0 1])
        refline(1)
        set(gca, 'TickDir', 'out'); axis square;
   subplot(3,2,2)
        scatter(pref_F1F0(ind_DS([1:38 40:end])), rsqGabor_crop([1:38 40:end]), 20, 'filled'); hold on
        subtitle('F1F0 preferred direction')
        xlabel('F1F0 pref')
        ylabel('gabor')
        set(gca, 'TickDir', 'out'); axis square;
    subplot(3,2,3)
        scatter(pref_F1F0(ind_DS([1:38 40:end])), nonConDoG_rsq([1:38 40:end]), 20, 'filled'); hold on
        subtitle('F1F0 preferred direction')
        xlabel('F1F0 pref')
        ylabel('nonconentric DoG')
        set(gca, 'TickDir', 'out'); axis square;
    subplot(3,2,4)
        scatter(PCI_max(ind_DS([1:38 40:end])), nonConDoG_rsq([1:38 40:end]), 20, 'filled'); hold on
        subtitle('PCI max')
        xlabel('PCI max')
        ylabel('nonconentric DoG')
        set(gca, 'TickDir', 'out'); axis square;

diff_rsq = rsqGabor_crop - nonConDoG_rsq;       % positive if gabor is better
rel_diff = diff_rsq ./ max(rsqGabor_crop, nonConDoG_rsq);  % normalized difference

    subplot(3,2,5)
        scatter(-amp_all(ind_DS([1:38 40:end])), PCI_max(ind_DS([1:38 40:end])), 20, rel_diff([1:38 40:end]), 'filled'); colormap('cool'); clim([-0.5 0.5]); colorbar; hold on
        subtitle('rel diff in Rsq (pink = gabor, cyan = DoG)')
        xlabel('- modulation amp')
        ylabel('PCI_max')
        set(gca, 'TickDir', 'out'); axis square;


%%

avg_F1F0 = mean(F1F0_all,2);

idx = sub2ind(size(F1F0_all), (1:size(F1F0_all,1))', DSI_prefdir(:));
pref_F1F0 = F1F0_all(idx);

PCI_max = max(PCI_yfit,[],2);

[tf, loc] = ismember(best_idx, idxInt);
best_idx_idxInt = loc(tf);  %best_idx and idxInt are from the same big list, so I needed to find which values to index in rsqAC which is made from idxInt not the original big list

figure;
    subplot(2,2,1)
        scatter(rsqAC(best_idx_idxInt),rsqGabor(best_idx_idxInt), 20, 'filled'); hold on
        subtitle('Rsq')
        xlabel('activecontour')
        ylabel('gabor')
        ylim([0 1])
        xlim([0 1])
        refline(1)
        set(gca, 'TickDir', 'out'); axis square;
    subplot(2,2,2)
        scatter(rsqACsm(best_idx_idxInt),rsqGabor(best_idx_idxInt), 20, 'filled'); hold on
        subtitle('Rsq')
        xlabel('activecontour smooth')
        ylabel('gabor')
        ylim([0 1])
        xlim([0 1])
        refline(1)
        set(gca, 'TickDir', 'out'); axis square;
    subplot(2,2,3)
        scatter(totalSpikesUsed_all(best_idx)',rsqAC(best_idx_idxInt), 20, 'filled'); hold on
        scatter(totalSpikesUsed_all(best_idx)',rsqGabor(best_idx_idxInt), 20, 'filled');
        subtitle('num spikes used for STA - AC blue')
        xlabel('nspikes')
        ylabel('Rsq')
        ylim([0 1])
        set(gca, 'XScale', 'log')
        set(gca, 'TickDir', 'out'); axis square; 
    % subplot(2,2,4)
    %     scatter(refFrac(indF)',rsqAC, 20, 'filled'); hold on
    %     scatter(refFrac(indF)',rsqGabor, 20, 'filled');
    %     subtitle('% ref violations, AC blue')
    %     xlabel('% ref period violations')
    %     ylabel('rsq')
    %     ylim([0 1])
    %     set(gca, 'XScale', 'log')
    %     set(gca, 'TickDir', 'out'); axis square; 
    movegui('center')
    print(fullfile('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs', ['controlanalyses.pdf']), '-dpdf','-fillpage')

 figure;
    sgtitle('F1/F0 plots')
    subplot(3,3,5)
        scatter(avg_F1F0(indF),rsqAC, 20, 'filled'); hold on
        subtitle('F1/F0, avg across dir')
        xlabel('F1/F0')
        ylabel('AC rsq')
        ylim([0 1])
        set(gca, 'TickDir', 'out'); axis square
    subplot(3,3,6)
        scatter(pref_F1F0(indF),rsqAC, 20, 'filled'); hold on
        subtitle('F1/F0, pref dir')
        xlabel('F1/F0')
        ylabel('AC rsq')
        ylim([0 1])
        set(gca, 'TickDir', 'out'); axis square
    subplot(3,3,7)
        histogram(pref_F1F0(ind),[0:.2:2]); hold on
        histogram(pref_F1F0(indF),[0:.2:2])
        subtitle('linearity (f1/f0), included DS cells')
        xlabel('F1F0, pref dir')
        set(gca, 'TickDir', 'out'); axis square
    subplot(3,3,8)
        scatter(pref_F1F0(ind),b_all(ind), 20, 'filled'); hold on
        scatter(pref_F1F0(indF),b_all(indF), 20, 'filled')
        subtitle('Mean pattern index')
        xlabel('F1F0, prefdir')
        ylabel('fit baseline')
        % xlim([0 1])
        set(gca, 'TickDir', 'out'); axis square
    subplot(3,3,9)
        scatter(pref_F1F0(ind),PCI_max(ind), 20, 'filled'); hold on
        scatter(pref_F1F0(indF),PCI_max(indF), 20, 'filled')
        subtitle('Peak pattern index')
        xlabel('F1F0, pref dir')
        ylabel('fit peak')
        % xlim([0 1])
        set(gca, 'TickDir', 'out'); axis square
    print(fullfile('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs', 'F1F0_comparisons.pdf'), '-dpdf','-fillpage')

movegui('center')

%%
for i = 1:size(gaborfit,2)
    fits(i) = gaborfit(i).fit;  % store results in array of structs
end

    % a                     amplitude (peak amplitude of the Gabor)
    % b                     DC offset (baseline response)
    % x0 & y0               center location of the Gaussian envelope (RF center in x and y coordinates
    % sigmax & sigmay       standard deviations of the Gaussian envelope along its major and minor axes
    % theta                 orientation of the Gabor filter in radians (0=horizontal, pi/2=vertical)
    % phi                   something phase related?
    % lambda                wavelength (spatial period)
    % phase                 phase offset of sinusoid

sigmax_all = [fits(:).sigmax];
sigmay_all = [fits(:).sigmay];
gamma_all = max(sigmax_all, sigmay_all) ./ min(sigmax_all, sigmay_all);  % Aspect ratio always >= 1
area_fwhm = 2 * pi * log(2) .* sigmax_all .* sigmay_all;
    
    clear props
    for ic = 1:length(indF)
        bw2 = squeeze(ACfit(ic,:,:));
        bw2(find(bw2<0)) = 1;
        [B,L] = bwboundaries(bw2,'noholes');
        % get properties of shape
        clear tmp
        tmp = regionprops(bw2, ...
                 'Area', ...
                 'BoundingBox', ...
                 'Circularity', ...
                 'Centroid', ...
                 'ConvexHull', ...
                 'Eccentricity', ...
                 'EquivDiameter', ...
                 'Extent', ...
                 'FilledArea',...
                 'MajorAxisLength', ...
                 'MinorAxisLength', ...
                 'Orientation');
          props(ic) = tmp;
    end
    
    aspRatio = [props.MajorAxisLength]./[props.MinorAxisLength];
    circ = [props.Circularity];
    boundingbox = [props.BoundingBox];
        box = boundingbox(:,3:4:207).*boundingbox(:,4:4:208);
    diam = [props.EquivDiameter];
    area = [props.FilledArea];





    %%

% gaborpatch - (nCells, xDim, yDim)
% ACfit - (nCells, xDim, yDim)

filts3 = find(indF<194);
filts4 = find(indF>193);


    [g3_STA] = convolveRFwithStim(STAimage(filts3,:,:),3);
    [g4_STA] = convolveRFwithStim(STAimage(filts4,:,:),4);
    [g3_AC] = convolveRFwithStim(ACfit(filts3,:,:),3);
    [g4_AC] = convolveRFwithStim(ACfit(filts4,:,:),4);
    [g3_ACsm] = convolveRFwithStim(ACfitsm(filts3,:,:),3);
    [g4_ACsm] = convolveRFwithStim(ACfitsm(filts4,:,:),4);
    [g3_Gabor] = convolveRFwithStim(gaborpatch(filts3,:,:),3);
    [g4_Gabor] = convolveRFwithStim(gaborpatch(filts4,:,:),4);

   
beforeSpike = [0.25 0.1 0.07 0.04 0.01]; % Look 40 ms before the spike

% iexp11
    cells = indF(filts3); 
    its = beforeSpike(it_all(filts3));
    its(its==0.01) = 0.04;
    [spkCounts{1}] = getSpkTimesForRFConvolution(cells,its,0.06,11);    % inputs: (cells,times,binsize,iexp)
% iexp13 onwards
    startCellcount = nCells_list(1);
    for ie = 2:length(nCells_list)
        nCells = nCells_list(ie);
        cellsn = find((startCellcount < indF) & (indF < (startCellcount + nCells + 1)));
        cells = indF(cellsn)-startCellcount;
        its = beforeSpike(it_all(cellsn));
        its(its==0.01) = 0.04;
        startCellcount = startCellcount + nCells;
        [spkCounts{ie}] = getSpkTimesForRFConvolution(cells,its,0.06,expts(ie));
    end
    
spkCounts3 = [spkCounts{1}];     
spkCounts4 = [spkCounts{2:10}];


nCells = size(spkCounts4,2);
r = zeros(1, nCells);
for i = 1:nCells
    C = corrcoef(g4_STA(:,i), spkCounts4(:,i));
    r(i) = C(1,2);  % correlation coefficient for cell i
end
R2 = r.^2;

nCells = size(spkCounts3,2);
r_sta3 = zeros(1, nCells);
r_gab3 = zeros(1, nCells);
r_ac3 = zeros(1, nCells);
r_acsm3 = zeros(1, nCells);
for i = 1:nCells
    C = corrcoef(g3_STA(:,i), spkCounts3(:,i));
    r_sta3(i) = C(1,2);  % correlation coefficient for cell i
    C = corrcoef(g3_Gabor(:,i), spkCounts3(:,i));
    r_gab3(i) = C(1,2);  % correlation coefficient for cell i
    C = corrcoef(g3_AC(:,i), spkCounts3(:,i));
    r_ac3(i) = C(1,2);  % correlation coefficient for cell i
    C = corrcoef(g3_ACsm(:,i), spkCounts3(:,i));
    r_acsm3(i) = C(1,2);  % correlation coefficient for cell i
end

nCells = size(spkCounts4,2);
r_sta4 = zeros(1, nCells);
r_gab4 = zeros(1, nCells);
r_ac4 = zeros(1, nCells);
r_acsm4 = zeros(1, nCells);
for i = 1:nCells
    C = corrcoef(g4_STA(:,i), spkCounts4(:,i));
    r_sta4(i) = C(1,2);  % correlation coefficient for cell i
    C = corrcoef(g4_Gabor(:,i), spkCounts4(:,i));
    r_gab4(i) = C(1,2);  % correlation coefficient for cell i
    C = corrcoef(g4_AC(:,i), spkCounts4(:,i));
    r_ac4(i) = C(1,2);  % correlation coefficient for cell i
    C = corrcoef(g4_ACsm(:,i), spkCounts4(:,i));
    r_acsm4(i) = C(1,2);  % correlation coefficient for cell i
end

r_sta = [r_sta3, r_sta4];
r2_sta = [square(r_sta3), square(r_sta4)];
r_gab = [r_gab3, r_gab4];
r2_gab = [square(r_gab3), square(r_gab4)];
r_ac = [r_ac3, r_ac4];
r2_ac = [square(r_ac3), square(r_ac4)];
r_acsm = [r_acsm3, r_acsm4];
r2_acsm = [square(r_acsm3), square(r_acsm4)];


% rsqAC
% rsqACsm
% rsqGabor

diff_rsq = rsqGabor - rsqAC;       % positive if gabor is better
rel_diff = diff_rsq ./ max(rsqGabor, rsqAC);  % normalized difference

figure; 
    cmap = redblue;
    subplot(2,2,1)
        scatter(r_ac(best_idx_idxInt),r_gab(best_idx_idxInt),20,rel_diff(best_idx_idxInt),'filled'); hold on; colormap(cmap); movegui('center'); clim(gca, [-.7 .7]);colorbar;
        xlabel('ac'); xlim([0 0.5]); ylabel('gabor'); ylim([0 0.5]); refline(1); axis square; set(gca, 'TickDir', 'out');
    subplot(2,2,2)
        scatter(r_acsm(best_idx_idxInt),r_gab(best_idx_idxInt),20,rel_diff(best_idx_idxInt),'filled'); hold on; colormap(cmap); colorbar; movegui('center'); clim(gca, [-.7 .7]);
        xlabel('ac smooth'); xlim([0 0.5]); ylabel('gabor'); ylim([0 0.5]); refline(1); axis square; set(gca, 'TickDir', 'out');
    print(fullfile('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs', ['filter_dotproducts.pdf']), '-dpdf','-fillpage')





figure; scatter(r2_ac,r2_gab,20,r2_sta,'filled'); hold on; colorbar; movegui('center'); sgtitle(' Rsq')
    xlabel('ac'); xlim([0 0.2]); ylabel('gabor'); ylim([0 0.2]); refline(1); 


    
%% New plotting

aspRatioGabor = gamma_all;
indPlot = find(r_gab>0.1);

figure; sgtitle('Gabor fit, measurements and analysis')
    subplot(3,3,1)
        histogram(gamma_all, 100)
        subtitle(['Asp Ratio, ' num2str(length(gamma_all)) ' cells'])
    subplot(3,3,2)
        histogram(gamma_all(indPlot), 100)
        subtitle(['Asp Ratio, ' num2str(length(indPlot)) ' cells'])
      subplot(3,3,3)
        histogram(area_fwhm, 100)
        subtitle(['Area FWHM, ' num2str(length(gamma_all)) ' cells'])
    subplot(3,3,4)
        histogram(area_fwhm(indPlot), 100)
        subtitle(['Area FWHM, ' num2str(length(indPlot)) ' cells'])
    subplot(3,3,5)
        scatter(area_fwhm,gamma_all,15,b_all(indF),'filled'); colorbar
        xlabel('area fwhm'); ylabel('aspect ratio'); set(gca, 'TickDir', 'out');
    subplot(3,3,6)
        scatter(area_fwhm(indPlot),gamma_all(indPlot),15,b_all(indF(indPlot)),'filled'); colorbar
        xlabel('area fwhm'); ylabel('aspect ratio'); set(gca, 'TickDir', 'out');
        
x = area_fwhm(indPlot);
y = gamma_all(indPlot);
z = b_all(indF(indPlot));   
xEdges = linspace(min(x), max(x), 15);   % 15 bins
yEdges = linspace(min(y), max(y), 15);

[ix, ~] = discretize(x, xEdges); % For each x(i), tell me which interval of xEdges it falls into
[iy, ~] = discretize(y, yEdges);

% Convert 2D bins → linear index
nx = numel(xEdges) - 1;
linIdx = sub2ind([nx, numel(yEdges)-1], ix, iy);

% Average Z per bin
zMean = accumarray(linIdx(:), z(:), [], @mean, NaN);

% Reshape into heatmap
zmap = reshape(zMean, nx, []);


% Plot
xCenters = (xEdges(1:end-1) + xEdges(2:end)) / 2;
yCenters = (yEdges(1:end-1) + yEdges(2:end)) / 2;

figure;
    subplot 221
    imagesc(xCenters, yCenters, zmap')   % note transpose for x–y orientation
    axis xy
    colorbar
    xlabel('RF area (FWHM)')
    ylabel('Aspect ratio')
    title('Mean baseline per bin')
    cb = colorbar;
    cb.Label.String = 'baseline';


z = amp_all(indF);   
zMean = accumarray(linIdx(:), z(:), [], @mean, NaN);
zmap = reshape(zMean, nx, []);

    subplot 222
    imagesc(xCenters, yCenters, zmap')   % transpose for correct orientation
    axis xy
    colorbar
    xlabel('RF area (FWHM)')
    ylabel('Aspect ratio')
    title('Mean amp per bin')
    cb = colorbar;
    cb.Label.String = 'mod amplitude';

% Count number of cells per bin
binCount = accumarray(linIdx(:), 1, [], @sum, 0);

% Reshape into heatmap
countMap = reshape(binCount, nx, []);

subplot 223
    imagesc(xCenters, yCenters, countMap')
    axis xy
    colorbar
    xlabel('RF area (FWHM)')
    ylabel('Aspect ratio')
    title('Cell count per bin')
    
    cb = colorbar;
    cb.Label.String = 'n cells';
    for ix = 1:length(xCenters)
        for iy = 1:length(yCenters)
            n = countMap(ix, iy);
            if n > 0
                text(xCenters(ix), yCenters(iy), num2str(n), ...
                    'HorizontalAlignment', 'center', ...
                    'VerticalAlignment', 'middle', ...
                    'Color', 'k', 'FontSize', 8);
            end
        end
    end

movegui('center')


%%

% take minimum aspect ratio across the two fits
aspRatioMin = min(gamma_all,aspRatio);

indGoodFit = find(r_gab>0.1);
indPlot = indGoodFit; %[1:10, 12:16, 18:52];


rsq_use = rsqGabor(indGoodFit)';
figure;
    sgtitle('gabor fits -- looking at aspect ratio (>4 are cells 36 & 39)')
    subplot(3,2,1)
        scatter(gamma_all(indGoodFit),b_all(indF(indGoodFit)),20,rsq_use,'filled'); colormap('sky'); colorbar; hold on
        subtitle('gabor - mean pattern index')
        xlabel('aspect ratio (gamma)')
        ylabel('fit baseline')
        set(gca, 'TickDir', 'out'); axis square
    subplot(3,2,2)
        scatter(gamma_all(indGoodFit),PCI_max(indF(indGoodFit)),20,rsq_use,'filled'); colormap('sky'); colorbar; hold on
        subtitle('gabor - peak pattern index')
        xlabel('aspect ratio (gamma)')
        ylabel('fit peak')
        set(gca, 'TickDir', 'out'); axis square
    subplot(3,2,3)
        scatter(amp_all(indF(indPlot)).*-1,PCI_max(indF(indPlot)),20,gamma_all(indPlot),'filled'); colormap('sky'); hold on
        scatter(amp_all(indF(indGoodFit)).*-1,PCI_max(indF(indGoodFit)),20,gamma_all(indGoodFit),'filled','MarkerEdgeColor','k','linewidth', 0.25); colorbar; hold on
        subtitle('gabor - rf aspect ratio')
        xlabel('modulation amplitude')
        ylabel('fit peak')
        ylim([-5 5])
        xlim([-6 0])
        set(gca, 'TickDir', 'out'); axis square
     subplot(3,2,4)
        scatter(amp_all(indF(indPlot)).*-1,PCI_max(indF(indPlot)),20,area_fwhm(indPlot),'filled'); colormap('sky'); hold on
        scatter(amp_all(indF(indGoodFit)).*-1,PCI_max(indF(indGoodFit)),20,area_fwhm(indGoodFit),'filled','MarkerEdgeColor','k','linewidth', 0.25); colorbar; hold on
        subtitle('gabor - rf size')
        xlabel('modulation amplitude')
        ylabel('fit peak')
        ylim([-5 5])
        xlim([-6 0])
        set(gca, 'TickDir', 'out'); axis square
     movegui('center')
    print(fullfile('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs', ['gabor_AspectRatio.pdf']), '-dpdf','-fillpage')



rsq_use = rsqAC(indGoodFit)';

figure;
    sgtitle('AC fits -- looking at aspect ratio')
    subplot(2,2,1)
        scatter(aspRatio(indGoodFit),PCI_max(indF(indGoodFit)),20,rsq_use,'filled'); colormap('sky'); colorbar; hold on
        subtitle('AC - peak pattern index')
        xlabel('aspect ratio')
        ylabel('fit peak')
        set(gca, 'TickDir', 'out'); axis square; 
    subplot(2,2,2)
        scatter(aspRatio(indGoodFit),amp_all(indF(indGoodFit)),20,rsq_use,'filled'); colormap('sky'); colorbar; hold on
        subtitle('AC - modulation amplitude')
        xlabel('aspect ratio')
        ylabel('modulation amplitude')
        set(gca, 'TickDir', 'out'); axis square; 
    subplot(2,2,3)
        scatter(PCI_max(indF(indGoodFit)),rsqGabor(indGoodFit),20,'filled'); hold on    
        scatter(PCI_max(indF(indGoodFit)),rsqAC(indGoodFit),20,'filled'); hold on
        subtitle('AC - patterny-ness v. rsq')
        ylim([0 1])
        xlabel('fit peak')
        ylabel('rsq, red-AC')
        set(gca, 'TickDir', 'out'); axis square;
    subplot(2,2,4)
    scatter(amp_all(indF(indPlot)).*-1,PCI_max(indF(indPlot)),20,aspRatio(indPlot),'filled'); colormap('sky'); hold on
        scatter(amp_all(indF(indGoodFit)).*-1,PCI_max(indF(indGoodFit)),20,aspRatio(indGoodFit),'filled','MarkerEdgeColor','k','linewidth', 0.25); colorbar; hold on    
        subtitle('amp x peak, aspect ratio')
        ylim([-5 5])
        xlim([-6 0])
        xlabel('modulation amp')
        ylabel('ft peak')
        set(gca, 'TickDir', 'out'); axis square;
 movegui('center')
    print(fullfile('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs', ['activecontour_AspectRatio.pdf']), '-dpdf','-fillpage')


 
 % look at RF size
figure;
    subplot(3,2,1)
        scatter(amp_all(indF(indPlot)).*-1,PCI_max(indF(indPlot)),20,diam(indPlot),'filled'); colormap('sky'); clim(gca, [3 15]);  colorbar; hold on 
        scatter(amp_all(indF(indGoodFit)).*-1,PCI_max(indF(indGoodFit)),20,diam(indGoodFit),'filled','MarkerEdgeColor','k','linewidth', 0.25); colormap('sky'); clim(gca, [3 15]);  colorbar; hold on    
        subtitle('amp x peak, equivdiam')
        ylim([-5 5])
        xlim([-6 0])
        xlabel('modulation amp')
        ylabel('ft peak')
        set(gca, 'TickDir', 'out'); axis square
    subplot(3,2,2)
        scatter(amp_all(indF(indGoodFit)).*-1,PCI_max(indF(indGoodFit)),20,box(indGoodFit),'filled'); colormap('sky'); colorbar; hold on    
        subtitle('amp x peak, boundingbox')
        ylim([-5 5])
        xlim([-6 0])
        xlabel('modulation amp')
        ylabel('ft peak')
        set(gca, 'TickDir', 'out'); axis square
    subplot(3,2,3)
        scatter(amp_all(indF(indPlot)).*-1,PCI_max(indF(indPlot)),20,area(indPlot),'filled'); colormap('sky'); hold on            
        scatter(amp_all(indF(indGoodFit)).*-1,PCI_max(indF(indGoodFit)),20,area(indGoodFit),'filled','MarkerEdgeColor','k','linewidth', 0.25); colormap('sky'); colorbar; hold on    
        subtitle('amp x peak, filledarea')
        ylim([-5 5])
        xlim([-6 0])
        xlabel('modulation amp')
        ylabel('ft peak')
        set(gca, 'TickDir', 'out'); axis square
         movegui('center')
    print(fullfile('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs', ['activecontour_AspectRatio2.pdf']), '-dpdf','-fillpage')




% multiple linear regression for aspect ratio and RF size

    X = [ones(size(amp_all(indF(indPlot)))), amp_all(indF(indPlot)), PCI_max(indF(indPlot))]; % Add a column of ones for the intercept
    [b, bint, r, rint, stats] = regress(aspRatio(indPlot)', X); % Fit model

    stats = regstats(aspRatio(indPlot)', ...
                 [amp_all(indF(indPlot)), PCI_max(indF(indPlot))], ...
                 'linear', ...
                 {'tstat'});
    disp(stats.tstat)
    %    amp pval - 0.35
    %    pci pval - 0.35

    stats = regstats(, [amp_all(indF(indPlot)).*-1, PCI_max(indF(indPlot))], ...
                 'linear', ...
                 {'tstat'});
    disp(stats.tstat)
    stats.tstat.pval
    stats.tstat.beta
    %    amp pval - 0.0121
    %    pci pval - 0.0006






    X = [ones(size(amp_all(indF(indPlot)))), amp_all(indF(indPlot)), PCI_max(indF(indPlot))]; % Add a column of ones for the intercept
    [b, bint, r, rint, stats] = regress(diam(indPlot)', X); % Fit model

    stats = regstats(diam(indPlot)', ...
                 [amp_all(indF(indPlot)), PCI_max(indF(indPlot))], ...
                 'linear', ...
                 {'tstat'});
    disp(stats.tstat)
    %    amp pval - 0.50
    %    pci pval - 0.82

    stats = regstats(area_fwhm(indPlot)', ...
                 [amp_all(indF(indPlot)).*-1, PCI_max(indF(indPlot))], ...
                 'linear', ...
                 {'tstat'});
    disp(stats.tstat)
    stats.tstat.pval
    stats.tstat.beta
    %    amp pval - 0.1068
    %    pci pval - 0.0682




    X = [ones(size(amp_all(indF(indPlot)))), diam(indPlot)', aspRatio(indPlot)']; % Add a column of ones for the intercept
    [b, bint, r, rint, stats] = regress(PCI_max(indF(indPlot)), X); % Fit model



xcells(1,:) = [40 10 11 2 41 24 37 26];
xcells(2,:) = indF(xcells(1,:));
xcells(3,:) = amp_all(xcells(2,:)).*-1;
xcells(4,:) = PCI_max(xcells(2,:));
xcells


xcells(1,:) = [2 10  37 40 24 41 11 26];
xcells(2,:) = indF(xcells(1,:));
xcells(3,:) = amp_all(xcells(2,:)).*-1;
xcells(4,:) = PCI_max(xcells(2,:));
xcells




amp_all(xcells).*-1



colors= (amp_all(xcells).*-1);
figure;
    subplot 221
        scatter((amp_all(xcells).*-1),PCI_max(xcells),20,colors,'filled'); colormap('winter');  hold on    
        subtitle('amp x peak')
        ylim([-5 5])
        xlim([-6 0])
        xlabel('modulation amp')
        ylabel('ft peak')
        set(gca, 'TickDir', 'out'); axis square
    print(fullfile('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\mouse_RFs', ['exampleCells_DeptRetreat2025.pdf']), '-dpdf','-fillpage')



    x(1,:) = (amp_all(indF([41 2 10 24 37 26 11 40])).*-1);
    x(2,:) = PCI_max(indF([41 2 10 24 37 26 11 40]));






    %% trying out new plots


    % DSI_prefdir
    % avg_resp_grat

avg_resp_grat =    squeeze(avg_resp_dir_all(:,:,1,1,1));

% Get OSI pref 
numCells = length(DSI_prefdir);
rowIdx   = (1:numCells)';                         % column vector of row indices
colIdxPref   = DSI_prefdir(:);                        % column vector of preferred dirs
linearInd = sub2ind(size(avg_resp_grat), rowIdx, colIdxPref);
OSI_pref = avg_resp_grat(linearInd);              % gives 869×1


% Compute indices for calculating OSI 
OSI_ind1 = mod(DSI_prefdir + 3 - 1, 12) + 1;   % +3 direction
OSI_ind2 = mod(DSI_prefdir - 3 - 1, 12) + 1;   % -3 direction    

colIdxNull1   = OSI_ind1(:);  
colIdxNull2   = OSI_ind2(:); 
linearInd1 = sub2ind(size(avg_resp_grat), rowIdx, colIdxNull1);
OSI_null1 = avg_resp_grat(linearInd1);              % gives 869×1
linearInd2 = sub2ind(size(avg_resp_grat), rowIdx, colIdxNull2);
OSI_null2 = avg_resp_grat(linearInd2);              % gives 869×1
OSI_null = (OSI_null1+OSI_null2)./2;
OSI_null(find(OSI_null<0)) = 0;
OSI_all = (OSI_pref-OSI_null)./(OSI_pref+OSI_null);

% -1 and +1 shift ensures that it stay in MATLAB’s 1–12 indexing instead of 0–11

figure;
    sgtitle('OSI v patt peak and mod amp')
    subplot 421; 
        scatter(amp_all(indF).*-1,PCI_max(indF),20,OSI_all(indF),'filled'); colormap('sky'); colorbar;     
        xlabel('amp'); 
        ylabel('peak');
        set(gca, 'TickDir', 'out'); axis square
     subplot 422; 
        indU = [1:38,40:52];
        OSI_use = OSI_all(indF(indU));
        scatter(amp_all(indF(indU)).*-1,PCI_max(indF(indU)),20,OSI_use,'filled'); colorbar; hold on            
        xlabel('amp'); 
        ylabel('peak');
        set(gca, 'TickDir', 'out'); axis square
    subplot 423; 
        histogram(OSI_all(indF),30)
        subtitle('osi')
        set(gca, 'TickDir', 'out'); axis square 
    subplot 424; 
        indU = [1:2, 4:38,40:46, 48:52];
        OSI_use = OSI_all(indF(indU));
        scatter(amp_all(indF(indU)).*-1,PCI_max(indF(indU)),20,OSI_use,'filled'); colorbar; hold on            
        xlabel('amp'); 
        ylabel('peak');
        set(gca, 'TickDir', 'out'); axis square   
     subplot 425; 
        scatter(amp_all(indF).*-1,OSI_all(indF),20,'filled'); colorbar; hold on            
        xlabel('amp'); 
        ylabel('OSI');
        set(gca, 'TickDir', 'out'); axis square           
     subplot 426; 
        scatter(PCI_max(indF),OSI_all(indF),20,'filled'); colorbar; hold on            
        xlabel('peak'); 
        ylabel('OSI');
        set(gca, 'TickDir', 'out'); axis square   
    subplot 427; 
        scatter(amp_all(indF).*-1,OSI_all(indF),20,'filled'); colorbar; hold on            
        ylim([0 3])
        xlabel('amp'); 
        ylabel('OSI');
        set(gca, 'TickDir', 'out'); axis square           
     subplot 428; 
        scatter(PCI_max(indF),OSI_all(indF),20,'filled'); colorbar; hold on 
        ylim([0 3])           
        xlabel('peak'); 
        ylabel('OSI');
        set(gca, 'TickDir', 'out'); axis square   


 figure;
    movegui('center')
    sgtitle('OSI v aspect ratio')         
    subplot 221; 
        scatter(OSI_all(indF),aspRatioMin,20,'filled'); hold on 
        % xlim([0 3])           
        xlabel('osi'); 
        ylabel('asp ratio (min)');
        set(gca, 'TickDir', 'out'); axis square 
    subplot 222; 
        scatter(OSI_all(indF(indGoodFit)),aspRatioMin(indGoodFit),20,'filled'); colorbar; hold on 
        xlabel('osi'); 
        ylabel('asp ratio (min)');
        set(gca, 'TickDir', 'out'); axis square;
    subplot 223; 
        scatter(PCI_max(indF),OSI_all(indF),20,aspRatioMin,'filled'); colorbar; hold on 
        % ylim([0 3])           
        xlabel('peak'); 
        ylabel('OSI');
        set(gca, 'TickDir', 'out'); axis square   
     subplot 224; 
        scatter(PCI_max(indF(indGoodFit)),OSI_all(indF(indGoodFit)),20,aspRatioMin(indGoodFit),'filled'); colorbar; hold on 
        % ylim([0 3])           
        xlabel('peak'); 
        ylabel('OSI');
        set(gca, 'TickDir', 'out'); axis square   

  figure;
    movegui('center')
    subplot 421; 
        scatter(amp_all(indF).*-1,PCI_max(indF),20,k1_all(indF),'filled'); colormap('sky'); colorbar;     
        sgtitle('k1 all')
        xlabel('amp'); 
        ylabel('peak');
        set(gca, 'TickDir', 'out'); axis square
    subplot 422; 
        scatter(k1_all(indF),aspRatioMin,20,'filled'); hold on 
        % xlim([0 3])           
        xlabel('osi'); 
        ylabel('asp ratio (min)');
        set(gca, 'TickDir', 'out'); axis square 
    subplot 423; 
        scatter(k1_all(indF(indGoodFit)),aspRatioMin(indGoodFit),20,'filled'); colorbar; hold on 
        xlabel('osi'); 
        ylabel('asp ratio (min)');
        set(gca, 'TickDir', 'out'); axis square;

   
  figure;
    movegui('center')
    subplot 421; 
        scatter(amp_all(indF(indGoodFit)).*-1,PCI_max(indF(indGoodFit)),20,k1_all(indF(indGoodFit)),'filled'); colormap('sky'); colorbar;     
        sgtitle('k1 all')
        xlabel('amp'); 
        ylabel('peak');
        set(gca, 'TickDir', 'out'); axis square
        


