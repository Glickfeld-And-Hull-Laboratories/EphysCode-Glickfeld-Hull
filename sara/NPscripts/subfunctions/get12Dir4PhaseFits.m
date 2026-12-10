function get12Dir4PhaseFits(resp,base, exptStruct, goodUnitStruct, doPlot)
    
    mouse   = exptStruct.mouse;
    date    = exptStruct.date;
    baseDir    = ['\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\' exptStruct.loc];

    doPeakResponse          = 1;
    doBaselineSubtraction   = 1;

    nCells  = size(resp,1);
    nDirs   = size(resp,2);
    nPhas   = size(resp,3);
    nStim   = (nDirs*(nPhas+1));

    nBinsCyc = 50;     % 500 ms per cycle at 10 ms bins
    binWidth = 0.01;   % seconds per bin

    % Max trials across conditions, to preallocate the per-trial peak arrays
    maxTrials = max(cellfun(@(x) size(x,1), resp(:)));
    nT2max    = 2*maxTrials;

    % Initialize output arrays
    avg_resp_dir        = NaN(nCells, nDirs, nPhas, 2, 2); % Last dim: 1 = mean, 2 = SEM
    avg_resp_dir_f1dc   = NaN(nCells, nDirs, nPhas, 2, 2); % f1+dc, never baseline subtracted
    avg_resp_dir_f1     = NaN(nCells, nDirs, nPhas, 2, 2); % f1 only
    avg_resp_dir_dc     = NaN(nCells, nDirs, nPhas, 2, 2); % dc only, never baseline subtracted
    h_resp          = NaN(nCells, nDirs, nPhas, 2);
    p_resp          = NaN(nCells, nDirs, nPhas, 2);
    trialsperstim   = NaN(nDirs, nPhas, 2);

    peak     = nan(nCells, nDirs, nPhas, 2);   % mean dc + f1
    f1_all   = nan(nCells, nDirs, nPhas, 2);
    dc_all   = nan(nCells, nDirs, nPhas, 2);
    peak_trl    = nan(nCells, nDirs, nPhas, 2, nT2max);  % per-trial peak (for error/stats)
    peak_trl_f1 = nan(nCells, nDirs, nPhas, 2, nT2max);
    peak_trl_dc = nan(nCells, nDirs, nPhas, 2, nT2max);

    mean_base_all = nan(nCells,1);  % Initialize for baseline means


% Loop over all conditions
    for ic = 1:nCells
        all_baselines = [];

        for id = 1:nDirs
            for ip = 1:nPhas
                for is = 1:2 % Grating/Plaid
                    nTrials                 = size(resp{ic,id,ip,is}, 1);   % Get current condition's trial count
                    trialsperstim(id,ip,is) = nTrials;  % Store trial count for each stimulus condition into a matrix

                    if nTrials > 0
                        if doPeakResponse
                            nT2 = 2*nTrials;

                            % Split into 2 cycles and stack along the trial dimension
                            % -> (2*nTrials) x 50
                            resp_tmp = resp{ic,id,ip,is};
                            cyc1 = resp_tmp(:,1:nBinsCyc);
                            cyc2 = resp_tmp(:,nBinsCyc+1:2*nBinsCyc);
                            data = cat(1, cyc1, cyc2);

                            % NaN-drop and peak_trl assignment
                            valid = ~any(isnan(data),2);
                            if any(valid)
                                idx  = find(valid);            % positions in the 2*nTrials stack
                                data = data(valid,:) / binWidth;

                                [f1, f1s, dc, dcs] = compf1werr(data);

                                f1_all(ic,id,ip,is) = f1;
                                dc_all(ic,id,ip,is) = real(dc);
                                peak(ic,id,ip,is)   = real(dc) + f1;
                                peak_trl(ic,id,ip,is,idx)    = reshape(real(dcs(:)) + f1s(:), [1 1 1 1 numel(idx)]);
                                peak_trl_f1(ic,id,ip,is,idx) = reshape(f1s(:), [1 1 1 1 numel(idx)]);
                                peak_trl_dc(ic,id,ip,is,idx) = reshape(real(dcs(:)), [1 1 1 1 numel(idx)]);
                            end

                            avg_resp_dir_f1dc(ic,id,ip,is,1) = mean(peak_trl(ic,id,ip,is,1:nT2),5, 'omitnan'); % Average across trial
                            avg_resp_dir_f1dc(ic,id,ip,is,2) = std(peak_trl(ic,id,ip,is,1:nT2),0,5, 'omitnan')/sqrt(nT2); % SEM
                            avg_resp_dir_f1(ic,id,ip,is,1)   = mean(peak_trl_f1(ic,id,ip,is,1:nT2),5, 'omitnan');
                            avg_resp_dir_dc(ic,id,ip,is,1)   = mean(peak_trl_dc(ic,id,ip,is,1:nT2),5, 'omitnan');
                            avg_resp_dir(ic,id,ip,is,:)      = avg_resp_dir_f1dc(ic,id,ip,is,:);   % was _f1dc
                        else
                            % Compute mean and SEM for response period
                            avg_resp_dir(ic,id,ip,is,1) = mean(sum(resp{ic,id,ip,is}, 2)); % Avg response in Hz
                            avg_resp_dir(ic,id,ip,is,2) = std(sum(resp{ic,id,ip,is}, 2)) / sqrt(nTrials); % SEM in Hz
                        end

                        % Convert response and baseline data into spike rates (Hz)
                        if doPeakResponse
                            % per-trial peak (dc + f1, Hz), averaged over the 2 cycles of each trial
                            resp_cell_trials = mean(cat(2, squeeze(peak_trl(ic,id,ip,is,1:nTrials)), squeeze(peak_trl(ic,id,ip,is,nTrials+1:nT2))), 2, 'omitnan');
                            % -> nTrials x 1
                        else
                            resp_cell_trials = sum(resp{ic,id,ip,is}, 2) * 1;  % Responses in Hz
                        end
                        base_cell_trials = sum(base{ic,id,ip,is}, 2) * 5; % Baselines in Hz

                        % Collect baseline spike rates for this condition
                        % and append to all other conditions
                        all_baselines    = [all_baselines; base_cell_trials];

                        % Perform t-test between response and baseline
                        if is == 1
                            [h_resp(ic,id,ip,is), p_resp(ic,id,ip,is)] = ttest(resp_cell_trials, base_cell_trials, 'tail', 'both', 'alpha', (0.05 / nDirs));
                        end
                    else
                        % Assign NaNs when no trials exist
                        avg_resp_dir(ic,id,ip,is,:)      = NaN;
                        avg_resp_dir_f1dc(ic,id,ip,is,:) = NaN;
                        avg_resp_dir_f1(ic,id,ip,is,:)   = NaN;
                        avg_resp_dir_dc(ic,id,ip,is,:)   = NaN;
                        h_resp(ic,id,ip,is)         = NaN;
                        p_resp(ic,id,ip,is)         = NaN;
                    end
                end
            end
        end

        % Compute mean baseline across all conditions for this cell
        if ~isempty(all_baselines)
            mean_base_all(ic) = mean(all_baselines);
        end

        % Subtract from avg_resp_dir for this cell across all conditions
        % (avg_resp_dir_f1dc is left untouched)
        if doBaselineSubtraction 
            avg_resp_dir(ic,:,:,:,1) = avg_resp_dir(ic,:,:,:,1) - mean_base_all(ic);
        end
    end


    % Phase-swapped plaid surrogate: avg_resp_dir_phaseSwap
    % Gratings (is=1): copied unchanged from avg_resp_dir (phase 1 only).
    % Plaids   (is=2): trials of each original phase, in presentation order, are
    %                  dealt round-robin into nPhas disjoint groups (start group
    %                  shifted by one per original phase). New phase k = group k
    %                  from every original phase, pooled as RAW waveforms.
    %                  F1/DC are then taken on the pooled trial-average.
    avg_resp_dir_phaseSwap = NaN(nCells, nDirs, nPhas, 2, 2);   % 1=mean, 2=SEM
    
    % Gratings: identical to the original (already baseline subtracted)
    avg_resp_dir_phaseSwap(:,:,1,1,:) = avg_resp_dir(:,:,1,1,:);
    
    is = 2;   % plaids
    for ic = 1:nCells
        for id = 1:nDirs
            pooledRaw = cell(1, nPhas);   % pooledRaw{k} = nTrials_k x (2*nBinsCyc) raw spike counts
    
            for ip = 1:nPhas
                resp_tmp = resp{ic,id,ip,is};
                n = size(resp_tmp, 1);
                if n == 0, continue; end
    
                % Group label from the ORIGINAL trial position, rotated by original phase
                grp = mod((0:n-1)' + (ip-1), nPhas) + 1;
    
                for k = 1:nPhas
                    pooledRaw{k} = [pooledRaw{k}; resp_tmp(grp == k, :)];
                end
            end
    
            for k = 1:nPhas
                if isempty(pooledRaw{k}), continue; end
    
                % Split into 2 cycles and stack, same as the main analysis
                cyc1 = pooledRaw{k}(:, 1:nBinsCyc);
                cyc2 = pooledRaw{k}(:, nBinsCyc+1:2*nBinsCyc);
                data = cat(1, cyc1, cyc2);
    
                valid = ~any(isnan(data), 2);
                if ~any(valid), continue; end
                data = data(valid,:) / binWidth;
    
                % F1/DC of the trial-averaged waveform (swap happens BEFORE this)
                [f1, f1s, dc, dcs] = compf1werr(data);
    
                avg_resp_dir_phaseSwap(ic,id,k,is,1) = real(dc) + f1;
    
                % SEM from per-cycle values (projected onto the pooled mean phase)
                nValid = size(data,1);
                if nValid > 1
                    peak_swap = real(dcs(:)) + f1s(:);
                    avg_resp_dir_phaseSwap(ic,id,k,is,2) = std(peak_swap) / sqrt(nValid);
                end
            end
        end
    
        % Baseline subtraction for the plaid means only (gratings already done above)
        if doBaselineSubtraction
            avg_resp_dir_phaseSwap(ic,:,:,2,1) = avg_resp_dir_phaseSwap(ic,:,:,2,1) - mean_base_all(ic);
        end
    end

    % Find cells significantly responsive to gratings
    resp_ind_dir = find(sum(h_resp(:,:,1,1), 2)); 
    
    % Do all fits at once
    [DSIstruct, ZpZcStruct, plaid_corr, gratingFitStruct, ZpZcPWdist, phaseModStruct] = bigFits(avg_resp_dir);
        
    % Get direction selectivity
        DSI         = DSIstruct.DSI;
        DSI_ind     = DSIstruct.DS_ind;
        gDSI        = DSIstruct.gDSI;
        DSI_maxInd  = DSIstruct.prefDir;

    % Get direction tuning curve fit
        dir_b_hat_all       = gratingFitStruct.b;
        k1_hat_all          = gratingFitStruct.k1;
        R1_hat_all          = gratingFitStruct.R1;
        R2_hat_all          = gratingFitStruct.R2;
        u1_hat_all          = gratingFitStruct.u1;
        u2_hat_all          = gratingFitStruct.u2;
        dir_sse_all         = gratingFitStruct.sse;
        dir_R_square_all    = gratingFitStruct.Rsq;
        dir_yfit_all        = gratingFitStruct.yfit;

    % Get partial correlations
        Zp = ZpZcStruct.Zp;
        Zc = ZpZcStruct.Zc;
        Rp = ZpZcStruct.Rp;
        Rc = ZpZcStruct.Rc;

    % Get PCI fit, get amplitude and baseline
        PCI             = phaseModStruct.PCI;
        yfit_all        = phaseModStruct.yfit;
        amp_hat_all     = phaseModStruct.amp;
        b_hat_all       = phaseModStruct.b;
        sse_all         = phaseModStruct.sse;
        R_square_all    = phaseModStruct.rsq;
    

    save(fullfile(baseDir, 'Analysis\Neuropixel', date, [mouse '_' date '_fitsSG.mat']), 'avg_resp_dir_f1dc', 'avg_resp_dir_f1', 'avg_resp_dir_dc', 'avg_resp_dir_phaseSwap', 'f1_all', 'dc_all', 'resp_ind_dir','nCells','nTrials','nDirs','avg_resp_dir','DSI', 'gDSI', 'plaid_corr','Rp','Rc','Zp','Zc','ZpZcPWdist','yfit_all','amp_hat_all','b_hat_all','sse_all','R_square_all','dir_yfit_all','k1_hat_all','dir_sse_all','dir_R_square_all');
    %save(fullfile(baseDir, 'Analysis\Neuropixel', [date], [date '_' mouse '_respData.mat']), 'resp', 'base', 'avg_resp_dir'); % ,'p_anova_dir','p_anova_plaid'
    save(fullfile(baseDir, 'Analysis\Neuropixel', date, [date '_' mouse '_stimData.mat']), 'resp_cell_trials', 'base_cell_trials', 'trialsperstim','DSI_ind', 'DSI_maxInd', 'resp_ind_dir'); %'p_dir

%% set inclusion criteria
resp_ind = intersect(resp_ind_dir,find(DSI>0.5));
%resp_ind = intersect(resp_ind_dir,find(DSI>0.5));

ind = ZpZcStruct.PDSind_byphase;

%%
[avg_resp_grat, avg_resp_plaid, sem_resp_grat, sem_resp_plaid] = getAlignedGratPlaidTuning(avg_resp_dir);

if doPlot == 1
%%
figure; 
movegui('center')
for i = 1:4
    subplot(4,4,i)
    scatter(Zc(i,resp_ind), Zp(i,resp_ind),'.')
    hold on
    scatter(Zc(i,intersect(ind{1},resp_ind)),Zp(i,intersect(ind{1},resp_ind)),'.');
    xlabel('Zc')
    ylabel('Zp')
    ylim([-4 8])
    xlim([-4 8])
    hold on
    if i==1; title('pattern cells at 0'); end
    plotZcZpBorders; axis square
end
for i = 1:4
    subplot(4,4,i+4)
    scatter(Zc(i,resp_ind), Zp(i,resp_ind),'.')
    hold on
    scatter(Zc(i,intersect(ind{2},resp_ind)),Zp(i,intersect(ind{2},resp_ind)),'.');
    xlabel('Zc')
    ylabel('Zp')
    ylim([-4 8])
    xlim([-4 8])
    hold on
    if i==1; title('pattern cells at 90'); end
    plotZcZpBorders; axis square
end
for i = 1:4
    subplot(4,4,i+8)
    scatter(Zc(i,resp_ind), Zp(i,resp_ind),'.')
    hold on
    scatter(Zc(i,intersect(ind{3},resp_ind)),Zp(i,intersect(ind{3},resp_ind)),'.');
    xlabel('Zc')
    ylabel('Zp')
    ylim([-4 8])
    xlim([-4 8])
    hold on
    if i==1; title('pattern cells at 180'); end
    plotZcZpBorders; axis square
end
for i = 1:4
    subplot(4,4,i+12)
    scatter(Zc(i,resp_ind), Zp(i,resp_ind),'.')
    hold on
    scatter(Zc(i,intersect(ind{4},resp_ind)),Zp(i,intersect(ind{4},resp_ind)),'.');
    xlabel('Zc')
    ylabel('Zp')
    ylim([-4 8])
    xlim([-4 8])
    hold on
    if i==1; title('pattern cells at 270'); end
    plotZcZpBorders; axis square
end
sgtitle('Pattern direction selective cells at four phases')
print(fullfile(['\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\' date], [mouse '_' date '_ZpZcPopulation.pdf']),'-dpdf', '-fillpage') 


%% Plot pattern index modulation by cell


PCI = (Zp-Zc);

%fit sinusoid
phase = [0 90 180 270];
phase_range = 0:1:359;
figure;
start=1;
n=1;
for iCell = 1:nCells
    ic=iCell;
    subplot(5,4,start)
        scatter(phase,PCI(:,ic),8,'filled');
        hold on
        [b_hat_all(ic,1), amp_hat_all(ic,1), per_hat_all(ic,1),pha_hat_all(ic,1),sse_all(ic,1),R_square_all(ic,1)] = sinefit_PCI(deg2rad(phase),PCI(:,ic));
        yfit_all(ic,:,1) = b_hat_all(ic,1)+amp_hat_all(ic,1).*(sin(2*pi*deg2rad(phase_range)./per_hat_all(ic,1) + 2.*pi/pha_hat_all(ic,1)));
        plot(phase_range, yfit_all(ic,:,1),'k:');
        subtitle(['cell ' num2str(ic) ', Rsq ' num2str(R_square_all(ic),'%.2f'), ', SSE ' num2str(sse_all(ic),'%.2f')])
        ylabel('Zp-Zc'); xlabel('Mask phase'); ylim([-7 7])
        xlim([0 360]); xticks([0 180 360]); axis square
    start = start+1;
    if start >20
        sgtitle([mouse '_' date ' PCI modulation across mask phase by cell'])
        print(fullfile(['\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\' date], [mouse '_' date '_PCImodulation_' num2str(n) '.pdf']),'-dpdf', '-fillpage')       
        figure;
        movegui('center')
        start = 1;
        n = n+1;
    end
    if iCell == nCells
        sgtitle([mouse '_' date ' PCI modulation across mask phase by cell'])
        print(fullfile(['\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\' date], [mouse '_' date '_PCImodulation_' num2str(n) '.pdf']),'-dpdf', '-fillpage')  
    end        
end
close all


%% Plot polar plots by cell

figure;
start   = 1;
n       = 1;
x       = [-150:30:180];
x_rad   = deg2rad(x);

for iCell = 1:nCells
    ic = iCell;
    subplot(5,4,start)
        for im = 1:nPhas
            polarplot([x_rad x_rad(1)], [avg_resp_plaid(ic,:,im) avg_resp_plaid(ic,1,im)])
            hold on
        end
        polarplot([x_rad x_rad(1)], [avg_resp_grat(ic,:) avg_resp_grat(ic,1)],'k', 'LineWidth',2) 
        if ismember(ic, resp_ind)
            subtitle(['cell ' num2str(ic) ', ' num2str(-2000 + goodUnitStruct(iCell).depth)], ...
                     'FontWeight','bold')
        else
            subtitle(['cell ' num2str(ic) ', ' num2str(-2000 + goodUnitStruct(iCell).depth)])
        end
    start = start+1;    
    if start>20
        sgtitle([mouse ' ' date ' - Polar plots'])
        print(fullfile(['\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\' date], [mouse '_' date '_PolarPlots_' num2str(n) '.pdf']), '-dpdf','-fillpage')
        figure;
        movegui('center')
        start = 1;
        n = n+1;
    end
    if iCell == nCells
        sgtitle([mouse ' ' date ' - Polar plots'])
        print(fullfile(['\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\' date], [mouse '_' date '_PolarPlots_' num2str(n) '.pdf']), '-dpdf','-fillpage')
    end
end     
close all

%% Plot Zp Zc classifications by cell

figure;
start = 1;
n = 1;

for iCell = 1:nCells
    ic = iCell;
    subplot(5,4,start)
        for im = 1:nPhas
            scatter(Zc(im,ic), Zp(im,ic),8,'filled')
            hold on
        end
        ylabel('Zp'); ylim([-4 8]);
        xlabel('Zc'); xlim([-4 8]);
        if ic ==1; legend('0 deg','90 deg','180 deg', '270 deg'); end;
        subtitle(['cell ' num2str(ic) ', ' num2str(-2000+goodUnitStruct(ic).depth)])
        plotZcZpBorders; axis square
    start = start+1;    
    if start>20
        sgtitle([mouse '_' date ' - Zp Zc by cell'])
        print(fullfile(['\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\' date], [mouse '_' date '_ZcZpByCell_' num2str(n) '.pdf']), '-dpdf','-fillpage')
        figure;
        movegui('center')
        start = 1;
        n = n+1;
    end
    if iCell == nCells
        sgtitle([mouse '_' date ' - Zp Zc by cell'])
        print(fullfile(['\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\sara\Analysis\Neuropixel\' date], [mouse '_' date '_ZcZpByCell_' num2str(n) '.pdf']), '-dpdf','-fillpage')
    end        
end
close all




%% 
% 
% stop
% 
% colors = getColors;
% 
% figure;
% n=1;
% x=[-150:30:180];
%     for iCell = [150 151 152]
%         subplot(6,4,n)
%             plot(x, avg_resp_grat(iCell,:),'k') 
%             shadedErrorBar(x,avg_resp_grat(iCell,:),sem_resp_grat(iCell,:))
%             xlabel('grating direction')
%             ylabel('hz')
%             subtitle(['cell ' num2str(iCell)])
%         subplot(6,4,n+1)
%             for im = 1:4
%                 plot(x, avg_resp_plaid(iCell,:,im),'Color',colors(im,:)); hold on
%                 shadedErrorBar(x,avg_resp_plaid(iCell,:,im),sem_resp_plaid(iCell,:,im),'lineProps', {'Color', colors(im,:)})
%                 xlabel('plaid direction')
%                 ylabel('hz')
%                 subtitle(['cell ' num2str(iCell)])
%             end
%         n=n+2;
%     end
%     movegui('center')
%     sgtitle([num2str(mouse) ' ' num2str(date) ' expt' num2str(iexp)])
%     % print(fullfile(base, ['Figures/Lab_meeting/240905_joint/directiontuningplots.pdf']),'-dpdf', '-fillpage') 
% 


end

end



