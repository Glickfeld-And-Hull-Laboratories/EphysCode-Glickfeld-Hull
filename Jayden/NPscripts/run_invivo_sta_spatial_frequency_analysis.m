%% RUN_FINAL_RF_SF_RESPONSE_ANALYSIS
% Analyze the available final fitted-RF population for spatial frequency,
% Zp-Zc mean/modulation, and plaid responses at two preferred directions.

close all; clearvars; clc;

%% Paths and settings
analysisDir = ['\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_Staff\home\' ...
    'sara\Analysis\Neuropixel\CrossOri\randDirFourPhase'];
summaryFile = fullfile(analysisDir,'CrossOri_randDirFourPhase_summary.mat');
finalRFFile = fullfile(analysisDir,'mouse_RFs','final_RFindices.mat');

outputRoot = fullfile(fileparts(mfilename('fullpath')),'lgn_results');
outputDir = fullfile(outputRoot,['final_rf_sf_response_' datestr(now,'yyyymmdd_HHMMSS')]);
if ~exist(outputDir,'dir'), mkdir(outputDir); end

minimumDSI = 0;
requireDirectionResponse = true;
exportEveryCellPDF = false; % true: export the ranked multipage cell report

xgrid = ((1:52)-26.5)*2;
ygrid = ((1:29)-15)*2;
directionDeg = 0:30:330;
phaseDeg = [0 90 180 270];
fftPad = 4;
stimulusSF = 0.05;

%% Load data
assert(isfile(summaryFile),'Cannot find summary file: %s',summaryFile);
assert(isfile(finalRFFile),'Cannot find final RF file: %s',finalRFFile);
summary = load(summaryFile);
finalRF = load(finalRFFile);

requiredSummary = {'cells_sigRFbyTime_On_all','cells_sigRFbyTime_Off_all', ...
    'bestTimePoint_all','layer_all','resp_ind_dir_all','DSI_all', ...
    'avg_resp_dir_all','Zp_all','Zc_all'};
for k = 1:numel(requiredSummary)
    assert(isfield(summary,requiredSummary{k}),'Missing summary variable: %s',requiredSummary{k});
end
assert(isfield(finalRF,'cellsIdx'),'Missing finalRF.cellsIdx.');
assert(isfield(finalRF,'cellsIdx_final'),'Missing finalRF.cellsIdx_final.');
assert(isfield(finalRF,'dog_fits_Uncropped'),'Missing finalRF.dog_fits_Uncropped.');

%% Select the available final fitted-RF population
nAllCells = size(summary.Zp_all,2);
finalRFCellIDs = finalRF.cellsIdx_final(:);

rfMaskEvidence = sum(summary.cells_sigRFbyTime_On_all,2) + ...
    sum(summary.cells_sigRFbyTime_Off_all,2);
idxPixelRF = find(rfMaskEvidence > 0);
idxContrastRF = find(summary.bestTimePoint_all(:,2) > 1);
idxCortex = find(~isnan(summary.layer_all(:)));

directionValue = summary.resp_ind_dir_all;
if (islogical(directionValue) || all(ismember(unique(directionValue(:)),[0 1]))) && ...
        numel(directionValue) == nAllCells
    idxDirection = find(directionValue(:) ~= 0);
else
    idxDirection = directionValue(:);
end

idxPhysiology = intersect(idxPixelRF,idxContrastRF);
idxPhysiology = intersect(idxPhysiology,idxCortex);
if requireDirectionResponse
    idxPhysiology = intersect(idxPhysiology,idxDirection);
end

dsiVector = summary.DSI_all(:);
idxPhysiology = idxPhysiology(isfinite(dsiVector(idxPhysiology)) & ...
    dsiVector(idxPhysiology) >= minimumDSI);

% Physiology is evaluated across the full summary, then restricted to the
% final accepted RF population.
cellIDsBeforeZ = intersect(finalRFCellIDs,idxPhysiology,'stable');

% Pattern/component correlations are not defined for every RF cell. The
% original analysis population requires finite Zp and Zc at all four
% plaid phases because both Z mean and Z modulation need the full curve.
finiteZ = all(isfinite(summary.Zp_all),1) & all(isfinite(summary.Zc_all),1);
cellIDs = cellIDsBeforeZ(finiteZ(cellIDsBeforeZ));

fprintf('All summary cells passing physiology: %d\n',numel(idxPhysiology));
fprintf('Final fitted-RF cells: %d\n',numel(finalRFCellIDs));
fprintf('RF/physiology intersection: %d\n',numel(cellIDsBeforeZ));
fprintf('Cells with finite Zp and Zc at all phases: %d\n',numel(cellIDs));
fprintf('Cells entering analysis: %d\n',numel(cellIDs));

%% Match selected cells to fitted DoG maps
allFitCellIDs = finalRF.cellsIdx(:);
allDogRFs = finalRF.dog_fits_Uncropped;
assert(size(allDogRFs,3)==numel(allFitCellIDs), ...
    'The number of DoG maps does not match cellsIdx.');
[hasDogFit,dogMapIndices] = ismember(cellIDs,allFitCellIDs);
assert(all(hasDogFit),'Some selected cells are missing fitted DoG maps.');
dogRFs = allDogRFs(:,:,dogMapIndices);
nCells = numel(cellIDs);

%% Allocate measurements
fftPreferredSF = nan(nCells,1);
recordedPDPreferredSF = nan(nCells,1);
fftPeakStripeOrientation = nan(nCells,1);
measuredPreferredDirection = nan(nCells,1);
measuredPreferredStripeOrientation = nan(nCells,1);
fftPreferredDirection = nan(nCells,1);
orientationDifference = nan(nCells,1);

meanDeltaZ = nan(nCells,1);
deltaZHarmonicAmplitude = nan(nCells,1);
deltaZFullRange = nan(nCells,1);

meanPlaidResponseMeasuredPD = nan(nCells,1);
meanPlaidResponseFFTPD = nan(nCells,1);
plaidResponseRangeMeasuredPD = nan(nCells,1);
plaidResponseRangeFFTPD = nan(nCells,1);

gratingTuning = nan(nCells,numel(directionDeg));
fftGratingTuning = nan(nCells,numel(directionDeg));
plaidMeasuredPDCurves = nan(nCells,numel(phaseDeg));
plaidFFTPDCurves = nan(nCells,numel(phaseDeg));
deltaZCurves = nan(nCells,numel(phaseDeg));

%% Analyze cells
for row = 1:nCells
    cellID = cellIDs(row);
    RF = dogRFs(:,:,row);
    if any(~isfinite(RF(:))) || range(RF(:))<=eps, continue; end

    [preferredSF,stripeOrientation,fftDirectionCurve] = estimateFFTPreference( ...
        RF,xgrid,ygrid,fftPad,directionDeg,stimulusSF);
    fftPreferredSF(row) = preferredSF;
    fftPeakStripeOrientation(row) = stripeOrientation;
    fftGratingTuning(row,:) = fftDirectionCurve;

    measuredGrating = squeeze(summary.avg_resp_dir_all(cellID,:,1,1,1));
    measuredGrating = measuredGrating(:)';
    if numel(measuredGrating)~=numel(directionDeg) || ...
            any(~isfinite(measuredGrating)) || range(measuredGrating)<=eps
        continue
    end
    gratingTuning(row,:) = measuredGrating;
    [~,measuredPDIndex] = max(measuredGrating);
    measuredPreferredDirection(row) = directionDeg(measuredPDIndex);
    % SF preference with the direction fixed to recorded grating PD.
    [sfMagnitude,sfX,sfY,sfAxis] = fftSFProfile(RF,xgrid,ygrid,fftPad);
    pdAmplitude=interp2(sfX,sfY,flipud(sfMagnitude), ...
        sfAxis*cosd(measuredPreferredDirection(row)), ...
        sfAxis*sind(measuredPreferredDirection(row)),'linear',NaN);
    [~,pdPeakIndex]=max(pdAmplitude,[],'omitnan');
    recordedPDPreferredSF(row)=sfAxis(pdPeakIndex);
    measuredPreferredStripeOrientation(row) = mod(measuredPreferredDirection(row)+90,180);
    orientationDifference(row) = orientationDistance( ...
        fftPeakStripeOrientation(row),measuredPreferredStripeOrientation(row));

    % The FFT identifies an orientation axis. Resolve its two opposite
    % motion directions using the larger measured grating-F0 response.
    fftAxisDirection = mod(fftPeakStripeOrientation(row)-90,180);
    firstFFTIndex = nearestDirectionIndex(directionDeg,fftAxisDirection);
    oppositeFFTDirection = mod(directionDeg(firstFFTIndex)+180,360);
    secondFFTIndex = nearestDirectionIndex(directionDeg,oppositeFFTDirection);
    if measuredGrating(firstFFTIndex)>=measuredGrating(secondFFTIndex)
        fftPDIndex = firstFFTIndex;
    else
        fftPDIndex = secondFFTIndex;
    end
    fftPreferredDirection(row) = directionDeg(fftPDIndex);

    plaidTuning = squeeze(summary.avg_resp_dir_all(cellID,:,:,2,1));
    if size(plaidTuning,1)~=numel(directionDeg), plaidTuning=plaidTuning'; end
    if ~isequal(size(plaidTuning),[numel(directionDeg),numel(phaseDeg)]), continue; end

    measuredPDCurve = plaidTuning(measuredPDIndex,:);
    fftPDCurve = plaidTuning(fftPDIndex,:);
    plaidMeasuredPDCurves(row,:) = measuredPDCurve;
    plaidFFTPDCurves(row,:) = fftPDCurve;

    meanPlaidResponseMeasuredPD(row) = mean(measuredPDCurve,'omitnan');
    meanPlaidResponseFFTPD(row) = mean(fftPDCurve,'omitnan');
    plaidResponseRangeMeasuredPD(row) = max(measuredPDCurve,[],'omitnan') - ...
        min(measuredPDCurve,[],'omitnan');
    plaidResponseRangeFFTPD(row) = max(fftPDCurve,[],'omitnan') - ...
        min(fftPDCurve,[],'omitnan');

    deltaZ = summary.Zp_all(:,cellID)'-summary.Zc_all(:,cellID)';
    deltaZCurves(row,:) = deltaZ;
    meanDeltaZ(row) = mean(deltaZ,'omitnan');
    deltaZHarmonicAmplitude(row) = firstHarmonicAmplitude(deltaZ,phaseDeg);
    deltaZFullRange(row) = max(deltaZ,[],'omitnan')-min(deltaZ,[],'omitnan');
end

%% Complete cases and saved data
valid = isfinite(fftPreferredSF) & isfinite(fftPeakStripeOrientation) & ...
    isfinite(measuredPreferredDirection) & isfinite(fftPreferredDirection) & ...
    isfinite(orientationDifference) & isfinite(meanDeltaZ) & ...
    isfinite(deltaZHarmonicAmplitude) & isfinite(deltaZFullRange) & ...
    isfinite(meanPlaidResponseMeasuredPD) & isfinite(meanPlaidResponseFFTPD) & ...
    isfinite(plaidResponseRangeMeasuredPD) & isfinite(plaidResponseRangeFFTPD);
fprintf('Complete analysis cases: %d/%d\n',sum(valid),nCells);

% Orientation agreement is circular modulo 180 degrees.
orientationToleranceDeg = 15;
orientationDifference = abs(mod(fftPeakStripeOrientation - ...
    measuredPreferredStripeOrientation + 90,180)-90);
orientationMatched = isfinite(orientationDifference) & ...
    orientationDifference <= orientationToleranceDeg;
fprintf('Orientation difference <= 15 deg: %d; > 15 deg: %d\n', ...
    sum(orientationMatched(valid)),sum(~orientationMatched(valid)));

resultTable = table(cellIDs,valid,dsiVector(cellIDs),fftPreferredSF, ...
    fftPeakStripeOrientation,measuredPreferredDirection, ...
    measuredPreferredStripeOrientation,fftPreferredDirection,orientationDifference, ...
    meanDeltaZ,deltaZHarmonicAmplitude,deltaZFullRange, ...
    meanPlaidResponseMeasuredPD,meanPlaidResponseFFTPD, ...
    plaidResponseRangeMeasuredPD,plaidResponseRangeFFTPD, ...
    'VariableNames',{'cellID','valid','DSI','fftPreferredSFcpd', ...
    'fftPeakStripeOrientationDeg','measuredGratingPreferredDirectionDeg', ...
    'measuredGratingStripeOrientationDeg','fftDerivedPreferredDirectionDeg', ...
    'fftGratingOrientationDifferenceDeg','meanZpMinusZc', ...
    'ZpMinusZcHarmonicAmplitude','ZpMinusZcFullRange', ...
    'meanPlaidResponseMeasuredPD','meanPlaidResponseFFTPD', ...
    'plaidResponseRangeMeasuredPD','plaidResponseRangeFFTPD'});

resultTable.orientationMatchedWithin15Deg=orientationMatched;
resultTable.recordedPDPreferredSFcpd=recordedPDPreferredSF;
writetable(resultTable,fullfile(outputDir,'final_rf_cell_metrics.csv'));
save(fullfile(outputDir,'final_rf_results.mat'),'resultTable','dogRFs', ...
    'gratingTuning','fftGratingTuning','plaidMeasuredPDCurves', ...
    'plaidFFTPDCurves','deltaZCurves','xgrid','ygrid','directionDeg','phaseDeg','-v7.3');

%% Figure 1: preferred SF versus Z mean and modulation
figure('Color','w','Position',[30 70 1800 520]);
tiledlayout(1,3,'TileSpacing','compact','Padding','compact');
correlationScatter(fftPreferredSF(valid),meanDeltaZ(valid), ...
    'FFT preferred SF (cycles/degree)','Mean Z_p-Z_c across phase',true,orientationMatched(valid));
correlationScatter(fftPreferredSF(valid),deltaZHarmonicAmplitude(valid), ...
    'FFT preferred SF (cycles/degree)','Z_p-Z_c harmonic amplitude',true,orientationMatched(valid));
correlationScatter(fftPreferredSF(valid),deltaZFullRange(valid), ...
    'FFT preferred SF (cycles/degree)','Z_p-Z_c full phase range',true,orientationMatched(valid));
sgtitle(sprintf('Preferred SF versus Z mean and modulation (N = %d)',sum(valid)));
saveFigureSet(gcf,outputDir,'01_preferred_SF_vs_Z_mean_and_modulation');

%% SF preference along the recorded PD versus Z mean and modulation
pdSFValid=valid & isfinite(recordedPDPreferredSF);
figure('Color','w','Position',[30 70 1800 520]);
tiledlayout(1,3,'TileSpacing','compact','Padding','compact');
correlationScatter(recordedPDPreferredSF(pdSFValid),meanDeltaZ(pdSFValid), ...
    'DoG-FFT preferred SF along recorded PD (cpd)', ...
    'Mean Z_p-Z_c across phase',true,orientationMatched(pdSFValid));
correlationScatter(recordedPDPreferredSF(pdSFValid),deltaZHarmonicAmplitude(pdSFValid), ...
    'DoG-FFT preferred SF along recorded PD (cpd)', ...
    'Z_p-Z_c harmonic amplitude',true,orientationMatched(pdSFValid));
correlationScatter(recordedPDPreferredSF(pdSFValid),deltaZFullRange(pdSFValid), ...
    'DoG-FFT preferred SF along recorded PD (cpd)', ...
    'Z_p-Z_c full phase range',true,orientationMatched(pdSFValid));
sgtitle(sprintf('SF preference along recorded PD versus Z (N = %d)',sum(pdSFValid)));
saveFigureSet(gcf,outputDir,'01b_recorded_PD_preferred_SF_vs_Z');

%% Figure 2: FFT versus measured grating orientation
figure('Color','w','Position',[100 100 760 650]);
scatter(measuredPreferredStripeOrientation(valid),fftPeakStripeOrientation(valid), ...
    50,orientationColors(orientationMatched(valid)),'filled'); hold on
addOrientationLegend;
plot([0 180],[0 180],'k--','LineWidth',1.5); axis square
xlim([0 180]); ylim([0 180]); xticks(0:45:180); yticks(0:45:180);
xlabel('Measured grating peak stripe orientation (deg)');
ylabel('FFT peak stripe orientation at preferred SF (deg)');
title(sprintf('Median absolute difference = %.1f deg', ...
    median(orientationDifference(valid),'omitnan')));
saveFigureSet(gcf,outputDir,'02_fft_vs_measured_grating_orientation');

%% Figure 3: orientation mismatch versus Z
figure('Color','w','Position',[80 100 1250 520]);
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
correlationScatter(orientationDifference(valid),meanDeltaZ(valid), ...
    'FFT-grating orientation difference (deg)','Mean Z_p-Z_c',false,orientationMatched(valid));
correlationScatter(orientationDifference(valid),deltaZHarmonicAmplitude(valid), ...
    'FFT-grating orientation difference (deg)','Z_p-Z_c harmonic amplitude',false,orientationMatched(valid));
sgtitle(sprintf('Orientation disagreement versus Z measurements (N = %d)',sum(valid)));
saveFigureSet(gcf,outputDir,'03_orientation_difference_vs_Z');

%% Figure 4: mean response across phase at two preferred directions
figure('Color','w','Position',[40 40 1650 850]);
tiledlayout(2,2,'TileSpacing','compact','Padding','compact');
correlationScatter(meanPlaidResponseMeasuredPD(valid),meanDeltaZ(valid), ...
    'Mean plaid F0 at measured grating PD','Mean Z_p-Z_c',false,orientationMatched(valid));
correlationScatter(meanPlaidResponseMeasuredPD(valid),deltaZHarmonicAmplitude(valid), ...
    'Mean plaid F0 at measured grating PD','Z_p-Z_c harmonic amplitude',false,orientationMatched(valid));
correlationScatter(meanPlaidResponseFFTPD(valid),meanDeltaZ(valid), ...
    'Mean plaid F0 at FFT-derived PD','Mean Z_p-Z_c',false,orientationMatched(valid));
correlationScatter(meanPlaidResponseFFTPD(valid),deltaZHarmonicAmplitude(valid), ...
    'Mean plaid F0 at FFT-derived PD','Z_p-Z_c harmonic amplitude',false,orientationMatched(valid));
sgtitle(sprintf('Mean plaid response at two preferred directions (N = %d)',sum(valid)));
saveFigureSet(gcf,outputDir,'04_mean_response_at_two_preferred_directions');

%% Figure 5: response range at two preferred directions
figure('Color','w','Position',[40 40 1650 850]);
tiledlayout(2,2,'TileSpacing','compact','Padding','compact');
correlationScatter(plaidResponseRangeMeasuredPD(valid),meanDeltaZ(valid), ...
    'Plaid F0 phase range at measured grating PD','Mean Z_p-Z_c',false,orientationMatched(valid));
correlationScatter(plaidResponseRangeMeasuredPD(valid),deltaZHarmonicAmplitude(valid), ...
    'Plaid F0 phase range at measured grating PD','Z_p-Z_c harmonic amplitude',false,orientationMatched(valid));
correlationScatter(plaidResponseRangeFFTPD(valid),meanDeltaZ(valid), ...
    'Plaid F0 phase range at FFT-derived PD','Mean Z_p-Z_c',false,orientationMatched(valid));
correlationScatter(plaidResponseRangeFFTPD(valid),deltaZHarmonicAmplitude(valid), ...
    'Plaid F0 phase range at FFT-derived PD','Z_p-Z_c harmonic amplitude',false,orientationMatched(valid));
sgtitle(sprintf('Plaid response range at two preferred directions (N = %d)',sum(valid)));
saveFigureSet(gcf,outputDir,'05_response_range_at_two_preferred_directions');

%% Figure 6: compare direction definitions directly
figure('Color','w','Position',[60 80 1250 520]);
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
nexttile; scatter(meanPlaidResponseMeasuredPD(valid),meanPlaidResponseFFTPD(valid), ...
    45,orientationColors(orientationMatched(valid)),'filled','MarkerFaceAlpha',.7); hold on
addOrientationLegend;
addIdentityLine(meanPlaidResponseMeasuredPD(valid),meanPlaidResponseFFTPD(valid));
xlabel('Mean response at measured grating PD'); ylabel('Mean response at FFT-derived PD');
axis square; grid on; box off
title(correlationTitle(meanPlaidResponseMeasuredPD(valid),meanPlaidResponseFFTPD(valid)));
nexttile; scatter(plaidResponseRangeMeasuredPD(valid),plaidResponseRangeFFTPD(valid), ...
    45,orientationColors(orientationMatched(valid)),'filled','MarkerFaceAlpha',.7); hold on
addOrientationLegend;
addIdentityLine(plaidResponseRangeMeasuredPD(valid),plaidResponseRangeFFTPD(valid));
xlabel('Response range at measured grating PD'); ylabel('Response range at FFT-derived PD');
axis square; grid on; box off
title(correlationTitle(plaidResponseRangeMeasuredPD(valid),plaidResponseRangeFFTPD(valid)));
sgtitle('Effect of preferred-direction definition');
saveFigureSet(gcf,outputDir,'06_measured_PD_vs_FFT_PD');

%% Three example cells: measured grating tuning versus FFT tuning
validRows = find(valid);
[~,order] = sort(fftPreferredSF(validRows));
positions = unique(max(1,min(numel(order),round([.1 .5 .9]*numel(order)))));
for exampleIndex = 1:numel(positions)
    row = validRows(order(positions(exampleIndex)));
    measuredNorm = minMaxNormalize(gratingTuning(row,:));
    fftNorm = minMaxNormalize(fftGratingTuning(row,:));
    figure('Color','w','Position',[80 80 1450 760]);
    tiledlayout(2,3,'TileSpacing','compact','Padding','compact');
    nexttile; imagesc(xgrid,ygrid,dogRFs(:,:,row)); axis image xy; colorbar
    xlabel('Azimuth (deg)'); ylabel('Elevation (deg)'); title('Fitted signed DoG RF');
    nexttile([1 2]); plot(directionDeg,measuredNorm,'ko-','LineWidth',2, ...
        'DisplayName','Measured grating F0'); hold on
    plot(directionDeg,fftNorm,'rs--','LineWidth',2,'DisplayName','DoG FFT at 0.05 cpd');
    xlim([0 330]); xticks(0:60:300); ylim([0 1.05]); grid on
    xlabel('Motion direction (deg)'); ylabel('Min-max normalized response');
    legend('Location','best'); title('Measured grating response versus FFT prediction');
    nexttile; plot(phaseDeg,plaidMeasuredPDCurves(row,:),'ko-','LineWidth',2);
    xlabel('Plaid phase (deg)'); ylabel('F0'); title('Plaid response at measured PD');
    nexttile; plot(phaseDeg,plaidFFTPDCurves(row,:),'ko-','LineWidth',2);
    xlabel('Plaid phase (deg)'); ylabel('F0'); title('Plaid response at FFT-derived PD');
    nexttile; plot(phaseDeg,deltaZCurves(row,:),'ko-','LineWidth',2); yline(meanDeltaZ(row),'k--');
    xlabel('Plaid phase (deg)'); ylabel('Z_p-Z_c'); title('Z mean and modulation');
    sgtitle(sprintf('Cell %d: preferred SF %.3f cpd',cellIDs(row),fftPreferredSF(row)));
    saveFigureSet(gcf,outputDir,sprintf('07_example_%d_cell_%d',exampleIndex,cellIDs(row)));
end

%% Multipage PDF: spatial input, known grating, FFT, and SF energy
diagnosticPDF = fullfile(outputDir,'08_all_cells_DoG_FFT_and_SF_reference.pdf');
rankedRows = find(isfinite(fftPreferredSF));
[~,sfOrder] = sort(fftPreferredSF(rankedRows));
rankedRows = rankedRows(sfOrder);
writetable(resultTable(rankedRows,:),fullfile(outputDir,'SF_ranked_cells.csv'));
if exportEveryCellPDF
for rankIndex = 1:numel(rankedRows)
    row = rankedRows(rankIndex);
    makeCellSFDiagnostic(dogRFs(:,:,row),cellIDs(row),xgrid,ygrid,fftPad, ...
        fftPreferredSF(row),fftPeakStripeOrientation(row),stimulusSF,rankIndex,numel(rankedRows), ...
        directionDeg,gratingTuning(row,:),fftGratingTuning(row,:));
    annotation(gcf,'textbox',[.01 .001 .98 .025],'String', ...
        sprintf('Orientation difference %.1f deg; within +/-15 deg = %d', ...
        orientationDifference(row),orientationMatched(row)), ...
        'EdgeColor','none','HorizontalAlignment','center');
    exportgraphics(gcf,diagnosticPDF,'ContentType','vector','Append',isfile(diagnosticPDF));
    close(gcf)
end
end

fprintf('Finished. Results saved to:\n%s\n',outputDir);

%% Local functions
function [preferredSF,stripeOrientation,directionCurve] = estimateFFTPreference( ...
        RF,xgrid,ygrid,pad,directionDeg,stimulusSF)
ny=numel(ygrid); nx=numel(xgrid); my=ny*pad; mx=nx*pad;
P=zeros(my,mx); r0=floor((my-ny)/2)+1; c0=floor((mx-nx)/2)+1;
P(r0:r0+ny-1,c0:c0+nx-1)=RF;
mag=abs(fftshift(fft2(P)));
dx=mean(diff(xgrid)); dy=mean(diff(ygrid));
fx=(-floor(mx/2):ceil(mx/2)-1)/(mx*dx);
fy=(-floor(my/2):ceil(my/2)-1)/(my*dy);
[FX,FY]=meshgrid(fx,fy); FY=-FY;
SF=hypot(FX,FY);
search=mag;
% Search every sampled spatial frequency. Exclude only the zero-frequency
% DC bin, which is not a spatial-frequency preference.
search(SF==0)=-Inf;
[~,idx]=max(search(:)); preferredSF=SF(idx);
theta=0:179;
ring=interp2(FX,FY,mag,preferredSF*cosd(theta),preferredSF*sind(theta),'linear',0);
[~,peak]=max(ring); stripeOrientation=mod(theta(peak)+90,180);
directionCurve=interp2(FX,FY,mag,stimulusSF*cosd(directionDeg), ...
    stimulusSF*sind(directionDeg),'linear',0);
end

function index=nearestDirectionIndex(directionDeg,targetDeg)
[~,index]=min(abs(mod(directionDeg-targetDeg+180,360)-180));
end

function difference=orientationDistance(firstDeg,secondDeg)
difference=abs(mod(firstDeg-secondDeg+90,180)-90);
end

function amplitude=firstHarmonicAmplitude(response,phaseDeg)
response=response(:); phaseDeg=phaseDeg(:);
keep=isfinite(response)&isfinite(phaseDeg);
if sum(keep)<3, amplitude=NaN; return; end
X=[ones(sum(keep),1),cosd(phaseDeg(keep)),sind(phaseDeg(keep))];
b=X\response(keep); amplitude=hypot(b(2),b(3));
end

function correlationScatter(x,y,xLabelText,yLabelText,useLogX,orientationMatched)
nexttile; keep=isfinite(x)&isfinite(y);
scatter(x(keep),y(keep),42,orientationColors(orientationMatched(keep)), ...
    'filled','MarkerFaceAlpha',.7); grid on; box off
hold on; addOrientationLegend;
if useLogX, set(gca,'XScale','log'); end
xlabel(xLabelText); ylabel(yLabelText);
title({['All: ' correlationTitle(x(keep),y(keep))], ...
    ['Within 15 deg: ' correlationTitle(x(keep & orientationMatched),y(keep & orientationMatched))]});
end

function colors=orientationColors(flag)
palette=[.1 .45 .8; .9 .35 .1];
colors=palette(double(~flag(:))+1,:);
end

function addOrientationLegend
h1=plot(NaN,NaN,'o','Color',[.1 .45 .8],'MarkerFaceColor',[.1 .45 .8]);
h2=plot(NaN,NaN,'o','Color',[.9 .35 .1],'MarkerFaceColor',[.9 .35 .1]);
legend([h1 h2],{'Orientation difference <= 15 deg','Orientation difference > 15 deg'},'Location','best');
end

function textOut=correlationTitle(x,y)
keep=isfinite(x)&isfinite(y);
if sum(keep)<3, textOut='Insufficient data'; return; end
[r,p]=corr(x(keep),y(keep),'Rows','complete');
textOut=sprintf('r = %.2f, p = %.3g, n = %d',r,p,sum(keep));
end

function addIdentityLine(x,y)
keep=isfinite(x)&isfinite(y); if ~any(keep), return; end
lo=min([x(keep);y(keep)]); hi=max([x(keep);y(keep)]);
plot([lo hi],[lo hi],'k--','LineWidth',1.5); xlim([lo hi]); ylim([lo hi]);
end

function normalized=minMaxNormalize(values)
normalized=(values-min(values,[],'omitnan'))/max(range(values),eps);
end

function makeCellSFDiagnostic(RF,cellID,xgrid,ygrid,pad,preferredSF, ...
        stripeOrientation,stimulusSF,rankIndex,totalRanks, ...
        directionDeg,measuredGrating,fftGrating)
[magnitude,fx,fy,sfSamples] = fftSFProfile(RF,xgrid,ygrid,pad);

figure('Color','w','Position',[30 30 1500 950]);
tiledlayout(2,3,'TileSpacing','compact','Padding','compact');

nexttile
imagesc(xgrid,ygrid,RF); axis image xy; colorbar
maxAbs=max(abs(RF(:))); if maxAbs>0, caxis([-maxAbs maxAbs]); end
colormap(gca,redblueMap(256));
xlabel('Azimuth (deg)'); ylabel('Elevation (deg)');
title('Input: fitted signed DoG STA');

nexttile([1 2])
plot(directionDeg,minMaxNormalize(measuredGrating),'ko-', ...
    'LineWidth',2,'DisplayName','Measured grating F0'); hold on
plot(directionDeg,minMaxNormalize(fftGrating),'rs--', ...
    'LineWidth',2,'DisplayName',sprintf('DoG FFT at %.3f cpd',stimulusSF));
fftAtPreferredSF=interp2(fx,fy,flipud(magnitude), ...
    preferredSF*cosd(directionDeg),preferredSF*sind(directionDeg),'linear',0);
plot(directionDeg,minMaxNormalize(fftAtPreferredSF),'^-', ...
    'Color',[0 .5 .2],'LineWidth',2, ...
    'DisplayName',sprintf('DoG FFT at preferred SF %.4f cpd',preferredSF));
xlim([0 330]); xticks(0:60:300); ylim([0 1.05]); grid on
xlabel('Motion direction (deg)'); ylabel('Min-max normalized response');
title(sprintf('Cell %d: measured grating response versus FFT prediction',cellID));
legend('Location','best');

nexttile
imagesc(fx,fy,log1p(flipud(magnitude))); axis image xy; colorbar
colormap(gca,turbo(256)); hold on
t=linspace(0,2*pi,361);
plot(preferredSF*cos(t),preferredSF*sin(t),'w-','LineWidth',2, ...
    'DisplayName',sprintf('Preferred %.4f cpd',preferredSF));
plot(stimulusSF*cos(t),stimulusSF*sin(t),'w--','LineWidth',2, ...
    'DisplayName',sprintf('Stimulus %.3f cpd',stimulusSF));
xlabel('f_x (cycles/degree)'); ylabel('f_y (cycles/degree)');
title('log(1 + |2-D FFT|)'); legend('Location','best','TextColor','k');

nexttile([1 2])
fftAxis=mod(stripeOrientation-90,180);
recordedPD=NaN;
if all(isfinite(measuredGrating)) && range(measuredGrating)>eps
    [~,pdIndex]=max(measuredGrating);
    recordedPD=directionDeg(pdIndex);
end
axisAngles=[fftAxis recordedPD];
axisAmplitude=nan(2,numel(sfSamples));
for axisIndex=1:2
    if ~isfinite(axisAngles(axisIndex)), continue; end
    axisAmplitude(axisIndex,:)=interp2(fx,fy,flipud(magnitude), ...
        sfSamples*cosd(axisAngles(axisIndex)), ...
        sfSamples*sind(axisAngles(axisIndex)),'linear',NaN);
end
sharedMaximum=max(axisAmplitude(:),[],'omitnan');
axisAmplitude=axisAmplitude/max(sharedMaximum,eps);
curveColors=[0 .5 .2; .65 .15 .65];
axisLabels={'FFT-derived axis','Recorded grating PD'};
hold on
for axisIndex=1:2
    plot(sfSamples,axisAmplitude(axisIndex,:),'-','Color',curveColors(axisIndex,:), ...
        'LineWidth',2.5,'DisplayName',sprintf('%s (%.0f deg)', ...
        axisLabels{axisIndex},axisAngles(axisIndex)));
    if ~any(isfinite(axisAmplitude(axisIndex,:))), continue; end
    [peakAmplitude,peakIndex]=max(axisAmplitude(axisIndex,:),[],'omitnan');
    axisPeakSF=sfSamples(peakIndex);
    plot(axisPeakSF,peakAmplitude,'o','Color',curveColors(axisIndex,:), ...
        'MarkerFaceColor',curveColors(axisIndex,:),'HandleVisibility','off');
    xline(axisPeakSF,':','Color',curveColors(axisIndex,:),'LineWidth',1.5, ...
        'DisplayName',sprintf('%s peak: %.4f cpd',axisLabels{axisIndex},axisPeakSF));
end
xline(stimulusSF,'b--','LineWidth',2, ...
    'DisplayName',sprintf('Stimulus %.3f cpd',stimulusSF));
xlim([min(sfSamples) max(sfSamples)]); ylim([0 1.05]); grid on
xlabel('Spatial frequency (cycles/degree)');
ylabel('Fourier amplitude (shared normalization)');
title('SF tuning along two fixed direction axes');
legend('Location','best','FontSize',9);

sgtitle(sprintf('Rank %d/%d | Cell %d | Preferred SF %.4f cpd | Stimulus %.3f cpd', ...
    rankIndex,totalRanks,cellID,preferredSF,stimulusSF),'FontWeight','bold', ...
    'FontSize',14);
end

function [magnitude,fx,fy,sfSamples,peakEnergy]=fftSFProfile(RF,xgrid,ygrid,pad)
ny=numel(ygrid); nx=numel(xgrid); my=ny*pad; mx=nx*pad;
P=zeros(my,mx); r0=floor((my-ny)/2)+1; c0=floor((mx-nx)/2)+1;
P(r0:r0+ny-1,c0:c0+nx-1)=RF;
magnitude=abs(fftshift(fft2(P)));
dx=mean(diff(xgrid)); dy=mean(diff(ygrid));
fx=(-floor(mx/2):ceil(mx/2)-1)/(mx*dx);
fy=(-floor(my/2):ceil(my/2)-1)/(my*dy);
positiveSteps=[abs(diff(fx)) abs(diff(fy))];
minimumPositive=min(positiveSteps(positiveSteps>0));
maximumRadius=max(hypot(fx([1 end])',fy([1 end])) ,[],'all');
sfSamples=linspace(minimumPositive,maximumRadius,400);
theta=0:179;
peakEnergy=zeros(size(sfSamples));
for k=1:numel(sfSamples)
    values=interp2(fx,fy,flipud(magnitude), ...
        sfSamples(k)*cosd(theta),sfSamples(k)*sind(theta),'linear',NaN);
    peakEnergy(k)=max(values,[],'omitnan');
    if ~isfinite(peakEnergy(k)), peakEnergy(k)=0; end
end
end

function map=redblueMap(n)
if nargin<1, n=256; end
half=floor(n/2);
blue=[linspace(0,1,half)' linspace(0,1,half)' ones(half,1)];
red=[ones(n-half,1) linspace(1,0,n-half)' linspace(1,0,n-half)'];
map=[blue;red];
end

function saveFigureSet(fig,outputDir,name)
set(fig,'Color','w');
exportgraphics(fig,fullfile(outputDir,[name '.png']),'Resolution',300);
exportgraphics(fig,fullfile(outputDir,[name '.pdf']),'ContentType','vector');
savefig(fig,fullfile(outputDir,[name '.fig']));
end
