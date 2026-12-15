close all; clearvars; clc;

%% debug mode one cell test
debugMode = false;
debugCell = 1080;   % check indRFint
%rng(0,'twister');   % randomness fully reproducible

%% Load data 
% load file with data concatenated across experiments

analysisDir=('\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_Staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase');
load([analysisDir '\CrossOri_randDirFourPhase_summary.mat'])

% totalCells = totCells;   % cell number

fprintf('Loaded %d cells.\n', totalCells);

%%
vars = whos('-file', fullfile(analysisDir, ...
    'CrossOri_randDirFourPhase_summary.mat'));

for i = 1:numel(vars)
    fprintf('%-35s %s\n', vars(i).name, mat2str(vars(i).size));
end

%% Decide what index of cells you're going to use

indCortex   = find(layer_all>-1300);
ind_sigRF   = sum(cells_sigRFbyTime_On_all,2)+sum(cells_sigRFbyTime_Off_all,2);
listnc      = 1:size(cells_sigRFbyTime_On_all,1);
indRF_pix   = listnc(ind_sigRF>0)';
indRF_con   = find(bestTimePoint_all(:,2)>1);

indRF_pix   = intersect(indRF_pix,indCortex);
indRF_con   = intersect(indRF_con,indCortex);
indRFint    = unique([indRF_pix; indRF_con]);
idxInt      = intersect(indRF_pix, indRF_con);  % both mask and contrast method

idxMask     = setdiff(indRF_pix, indRF_con); % mask method only
idxCon      = setdiff(indRF_con,indRF_pix); % contrast method only

ind         = intersect(resp_ind_dir_all, find(DSI_all>.0));
ind_DS      = intersect(idxInt,ind); % visually responsive and direction-selective
% Use visually responsive cells with reliable RFs.
cellsSelected = intersect(idxInt, ind);

if debugMode
    assert(ismember(debugCell, cellsSelected), ...
        'debugCell is not in cellsSelected.');
    cellsSelected = debugCell;
end

cellIDs = cellsSelected(:);

fprintf('Selected %d cells for fitting.\n', numel(cellIDs));

%%

rfvisresp = intersect(resp_ind_dir_all, idxInt);
figure; 
    histogram(DSI_all(rfvisresp),100)

 xxx = find(DSI_all(rfvisresp)<.3);




%% Calculate time point of STA
% The first dimension of bestTimePoint_all is the one computed by the local contrast method

cellsToRun = unique(cellIDs(:))';

% Calculate best it by taking max zscore 
for ic = cellsToRun
    for it = 2:4
        avgImgZscore(it,:,:) = squeeze(avgImgZscore_all(ic,it,:,:));     % Grab avg zscore STA images for time points 0.04 0.07 and 0.1
    end 
    [m, it_best]            = max(sum(sum(abs(avgImgZscore(:,:,:)),2),3),[],1);      % which of the three has the max cumulative zscore?
    bestTimePoint_all(ic,3) = it_best;
    bestTimePoint_all(ic,4) = m;
end

% Calculate best it by taking zscore threshold mask and taking highest cumulative CI value
for ic = cellsToRun
    for it = 2:4
        pixMask             = imgaussfilt(abs(squeeze(avgImgZscoreThresh_all(ic,it,:,:))),3);
        conMap              = squeeze(localConMap_map_all(ic, it, :,:));
        maskMap             = pixMask.*conMap;
        maskMap_sum(ic,it)  = mean(maskMap(:));
    end
    [m, it_best]            = max(maskMap_sum(ic,:),[],2);
    bestTimePoint_all(ic,5) = it_best;
    bestTimePoint_all(ic,6) = m;   
end


%% Find center of RF and crop
%% Crop STA around RF center

sideLength = 29;
nSelected = numel(cellIDs);

rotateSTA = false; % change this
rotationK = 1;   % 1 = 90 deg CCW, -1 = 90 deg CW

STA_cropped = nan(sideLength, sideLength, nSelected);

for k = 1:nSelected

    ic = cellIDs(k);

    fprintf('k = %d maps to original cell index ic = %d\n', k, ic);

    avgImgZscore = squeeze(avgImgZscore_all(ic, :, :, :));
    bestTP = bestTimePoint_all(ic, 1);

    data = squeeze(avgImgZscore(bestTP, :, :));
    data = medfilt2(imgaussfilt(data, 1));

    [el, az] = getRFcenter(data);

    STA_crop = cropRFtoCenter(az, el, data, sideLength);

    if rotateSTA
        STA_crop = rot90(STA_crop, rotationK);
    end

    STA_cropped(:, :, k) = STA_crop;
end

%% ============================================================
% Export RF machine-learning dataset for PyTorch
% Each row = one selected cell from cellIDs
% ============================================================

outFile = "RF_ML_dataset.mat";

%% -----------------------------
% Basic checks
%% -----------------------------

assert(exist("avgImgZscore_all", "var") == 1, "Missing avgImgZscore_all");
assert(exist("bestTimePoint_all", "var") == 1, "Missing bestTimePoint_all");
assert(exist("avg_resp_dir_all", "var") == 1, "Missing avg_resp_dir_all");
assert(exist("F1F0_all", "var") == 1, "Missing F1F0_all");
assert(exist("DSI_prefdir", "var") == 1, "Missing DSI_prefdir");
assert(exist("cellIDs", "var") == 1, "Missing cellIDs");

fittedCellIDs = cellIDs(:);
nCells = numel(fittedCellIDs);

nStimDir = size(avg_resp_dir_all, 2);
nOri = nStimDir / 2;

assert(mod(nStimDir, 2) == 0, "nStimDir must be even.");

STA_images = nan(nCells, sideLength, sideLength);
DSI = nan(nCells, 1);
OSI = nan(nCells, 1);
F1F0 = nan(nCells, 1);
dataOriDeg = nan(nCells, 1);
dataPrefDirDeg = nan(nCells, 1);
prefDirInd_all = nan(nCells, 1);
prefOriInd_all = nan(nCells, 1);
respDir_all_selected = nan(nCells, nStimDir);
respOri_all_selected = nan(nCells, nOri);
bestTP_selected = nan(nCells, 1);
prefFR = nan(nCells,1);

%% -----------------------------
% Direction/orientation angles
%% -----------------------------

dirAnglesDeg = linspace(0, 360, nStimDir + 1);
dirAnglesDeg(end) = [];

oriAnglesDeg = dirAnglesDeg(1:nOri);

%% -----------------------------
% Preferred-direction F1/F0
%% -----------------------------

pref_F1F0_all = nan(size(F1F0_all, 1), 1);

for iCell = 1:size(F1F0_all, 1)

    if iCell <= numel(DSI_prefdir) && ...
            isfinite(DSI_prefdir(iCell)) && ...
            DSI_prefdir(iCell) >= 1 && ...
            DSI_prefdir(iCell) <= size(F1F0_all, 2)

        pref_F1F0_all(iCell) = F1F0_all(iCell, DSI_prefdir(iCell));

    end
end

%% -----------------------------
% Loop through selected cells
%% -----------------------------

for ii = 1:nCells

    iCell = fittedCellIDs(ii);

    fprintf("Exporting ii = %d / %d, original cell = %d\n", ...
        ii, nCells, iCell);

    %% -----------------------------
    % Extract and crop STA
    %% -----------------------------

    avgImgZscore = squeeze(avgImgZscore_all(iCell, :, :, :));

    bestTP = bestTimePoint_all(iCell, 1);

    if ~isfinite(bestTP) || bestTP < 1
        bestTP = bestTimePoint_all(iCell, 3);
    end

    bestTP = round(bestTP);
    bestTP = max(1, min(bestTP, size(avgImgZscore, 1)));

    bestTP_selected(ii) = bestTP;

    data = squeeze(avgImgZscore(bestTP, :, :));
    data = medfilt2(imgaussfilt(data, 1));

    [el, az] = getRFcenter(data);

    STA_crop = cropRFtoCenter(az, el, data, sideLength);

    if exist("rotateSTA", "var") && rotateSTA
        if ~exist("rotationK", "var")
            rotationK = 1;
        end
        STA_crop = rot90(STA_crop, rotationK);
    end

    STA_images(ii, :, :) = STA_crop;

    %% -----------------------------
    % Direction response
    %% -----------------------------

    resp = squeeze(avg_resp_dir_all(iCell, :, 1, 1, 1));
    resp = resp(:)';

    resp(resp < 0) = 0;

    respDir_all_selected(ii, :) = resp;

    %% -----------------------------
    % DSI
    %% -----------------------------

    [RprefDir, prefDirInd] = max(resp);

    nullInd = prefDirInd + nOri;
    if nullInd > nStimDir
        nullInd = nullInd - nStimDir;
    end

    Rnull = resp(nullInd);

    if RprefDir + Rnull > 0
        DSI(ii) = (RprefDir - Rnull) / (RprefDir + Rnull);
    end

    prefDirInd_all(ii) = prefDirInd;
    dataPrefDirDeg(ii) = dirAnglesDeg(prefDirInd);

    %% -----------------------------
    % OSI
    %% -----------------------------

    oriResp = (resp(1:nOri) + resp(nOri + 1:end)) / 2;

    respOri_all_selected(ii, :) = oriResp;

    [RprefOri, prefOriInd] = max(oriResp);

    orthInd = prefOriInd + nStimDir / 4;
    if orthInd > nOri
        orthInd = orthInd - nOri;
    end

    Rorth = oriResp(orthInd);

    if RprefOri + Rorth > 0
        OSI(ii) = (RprefOri - Rorth) / (RprefOri + Rorth);
    end

    prefOriInd_all(ii) = prefOriInd;
    dataOriDeg(ii) = oriAnglesDeg(prefOriInd);

    %% -----------------------------
    % Preferred-direction F1/F0
    %% -----------------------------

    F1F0(ii) = pref_F1F0_all(iCell);
    prefFR(ii) = max(oriResp);

end

%% -----------------------------
% Save ML dataset
%% -----------------------------

save(outFile, ...
    "STA_images", ...            % [N x H x W]
    "fittedCellIDs", ...         % original cell indices
    "dataOriDeg", ...            % preferred orientation, 0180
    "dataPrefDirDeg", ...        % preferred direction, 0360
    "DSI", ...
    "OSI", ...
    "F1F0", ...
    "prefFR",...
    "respDir_all_selected", ...
    "respOri_all_selected", ...
    "prefDirInd_all", ...
    "prefOriInd_all", ...
    "bestTP_selected", ...
    "dirAnglesDeg", ...
    "oriAnglesDeg", ...
    "sideLength", ...
    "-v7.3");

fprintf("\nSaved PyTorch RF dataset to %s\n", outFile);
fprintf("STA_images size: [%d x %d x %d]\n", ...
    size(STA_images,1), size(STA_images,2), size(STA_images,3));
fprintf("Number of cells exported: %d\n", nCells);
%%

%% ============================================================
% Export best-time-point STAs
% 30 cells per page
%% ============================================================

%% ============================================================
% One page per cell: all STA time points
%% ============================================================

% cellsToPlot = cellsSelected(:);   % original cell IDs
% timePointsToShow = 1:size(avgImgZscore_all, 2);
% 
% outPdf = fullfile(outDir, 'STA_all_timepoints_one_cell_per_page.pdf');
% 
% if exist(outPdf, 'file')
%     delete(outPdf);
% end
% 
% for iCell = 1:numel(cellsToPlot)
% 
%     ic = cellsToPlot(iCell);
%     nTP = numel(timePointsToShow);
% 
%     allSTA = squeeze(avgImgZscore_all(ic, timePointsToShow, :, :));
%     clim = max(abs(allSTA(:)), [], 'omitnan');
% 
%     if ~isfinite(clim) || clim == 0
%         clim = 1;
%     end
% 
%     fig = figure('Color', 'w', ...
%         'Position', [100 100 220*nTP 300]);
% 
%     tiledlayout(1, nTP, ...
%         'TileSpacing', 'compact', ...
%         'Padding', 'compact');
% 
%     for j = 1:nTP
% 
%         it = timePointsToShow(j);
% 
%         STA = squeeze(avgImgZscore_all(ic, it, :, :));
%         STA = medfilt2(imgaussfilt(STA, 1));
% 
%         nexttile;
%         imagesc(STA, [-clim clim]);
%         axis image off;
%         colormap gray;
% 
%         if it == bestTimePoint_all(ic, 1)
%             title(sprintf('t%d best', it), ...
%                 'FontSize', 10, ...
%                 'FontWeight', 'bold');
%         else
%             title(sprintf('t%d', it), ...
%                 'FontSize', 10);
%         end
%     end
% 
%     sgtitle(sprintf('Cell %d STA across time points', ic), ...
%         'FontWeight', 'bold');
% 
%     exportgraphics(fig, outPdf, ...
%         'Append', true, ...
%         'ContentType', 'image');
% 
%     close(fig);
% 
%     fprintf('Saved cell %d / %d: cellID %d\n', ...
%         iCell, numel(cellsToPlot), ic);
% end
% 
% fprintf('\nSaved PDF: %s\n', outPdf);
%% Run Gabor fit
options.visualize = 0;
options.parallel  = 1;
options.shape     = 'elliptical';
options.runs      = 48;
% options.getAllFits = false;

% copy format from the first example
modelRegistry = [
    % 
    % struct( ...
    %     'name','Circular DoG', ...
    %     'type','standard', ...
    %     'fitFcn', @(STA) fitDoG2D(STA), ...
    %     'k',6)
    % 
    % struct( ...
    %     'name','Elliptical DoG', ...
    %     'type','standard', ...
    %     'fitFcn', @(STA) fitEllipticalDoG2D(STA,[],'unnormalized',20), ...
    %     'k',8)
    % 
    struct( ...
        'name','Noncon DoG', ...
        'type','standard', ...
        'fitFcn', @(STA) fitNonConcentricEllipticalDoG(STA,'unnormalized',20), ...
        'k',10)
    % 
    % struct( ...
    %     'name','Custom Gabor', ...
    %     'type','standard', ...
    %     'fitFcn', @(STA) fitEllipGabor_fit_full(STA), ...
    %     'k',9)
    % 
    struct( ...
        'name','Gabor', ...
        'type','sg', ...
        'fitFcn', @(STA) fit2dGabor_JM(STA,options), ...
        'k',10)
    % struct( ...
    %     'name','DoG x cos alpha', ...
    %     'type','standard', ...
    %     'fitFcn', @(STA) fitNoncDoGCosineRF_sigmaXY(STA), ...
    %     'k',13)

    % struct( ...
    %     'name','DoG x cos tau', ...
    %     'type','standard', ...
    %     'fitFcn', @(STA) fitNoncDoGCosineRF_tau(STA), ...
    %      'k',11)
     % struct( ...
     %    'name','DoG x cos', ...
     %    'type','standard', ...
     %    'fitFcn', @(STA) fitNoncDoGCosineRF_tau(STA), ...
     %    'k',11)

    % struct('name','GGabor', ...
    %        'type','standard', ...
    %        'fitFcn', @(STA) fitConcentricDifferenceOfGaborsRF(STA,'unnormalized',50), ...
    %        'k',13)
];

% results = refitCellsNoSurroundAndExportPDF( ...
%     STA_cropped, ...
%     'refit_comparison.pdf', ...
%     1.0, ...
%     1.0, ...
%     'unnormalized', ...
%     20);
%% Global STA contrast scale

allPeak = nan(nSelected, 1);

for k = 1:nSelected
    sta = STA_cropped(:, :, k);
    allPeak(k) = max(abs(sta(:)));
end

globalClim = prctile(allPeak, 95);
%%
%% Run model fit

omitCells = [114, 634, 879, 1508, 1558, 1849];

fitIdx = 1:nSelected;

results = runRFModelComparison( ...
    fitIdx, ...
    cellIDs, ...
    STA_cropped, ...
    modelRegistry, ...
    omitCells, ...
    'pdf', ...
    'test_all_fit.pdf');

%%
modelNames = {results.modelRegistry.name};
nModels = numel(modelNames);

R2mat = nan(numel(results.cellIDs), nModels);

for m = 1:nModels
    R2mat(:, m) = results.R2{m};
end

R2table = array2table(R2mat, ...
    'VariableNames', matlab.lang.makeValidName(modelNames));

R2table.cellID = results.cellIDs;
R2table = movevars(R2table, 'cellID', 'Before', 1);

disp(R2table)


%% ========================================================================
% PAPER-STYLE STA FOURIER ANALYSIS
%
% Method:
%   1. Take 2D FT amplitude spectrum of best-time-point STA
%   2. Use one half of the symmetric spectrum
%   3. Fit that half with a rotated 2D Gaussian
%   4. Sweep a semicircle through the FITTED Gaussian at the
%      experimental grating SF
%   5. Obtain predicted orientation tuning
%   6. Calculate vector OSI and peak OSI
%   7. Compare predicted OSI with:
%         - measured grating OSI
%         - measured Zc
%         - measured Zp
%
% Requires from current wrapper:
%   STA_cropped
%   cellIDs
%   avg_resp_dir_all
%   getZpZcStruct.m
%
% Requires Optimization Toolbox:
%   lsqcurvefit
% ========================================================================


%% ========================================================================
% 1. SETTINGS
% ========================================================================

SF = 0.05;                  % experimental grating SF, cycles/degree
degPerPixel = 2;            % STA spatial scale

thetaStep = 1;              % dense semicircle sampling, deg
thetaOri = (0:thetaStep:179)';

nSelected = numel(cellIDs);

fprintf('\n============================================================\n');
fprintf('Paper-style Gaussian-fit Fourier analysis\n');
fprintf('============================================================\n');
fprintf('Cells = %d\n',nSelected);
fprintf('Stimulus SF = %.3f cycles/deg\n',SF);


%% ========================================================================
% 2. STORAGE
% ========================================================================

FTgauss_tuning = nan(nSelected,numel(thetaOri));

FTgauss_vectorOSI = nan(nSelected,1);
FTgauss_peakOSI   = nan(nSelected,1);

FTgauss_prefOri = nan(nSelected,1);

FTgauss_fitR2 = nan(nSelected,1);

% Gaussian parameters
% [A Aoff x0 y0 sigmaU sigmaV phi]
FTgauss_params = nan(nSelected,7);


%% ========================================================================
% 3. LOOP THROUGH CELLS
% ========================================================================

for k = 1:nSelected

    STA = double(STA_cropped(:,:,k));

    if all(~isfinite(STA(:)))
        continue
    end

    STA(~isfinite(STA)) = 0;


    %% --------------------------------------------------------------------
    % Remove DC
    % ---------------------------------------------------------------------

    STA = STA - mean(STA(:));


    %% ====================================================================
    % 3A. 2D FOURIER AMPLITUDE SPECTRUM
    % =====================================================================

    F = fftshift(fft2(STA));

    % PAPER USES AMPLITUDE SPECTRUM, NOT POWER
    Amp = abs(F);


    [nY,nX] = size(Amp);


    %% --------------------------------------------------------------------
    % Frequency coordinates in cycles / degree
    % ---------------------------------------------------------------------

    fx = (-floor(nX/2):ceil(nX/2)-1) ...
        ./ (nX * degPerPixel);

    fy = (-floor(nY/2):ceil(nY/2)-1) ...
        ./ (nY * degPerPixel);

    [FX,FY] = meshgrid(fx,fy);

    freqRadius = sqrt(FX.^2 + FY.^2);


    %% --------------------------------------------------------------------
    % Remove exact DC point
    % ---------------------------------------------------------------------

    Amp(freqRadius == 0) = 0;


    %% ====================================================================
    % 3B. FIND DOMINANT FOURIER LOBE
    %
    % Spectrum is symmetric about origin.
    % We find one dominant lobe and define the "half spectrum"
    % as the half-plane containing that lobe.
    % =====================================================================

    [~,peakLinearInd] = max(Amp(:));

    peakFx = FX(peakLinearInd);
    peakFy = FY(peakLinearInd);


    % Vector from origin toward dominant lobe
    peakNorm = hypot(peakFx,peakFy);

    if peakNorm == 0
        continue
    end


    % Half-plane containing dominant lobe
    halfPlane = ...
        FX .* peakFx + ...
        FY .* peakFy >= 0;


    % Exclude DC
    halfPlane = ...
        halfPlane & ...
        freqRadius > 0;


    %% ====================================================================
    % 3C. PREPARE DATA FOR 2D GAUSSIAN FIT
    % =====================================================================

    xFit = FX(halfPlane);
    yFit = FY(halfPlane);

    zFit = Amp(halfPlane);


    good = ...
        isfinite(xFit) & ...
        isfinite(yFit) & ...
        isfinite(zFit);

    xFit = xFit(good);
    yFit = yFit(good);
    zFit = zFit(good);


    if numel(zFit) < 20
        continue
    end


    % Normalize amplitude for numerical stability
    zScale = max(zFit);

    if zScale <= 0
        continue
    end

    zFitNorm = zFit ./ zScale;


    XYfit = [xFit yFit];


    %% ====================================================================
    % 3D. INITIAL PARAMETERS
    %
    % Model:
    %
    % R(u,v) =
    % A exp[-u^2/(2 sigmaU^2) - v^2/(2 sigmaV^2)] + Aoff
    %
    % rotated/translated by x0,y0,phi.
    %
    % Parameter order:
    % [A Aoff x0 y0 sigmaU sigmaV phi]
    % =====================================================================

    dfX = abs(fx(2)-fx(1));
    dfY = abs(fy(2)-fy(1));

    df = min(dfX,dfY);


    A0 = 1;

    Aoff0 = median(zFitNorm);

    x0 = peakFx;
    y0 = peakFy;

    sigma0 = max(2*df,0.02);

    phi0 = atan2(peakFy,peakFx);


    p0 = [ ...
        A0, ...
        Aoff0, ...
        x0, ...
        y0, ...
        sigma0, ...
        sigma0, ...
        phi0];


    %% --------------------------------------------------------------------
    % Bounds
    % ---------------------------------------------------------------------

    maxFreq = max(freqRadius(:));

    lowerBound = [ ...
        0, ...                 % A
        0, ...                 % Aoff
        min(fx), ...           % x0
        min(fy), ...           % y0
        df/3, ...              % sigmaU
        df/3, ...              % sigmaV
        -pi];                  % phi


    upperBound = [ ...
        2, ...                 % A
        1, ...                 % Aoff
        max(fx), ...           % x0
        max(fy), ...           % y0
        maxFreq, ...           % sigmaU
        maxFreq, ...           % sigmaV
        pi];                   % phi


    %% ====================================================================
    % 3E. FIT ROTATED 2D GAUSSIAN
    % =====================================================================

    options = optimoptions( ...
        'lsqcurvefit', ...
        'Display','off', ...
        'MaxIterations',1000, ...
        'MaxFunctionEvaluations',5000);


    try

        pFit = lsqcurvefit( ...
            @gaussian2D_rotated, ...
            p0, ...
            XYfit, ...
            zFitNorm, ...
            lowerBound, ...
            upperBound, ...
            options);

    catch ME

        fprintf( ...
            'Cell %d Gaussian fit failed: %s\n', ...
            cellIDs(k),ME.message);

        continue
    end


    FTgauss_params(k,:) = pFit;


    %% ====================================================================
    % 3F. FIT QUALITY
    % =====================================================================

    zPred = ...
        gaussian2D_rotated(pFit,XYfit);


    SSres = sum((zFitNorm-zPred).^2);

    SStot = sum( ...
        (zFitNorm-mean(zFitNorm)).^2);


    if SStot > 0

        FTgauss_fitR2(k) = ...
            1 - SSres/SStot;

    end


    %% ====================================================================
    % 3G. PAPER METHOD:
    % SAMPLE A SEMICIRCLE AT EXPERIMENTAL SPATIAL FREQUENCY
    %
    % Important:
    % Because we fitted the half-plane containing the dominant lobe,
    % construct the semicircle lying in that same half-plane.
    % =====================================================================

    peakAngleDeg = atan2d(peakFy,peakFx);


    % semicircle centered on dominant lobe direction
    waveAngles = ...
        peakAngleDeg + (-90:thetaStep:89);


    waveAngles = waveAngles(:);


    sampleFx = ...
        SF .* cosd(waveAngles);

    sampleFy = ...
        SF .* sind(waveAngles);


    sampleXY = ...
        [sampleFx sampleFy];


    Rpred = ...
        gaussian2D_rotated( ...
            pFit, ...
            sampleXY);


    %% ====================================================================
    % 3H. CONVERT FOURIER WAVEVECTOR ANGLE TO GRATING BAR ORIENTATION
    %
    % Modulation axis / Fourier wavevector is perpendicular to bars.
    % =====================================================================

    barOri = ...
        mod(waveAngles - 90,180);


    %% --------------------------------------------------------------------
    % Sort into ascending orientation
    % ---------------------------------------------------------------------

    [barOriSorted,sortInd] = sort(barOri);

    RpredSorted = Rpred(sortInd);


    %% --------------------------------------------------------------------
    % Interpolate onto common 0:1:179 orientation grid
    % ---------------------------------------------------------------------

    [barOriUnique,uniqueInd] = unique(barOriSorted);

    Runique = RpredSorted(uniqueInd);


    Rtuning = interp1( ...
        barOriUnique, ...
        Runique, ...
        thetaOri, ...
        'linear', ...
        'extrap');


    %% --------------------------------------------------------------------
    % Remove fitted amplitude offset for tuning-shape calculation
    %
    % The paper includes Aoff in the Gaussian fit, but orientation
    % modulation is the response above this offset.
    % ---------------------------------------------------------------------

    fittedOffset = pFit(2);

    Rtuning = Rtuning - fittedOffset;

    Rtuning(Rtuning < 0) = 0;


    %% --------------------------------------------------------------------
    % Normalize only for storage/display.
    %
    % OSI itself is invariant to overall gain.
    % ---------------------------------------------------------------------

    if max(Rtuning) > 0

        Rnorm = ...
            Rtuning ./ max(Rtuning);

    else

        Rnorm = Rtuning;

    end


    FTgauss_tuning(k,:) = Rnorm;


    %% ====================================================================
    % 3I. VECTOR / GLOBAL OSI
    % =====================================================================

    if sum(Rtuning) > 0

        FTgauss_vectorOSI(k) = ...
            abs(sum( ...
                Rtuning .* ...
                exp(1i*2*deg2rad(thetaOri)))) ...
            ./ ...
            sum(Rtuning);

    end


    %% ====================================================================
    % 3J. PEAK OSI
    % =====================================================================

    [Rpref,prefInd] = max(Rtuning);

    prefOri = thetaOri(prefInd);

    FTgauss_prefOri(k) = prefOri;


    orthOri = mod(prefOri+90,180);


    [~,orthInd] = ...
        min(abs(thetaOri-orthOri));

    Rorth = Rtuning(orthInd);


    if Rpref + Rorth > 0

        FTgauss_peakOSI(k) = ...
            (Rpref-Rorth) ./ ...
            (Rpref+Rorth);

    end

end


fprintf('\nGaussian Fourier fits complete.\n');

fprintf('Valid fits: %d / %d\n', ...
    sum(isfinite(FTgauss_fitR2)), ...
    nSelected);

fprintf('Median Gaussian FT fit R2 = %.3f\n', ...
    median(FTgauss_fitR2,'omitnan'));


%% ========================================================================
% 4. CALCULATE MEASURED Zp/Zc
% ========================================================================

ZpZcStruct_all = ...
    getZpZcStruct( ...
        avg_resp_dir_all, ...
        'alignedTestDir');


Zp_selected = ...
    ZpZcStruct_all.Zp(:,cellIDs);

Zc_selected = ...
    ZpZcStruct_all.Zc(:,cellIDs);


assert(size(Zp_selected,1)==4, ...
    'Expected four plaid phases.');


%% ------------------------------------------------------------------------
% Average across 4 phases for one value per cell
% -------------------------------------------------------------------------

meanZp = ...
    mean(Zp_selected,1,'omitnan')';

meanZc = ...
    mean(Zc_selected,1,'omitnan')';


%% ========================================================================
% 5. ALSO CALCULATE MEASURED GRATING OSI
%
% Important sanity check:
% Does Gaussian-fit FT OSI first predict measured OSI?
% ========================================================================

oriMeasured = 0:30:150;

data_vectorOSI = nan(nSelected,1);
data_peakOSI   = nan(nSelected,1);


for k = 1:nSelected

    ic = cellIDs(k);


    Rdir = squeeze( ...
        avg_resp_dir_all(ic,:,1,1,1));

    Rdir = double(Rdir(:)');

    Rdir(Rdir<0) = 0;


    % Fold opposite directions
    Rori = ...
        (Rdir(1:6) + Rdir(7:12)) ./ 2;


    %% Vector OSI

    if sum(Rori) > 0

        data_vectorOSI(k) = ...
            abs(sum( ...
                Rori .* ...
                exp(1i*2*deg2rad(oriMeasured)))) ...
            ./ ...
            sum(Rori);

    end


    %% Peak OSI

    [Rpref,prefInd] = max(Rori);

    orthInd = prefInd + 3;

    if orthInd > 6
        orthInd = orthInd - 6;
    end

    Rorth = Rori(orthInd);


    if Rpref + Rorth > 0

        data_peakOSI(k) = ...
            (Rpref-Rorth) ./ ...
            (Rpref+Rorth);

    end

end


%% ========================================================================
% 6. GAUSSIAN-FT VECTOR OSI vs MEASURED VECTOR OSI
% ========================================================================

valid = ...
    isfinite(FTgauss_vectorOSI) & ...
    isfinite(data_vectorOSI);


[rVecData,pVecData] = corr( ...
    FTgauss_vectorOSI(valid), ...
    data_vectorOSI(valid), ...
    'Type','Spearman');


figure('Color','w');

scatter( ...
    data_vectorOSI(valid), ...
    FTgauss_vectorOSI(valid), ...
    45, ...
    FTgauss_fitR2(valid), ...
    'filled');

colorbar;

xlabel('Measured grating vector OSI');
ylabel('Gaussian-fit FT vector OSI');

title(sprintf( ...
    'Measured vs Gaussian-FT OSI: \\rho=%.3f, p=%.3g, n=%d', ...
    rVecData,pVecData,sum(valid)));

axis square;
grid on;
box off;


%% ========================================================================
% 7. GAUSSIAN-FT PEAK OSI vs MEASURED PEAK OSI
% ========================================================================

valid = ...
    isfinite(FTgauss_peakOSI) & ...
    isfinite(data_peakOSI);


[rPeakData,pPeakData] = corr( ...
    FTgauss_peakOSI(valid), ...
    data_peakOSI(valid), ...
    'Type','Spearman');


figure('Color','w');

scatter( ...
    data_peakOSI(valid), ...
    FTgauss_peakOSI(valid), ...
    45, ...
    FTgauss_fitR2(valid), ...
    'filled');

colorbar;

xlabel('Measured grating peak OSI');
ylabel('Gaussian-fit FT peak OSI');

title(sprintf( ...
    'Measured vs Gaussian-FT peak OSI: \\rho=%.3f, p=%.3g, n=%d', ...
    rPeakData,pPeakData,sum(valid)));

axis square;
grid on;
box off;


%% ========================================================================
% 8. GAUSSIAN-FT VECTOR OSI vs Zc
% ========================================================================

valid = ...
    isfinite(FTgauss_vectorOSI) & ...
    isfinite(meanZc);


[rVecZc,pVecZc] = corr( ...
    FTgauss_vectorOSI(valid), ...
    meanZc(valid), ...
    'Type','Spearman');


figure('Color','w');

scatter( ...
    FTgauss_vectorOSI(valid), ...
    meanZc(valid), ...
    45,'filled');

xlabel('Gaussian-fit FT vector OSI');
ylabel('Mean Z_c across four plaid phases');

title(sprintf( ...
    'Gaussian-FT vector OSI vs Z_c: \\rho=%.3f, p=%.3g, n=%d', ...
    rVecZc,pVecZc,sum(valid)));

grid on;
box off;


%% ========================================================================
% 9. GAUSSIAN-FT VECTOR OSI vs Zp
% ========================================================================

valid = ...
    isfinite(FTgauss_vectorOSI) & ...
    isfinite(meanZp);


[rVecZp,pVecZp] = corr( ...
    FTgauss_vectorOSI(valid), ...
    meanZp(valid), ...
    'Type','Spearman');


figure('Color','w');

scatter( ...
    FTgauss_vectorOSI(valid), ...
    meanZp(valid), ...
    45,'filled');

xlabel('Gaussian-fit FT vector OSI');
ylabel('Mean Z_p across four plaid phases');

title(sprintf( ...
    'Gaussian-FT vector OSI vs Z_p: \\rho=%.3f, p=%.3g, n=%d', ...
    rVecZp,pVecZp,sum(valid)));

grid on;
box off;


%% ========================================================================
% 10. GAUSSIAN-FT PEAK OSI vs Zc
% ========================================================================

valid = ...
    isfinite(FTgauss_peakOSI) & ...
    isfinite(meanZc);


[rPeakZc,pPeakZc] = corr( ...
    FTgauss_peakOSI(valid), ...
    meanZc(valid), ...
    'Type','Spearman');


figure('Color','w');

scatter( ...
    FTgauss_peakOSI(valid), ...
    meanZc(valid), ...
    45,'filled');

xlabel('Gaussian-fit FT peak OSI');
ylabel('Mean Z_c across four plaid phases');

title(sprintf( ...
    'Gaussian-FT peak OSI vs Z_c: \\rho=%.3f, p=%.3g, n=%d', ...
    rPeakZc,pPeakZc,sum(valid)));

grid on;
box off;


%% ========================================================================
% 11. GAUSSIAN-FT PEAK OSI vs Zp
% ========================================================================

valid = ...
    isfinite(FTgauss_peakOSI) & ...
    isfinite(meanZp);


[rPeakZp,pPeakZp] = corr( ...
    FTgauss_peakOSI(valid), ...
    meanZp(valid), ...
    'Type','Spearman');


figure('Color','w');

scatter( ...
    FTgauss_peakOSI(valid), ...
    meanZp(valid), ...
    45,'filled');

xlabel('Gaussian-fit FT peak OSI');
ylabel('Mean Z_p across four plaid phases');

title(sprintf( ...
    'Gaussian-FT peak OSI vs Z_p: \\rho=%.3f, p=%.3g, n=%d', ...
    rPeakZp,pPeakZp,sum(valid)));

grid on;
box off;


%% ========================================================================
% 12. SHOW PREDICTED TUNING CURVES FOR INDIVIDUAL CELLS
% ========================================================================

cellsPerPage = 12;

validFitCells = find( ...
    all(isfinite(FTgauss_tuning),2));


nPages = ceil( ...
    numel(validFitCells)/cellsPerPage);


for iPage = 1:nPages

    firstCell = ...
        (iPage-1)*cellsPerPage + 1;

    lastCell = ...
        min(iPage*cellsPerPage, ...
        numel(validFitCells));

    thisCells = ...
        validFitCells(firstCell:lastCell);


    figure( ...
        'Color','w', ...
        'Position',[100 100 1200 800]);

    tiledlayout( ...
        3,4, ...
        'TileSpacing','compact', ...
        'Padding','compact');


    for jj = 1:numel(thisCells)

        k = thisCells(jj);


        %% ---------------------------------------------------------------
        % Measured grating orientation tuning
        % ---------------------------------------------------------------

        ic = cellIDs(k);

        Rdir = squeeze( ...
            avg_resp_dir_all(ic,:,1,1,1));

        Rdir = double(Rdir(:)');

        Rdir(Rdir<0) = 0;


        Rdata = ...
            (Rdir(1:6) + Rdir(7:12)) ./ 2;


        if max(Rdata)>0
            Rdata = Rdata ./ max(Rdata);
        end


        %% ---------------------------------------------------------------
        % Predicted Gaussian FT tuning at measured orientations
        % ---------------------------------------------------------------

        Rpred = interp1( ...
            thetaOri, ...
            FTgauss_tuning(k,:), ...
            oriMeasured, ...
            'linear');


        nexttile;

        plot( ...
            oriMeasured, ...
            Rdata, ...
            'o-', ...
            'LineWidth',1.4);

        hold on;

        plot( ...
            oriMeasured, ...
            Rpred, ...
            's--', ...
            'LineWidth',1.4);


        xlim([0 180]);
        ylim([0 1.05]);

        xticks(0:30:150);

        title(sprintf( ...
            'Cell %d, fit R^2=%.2f', ...
            ic, ...
            FTgauss_fitR2(k)));

        grid on;


        if jj == 1

            legend( ...
                {'Measured','Gaussian FT'}, ...
                'Location','best');

        end

    end


    sgtitle(sprintf( ...
        'Gaussian-fit FT vs measured grating tuning, page %d/%d', ...
        iPage,nPages));

end


%% ========================================================================
% 13. FIT R2 DISTRIBUTION
% ========================================================================

figure('Color','w');

histogram( ...
    FTgauss_fitR2, ...
    20);

xlabel('2D Gaussian Fourier fit R^2');
ylabel('Number of cells');

title('Quality of Gaussian fit to Fourier amplitude spectrum');

box off;


%% ========================================================================
% 14. SUMMARY
% ========================================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('PAPER-STYLE GAUSSIAN-FT RESULTS\n');
fprintf('============================================================\n');

fprintf('\nGaussian FT vs measured grating OSI\n');

fprintf( ...
    'Vector: rho = %.3f, p = %.3g\n', ...
    rVecData,pVecData);

fprintf( ...
    'Peak:   rho = %.3f, p = %.3g\n', ...
    rPeakData,pPeakData);


fprintf('\nGaussian FT OSI vs plaid selectivity\n');

fprintf( ...
    'Vector OSI vs Zc: rho = %.3f, p = %.3g\n', ...
    rVecZc,pVecZc);

fprintf( ...
    'Vector OSI vs Zp: rho = %.3f, p = %.3g\n', ...
    rVecZp,pVecZp);

fprintf( ...
    'Peak OSI vs Zc:   rho = %.3f, p = %.3g\n', ...
    rPeakZc,pPeakZc);

fprintf( ...
    'Peak OSI vs Zp:   rho = %.3f, p = %.3g\n', ...
    rPeakZp,pPeakZp);

fprintf('\nMedian Fourier Gaussian fit R2 = %.3f\n', ...
    median(FTgauss_fitR2,'omitnan'));

fprintf('============================================================\n');

%% ========================================================================
% DIAGNOSTIC:
% Measured vs Direct-STA vs Gaussian-FT tuning depth
%
% Main question:
%
% Where does the large FT Rorth/Rpref originate?
%
% Compare:
%
%   1. Measured RAW response            (no zero clipping)
%   2. Measured CLIPPED response        (negative -> 0)
%   3. Direct STA grating prediction
%   4. Gaussian-fit FT prediction
%
% Metrics:
%
%   Rorth / Rpref
%   Rmin  / Rmax
%   Peak OSI
%
% Requires existing variables:
%
%   avg_resp_dir_all
%   STA_cropped
%   cellIDs
%
% From Gaussian-FT wrapper:
%
%   FTgauss_tuning
%   thetaOri
%
% Assumes:
%   SF = 0.05 cpd
%   STA scale = 2 deg / pixel
% ========================================================================


%% ========================================================================
% 1. SETTINGS
% ========================================================================

SF = 0.05;
degPerPixel = 2;

oriDeg = 0:30:150;

nOri = numel(oriDeg);
nCells = numel(cellIDs);

assert(size(avg_resp_dir_all,2) == 12, ...
    'Expected 12 measured directions.');

assert(size(STA_cropped,3) == nCells, ...
    'STA_cropped and cellIDs do not have matching cell counts.');

fprintf('\n');
fprintf('============================================================\n');
fprintf('Rorth/Rpref DIAGNOSTIC\n');
fprintf('============================================================\n');
fprintf('Cells = %d\n',nCells);


%% ========================================================================
% 2. SPATIAL GRID FOR DIRECT STA PROJECTION
% ========================================================================

[nY,nX,~] = size(STA_cropped);

x = ((1:nX)-(nX+1)/2) .* degPerPixel;
y = ((1:nY)-(nY+1)/2) .* degPerPixel;

[X,Y] = meshgrid(x,y);


%% ========================================================================
% 3. STORAGE FOR TUNING CURVES
% ========================================================================

% Measured
tuning_measured_raw     = nan(nCells,nOri);
tuning_measured_clipped = nan(nCells,nOri);

% Predictions
tuning_directSTA = nan(nCells,nOri);
tuning_gaussFT   = nan(nCells,nOri);


%% ========================================================================
% 4. STORAGE FOR Rorth/Rpref
% ========================================================================

ratio_raw      = nan(nCells,1);
ratio_clipped  = nan(nCells,1);
ratio_direct   = nan(nCells,1);
ratio_gaussFT  = nan(nCells,1);


%% ========================================================================
% 5. OTHER DIAGNOSTICS
% ========================================================================

minmax_raw     = nan(nCells,1);
minmax_clipped = nan(nCells,1);
minmax_direct  = nan(nCells,1);
minmax_gaussFT = nan(nCells,1);

peakOSI_raw     = nan(nCells,1);
peakOSI_clipped = nan(nCells,1);
peakOSI_direct  = nan(nCells,1);
peakOSI_gaussFT = nan(nCells,1);

prefOri_raw     = nan(nCells,1);
prefOri_clipped = nan(nCells,1);
prefOri_direct  = nan(nCells,1);
prefOri_gaussFT = nan(nCells,1);


%% ========================================================================
% 6. CELL LOOP
% ========================================================================

for k = 1:nCells

    ic = cellIDs(k);


    %% ====================================================================
    % A. MEASURED RAW DIRECTION RESPONSE
    %
    % DO NOT CLIP NEGATIVE VALUES
    % =====================================================================

    RdirRaw = squeeze( ...
        avg_resp_dir_all(ic,:,1,1,1));

    RdirRaw = double(RdirRaw(:)');


    %% --------------------------------------------------------------------
    % Fold opposite directions to orientation
    % ---------------------------------------------------------------------

    RoriRaw = ...
        (RdirRaw(1:6) + RdirRaw(7:12)) ./ 2;

    tuning_measured_raw(k,:) = RoriRaw;


    %% ====================================================================
    % B. MEASURED CLIPPED RESPONSE
    %
    % Match previous analysis:
    %
    % direction response is clipped BEFORE orientation averaging.
    % =====================================================================

    RdirClip = RdirRaw;

    RdirClip(RdirClip < 0) = 0;


    RoriClip = ...
        (RdirClip(1:6) + RdirClip(7:12)) ./ 2;

    tuning_measured_clipped(k,:) = RoriClip;


    %% ====================================================================
    % C. DIRECT STA PREDICTION
    % =====================================================================

    STA = double(STA_cropped(:,:,k));

    if any(isfinite(STA(:)))

        STA(~isfinite(STA)) = 0;

        STA = STA - mean(STA(:));


        Rsta = nan(1,nOri);


        for io = 1:nOri

            theta = oriDeg(io);

            % theta = BAR orientation
            % modulation axis is perpendicular
            modulationAxis = theta + 90;


            spatialCoordinate = ...
                X .* cosd(modulationAxis) + ...
                Y .* sind(modulationAxis);


            gratingCos = ...
                cos(2*pi*SF*spatialCoordinate);

            gratingSin = ...
                sin(2*pi*SF*spatialCoordinate);


            respCos = ...
                sum(STA .* gratingCos,'all');

            respSin = ...
                sum(STA .* gratingSin,'all');


            Rsta(io) = ...
                sqrt(respCos.^2 + respSin.^2);

        end


        tuning_directSTA(k,:) = Rsta;

    end


    %% ====================================================================
    % D. GAUSSIAN-FITTED FT PREDICTION
    %
    % FTgauss_tuning is stored on dense thetaOri grid.
    % Sample same six measured orientations.
    % =====================================================================

    if k <= size(FTgauss_tuning,1) && ...
            any(isfinite(FTgauss_tuning(k,:)))

        Rgauss = interp1( ...
            thetaOri, ...
            FTgauss_tuning(k,:), ...
            oriDeg, ...
            'linear');

        tuning_gaussFT(k,:) = Rgauss;

    end


    %% ====================================================================
    % E. CALCULATE Rorth/Rpref ETC FOR EACH METHOD
    % =====================================================================


    % ---------------------------------------------------------------------
    % RAW MEASURED
    % ---------------------------------------------------------------------

    R = RoriRaw;

    if any(isfinite(R))

        [Rpref,prefInd] = max(R);

        orthInd = prefInd + 3;

        if orthInd > nOri
            orthInd = orthInd-nOri;
        end

        Rorth = R(orthInd);


        if isfinite(Rpref) && Rpref ~= 0

            ratio_raw(k) = ...
                Rorth ./ Rpref;

        end


        Rmax = max(R,[],'omitnan');
        Rmin = min(R,[],'omitnan');

        if Rmax ~= 0

            minmax_raw(k) = ...
                Rmin ./ Rmax;

        end


        if isfinite(Rpref) && ...
                isfinite(Rorth) && ...
                (Rpref + Rorth) ~= 0

            peakOSI_raw(k) = ...
                (Rpref-Rorth) ./ ...
                (Rpref+Rorth);

        end


        prefOri_raw(k) = ...
            oriDeg(prefInd);

    end


    % ---------------------------------------------------------------------
    % CLIPPED MEASURED
    % ---------------------------------------------------------------------

    R = RoriClip;

    if any(isfinite(R))

        [Rpref,prefInd] = max(R);

        orthInd = prefInd + 3;

        if orthInd > nOri
            orthInd = orthInd-nOri;
        end

        Rorth = R(orthInd);


        if Rpref > 0

            ratio_clipped(k) = ...
                Rorth ./ Rpref;

        end


        Rmax = max(R,[],'omitnan');
        Rmin = min(R,[],'omitnan');

        if Rmax > 0

            minmax_clipped(k) = ...
                Rmin ./ Rmax;

        end


        if Rpref + Rorth > 0

            peakOSI_clipped(k) = ...
                (Rpref-Rorth) ./ ...
                (Rpref+Rorth);

        end


        prefOri_clipped(k) = ...
            oriDeg(prefInd);

    end


    % ---------------------------------------------------------------------
    % DIRECT STA
    % ---------------------------------------------------------------------

    R = tuning_directSTA(k,:);

    if any(isfinite(R))

        [Rpref,prefInd] = max(R);

        orthInd = prefInd + 3;

        if orthInd > nOri
            orthInd = orthInd-nOri;
        end

        Rorth = R(orthInd);


        if Rpref > 0

            ratio_direct(k) = ...
                Rorth ./ Rpref;

        end


        Rmax = max(R,[],'omitnan');
        Rmin = min(R,[],'omitnan');

        if Rmax > 0

            minmax_direct(k) = ...
                Rmin ./ Rmax;

        end


        if Rpref + Rorth > 0

            peakOSI_direct(k) = ...
                (Rpref-Rorth) ./ ...
                (Rpref+Rorth);

        end


        prefOri_direct(k) = ...
            oriDeg(prefInd);

    end


    % ---------------------------------------------------------------------
    % GAUSSIAN FT
    % ---------------------------------------------------------------------

    R = tuning_gaussFT(k,:);

    if any(isfinite(R))

        [Rpref,prefInd] = max(R);

        orthInd = prefInd + 3;

        if orthInd > nOri
            orthInd = orthInd-nOri;
        end

        Rorth = R(orthInd);


        if Rpref > 0

            ratio_gaussFT(k) = ...
                Rorth ./ Rpref;

        end


        Rmax = max(R,[],'omitnan');
        Rmin = min(R,[],'omitnan');

        if Rmax > 0

            minmax_gaussFT(k) = ...
                Rmin ./ Rmax;

        end


        if Rpref + Rorth > 0

            peakOSI_gaussFT(k) = ...
                (Rpref-Rorth) ./ ...
                (Rpref+Rorth);

        end


        prefOri_gaussFT(k) = ...
            oriDeg(prefInd);

    end

end


%% ========================================================================
% 7. HOW OFTEN ARE MEASURED RESPONSES NEGATIVE?
% ========================================================================

rawOrth = nan(nCells,1);
rawPref = nan(nCells,1);


for k = 1:nCells

    R = tuning_measured_raw(k,:);

    if ~any(isfinite(R))
        continue
    end


    [Rpref,prefInd] = max(R);

    orthInd = prefInd + 3;

    if orthInd > nOri
        orthInd = orthInd-nOri;
    end


    rawPref(k) = Rpref;
    rawOrth(k) = R(orthInd);

end


fprintf('\nMeasured RAW responses:\n');

fprintf( ...
    'Cells with negative orthogonal response = %d / %d (%.1f%%)\n', ...
    sum(rawOrth < 0), ...
    sum(isfinite(rawOrth)), ...
    100*mean(rawOrth(isfinite(rawOrth)) < 0));

fprintf( ...
    'Cells with negative preferred response = %d / %d\n', ...
    sum(rawPref < 0), ...
    sum(isfinite(rawPref)));


%% ========================================================================
% 8. PRIMARY SUMMARY: Rorth/Rpref DISTRIBUTION
% ========================================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('MEDIAN Rorth/Rpref\n');
fprintf('============================================================\n');

fprintf('Measured RAW        = %.3f\n', ...
    median(ratio_raw,'omitnan'));

fprintf('Measured CLIPPED    = %.3f\n', ...
    median(ratio_clipped,'omitnan'));

fprintf('Direct STA          = %.3f\n', ...
    median(ratio_direct,'omitnan'));

fprintf('Gaussian-fit FT     = %.3f\n', ...
    median(ratio_gaussFT,'omitnan'));


%% ========================================================================
% 9. BOX PLOT: Rorth/Rpref
% ========================================================================

ratioMatrix = [ ...
    ratio_raw, ...
    ratio_clipped, ...
    ratio_direct, ...
    ratio_gaussFT];


figure('Color','w');

boxplot( ...
    ratioMatrix, ...
    'Labels',{ ...
    'Measured raw', ...
    'Measured clipped', ...
    'Direct STA', ...
    'Gaussian FT'});

ylabel('R_{orth}/R_{pref}');

title('Where does tuning broadening appear?');

yline(0,'k--');

grid on;
box off;


%% ========================================================================
% 10. PAIRED CELL-BY-CELL RATIO PLOT
% ========================================================================

validAll = ...
    all(isfinite(ratioMatrix),2);


figure('Color','w');

hold on;


for k = find(validAll)'

    plot( ...
        1:4, ...
        ratioMatrix(k,:), ...
        '-', ...
        'Color',[0.75 0.75 0.75]);

end


medianRatio = ...
    median(ratioMatrix(validAll,:),1,'omitnan');


plot( ...
    1:4, ...
    medianRatio, ...
    'ko-', ...
    'LineWidth',2.5, ...
    'MarkerFaceColor','k');


xlim([0.7 4.3]);

xticks(1:4);

xticklabels({ ...
    'Measured raw', ...
    'Measured clipped', ...
    'Direct STA', ...
    'Gaussian FT'});

ylabel('R_{orth}/R_{pref}');

title(sprintf( ...
    'Cell-by-cell tuning depth, n=%d', ...
    sum(validAll)));

grid on;
box off;


%% ========================================================================
% 11. RAW vs CLIPPED MEASURED
%
% Directly quantify effect of zero clipping.
% ========================================================================

valid = ...
    isfinite(ratio_raw) & ...
    isfinite(ratio_clipped);


figure('Color','w');

scatter( ...
    ratio_raw(valid), ...
    ratio_clipped(valid), ...
    45,'filled');

hold on;

lims = [ ...
    min([ratio_raw(valid);ratio_clipped(valid)]), ...
    max([ratio_raw(valid);ratio_clipped(valid)])];

plot(lims,lims,'k--');

xlabel('Measured RAW R_{orth}/R_{pref}');
ylabel('Measured CLIPPED R_{orth}/R_{pref}');

title('Effect of clipping negative measured responses');

axis square;
grid on;
box off;


%% ========================================================================
% 12. CLIPPED MEASURED vs DIRECT STA
% ========================================================================

valid = ...
    isfinite(ratio_clipped) & ...
    isfinite(ratio_direct);


figure('Color','w');

scatter( ...
    ratio_clipped(valid), ...
    ratio_direct(valid), ...
    45,'filled');

hold on;

plot([0 1],[0 1],'k--');

xlabel('Measured clipped R_{orth}/R_{pref}');
ylabel('Direct STA R_{orth}/R_{pref}');

title('Measured tuning depth vs direct STA prediction');

xlim([0 1]);
ylim([0 1]);

axis square;
grid on;
box off;


%% ========================================================================
% 13. DIRECT STA vs GAUSSIAN FT
%
% This directly asks whether Gaussian fitting creates additional
% broadening beyond the raw linear STA prediction.
% ========================================================================

valid = ...
    isfinite(ratio_direct) & ...
    isfinite(ratio_gaussFT);


[rDirectGauss,pDirectGauss] = corr( ...
    ratio_direct(valid), ...
    ratio_gaussFT(valid), ...
    'Type','Spearman');


figure('Color','w');

scatter( ...
    ratio_direct(valid), ...
    ratio_gaussFT(valid), ...
    45,'filled');

hold on;

plot([0 1],[0 1],'k--');

xlabel('Direct STA R_{orth}/R_{pref}');
ylabel('Gaussian FT R_{orth}/R_{pref}');

title(sprintf( ...
    'Gaussian fitting effect: \\rho=%.3f, p=%.3g', ...
    rDirectGauss,pDirectGauss));

xlim([0 1]);
ylim([0 1]);

axis square;
grid on;
box off;


%% ========================================================================
% 14. DIFFERENCE RELATIVE TO MEASURED CLIPPED
% ========================================================================

deltaDirect = ...
    ratio_direct - ...
    ratio_clipped;

deltaGauss = ...
    ratio_gaussFT - ...
    ratio_clipped;


figure('Color','w');

histogram( ...
    deltaDirect, ...
    20, ...
    'DisplayName','Direct STA');

hold on;

histogram( ...
    deltaGauss, ...
    20, ...
    'DisplayName','Gaussian FT');

xline(0,'k--');

xlabel('Predicted - measured R_{orth}/R_{pref}');
ylabel('Number of cells');

title('How much is orthogonal response overpredicted?');

legend('Location','best');

box off;


%% ========================================================================
% 15. Rmin/Rmax SUMMARY
% ========================================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('MEDIAN Rmin/Rmax\n');
fprintf('============================================================\n');

fprintf('Measured RAW        = %.3f\n', ...
    median(minmax_raw,'omitnan'));

fprintf('Measured CLIPPED    = %.3f\n', ...
    median(minmax_clipped,'omitnan'));

fprintf('Direct STA          = %.3f\n', ...
    median(minmax_direct,'omitnan'));

fprintf('Gaussian-fit FT     = %.3f\n', ...
    median(minmax_gaussFT,'omitnan'));


%% ========================================================================
% 16. PEAK OSI SUMMARY
% ========================================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('MEDIAN PEAK OSI\n');
fprintf('============================================================\n');

fprintf('Measured RAW        = %.3f\n', ...
    median(peakOSI_raw,'omitnan'));

fprintf('Measured CLIPPED    = %.3f\n', ...
    median(peakOSI_clipped,'omitnan'));

fprintf('Direct STA          = %.3f\n', ...
    median(peakOSI_direct,'omitnan'));

fprintf('Gaussian-fit FT     = %.3f\n', ...
    median(peakOSI_gaussFT,'omitnan'));


%% ========================================================================
% 17. STATISTICAL TESTS
% ========================================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('PAIRED WILCOXON TESTS: Rorth/Rpref\n');
fprintf('============================================================\n');


%% RAW vs clipped

valid = ...
    isfinite(ratio_raw) & ...
    isfinite(ratio_clipped);

if sum(valid) >= 5

    pRawClip = ...
        signrank( ...
            ratio_raw(valid), ...
            ratio_clipped(valid));

    fprintf( ...
        'Raw vs clipped:      p = %.3g\n', ...
        pRawClip);

end


%% Clipped vs direct STA

valid = ...
    isfinite(ratio_clipped) & ...
    isfinite(ratio_direct);

if sum(valid) >= 5

    pClipDirect = ...
        signrank( ...
            ratio_clipped(valid), ...
            ratio_direct(valid));

    fprintf( ...
        'Clipped vs direct:   p = %.3g\n', ...
        pClipDirect);

end


%% Direct vs Gaussian

valid = ...
    isfinite(ratio_direct) & ...
    isfinite(ratio_gaussFT);

if sum(valid) >= 5

    pDirectGauss = ...
        signrank( ...
            ratio_direct(valid), ...
            ratio_gaussFT(valid));

    fprintf( ...
        'Direct vs Gaussian:  p = %.3g\n', ...
        pDirectGauss);

end


%% ========================================================================
% 18. INDIVIDUAL EXAMPLES:
% SHOW ALL FOUR TUNING CURVES
%
% Sort cells by difference:
%
% Gaussian FT Rorth/Rpref - measured clipped Rorth/Rpref
% ========================================================================

difference = ...
    ratio_gaussFT - ...
    ratio_clipped;


validExample = find( ...
    isfinite(difference));


[~,sortIdx] = sort( ...
    difference(validExample), ...
    'descend');

sortedCells = ...
    validExample(sortIdx);


nExample = min(12,numel(sortedCells));


figure( ...
    'Color','w', ...
    'Position',[100 100 1200 800]);

tiledlayout( ...
    3,4, ...
    'TileSpacing','compact', ...
    'Padding','compact');


for jj = 1:nExample

    k = sortedCells(jj);


    %% Get curves

    Rraw = tuning_measured_raw(k,:);
    Rclip = tuning_measured_clipped(k,:);
    Rdirect = tuning_directSTA(k,:);
    Rgauss = tuning_gaussFT(k,:);


    %% --------------------------------------------------------
    % For visualization ONLY:
    % normalize each curve by its own maximum.
    %
    % Do not subtract minimum.
    % ---------------------------------------------------------

    curves = { ...
        Rraw, ...
        Rclip, ...
        Rdirect, ...
        Rgauss};


    for cc = 1:4

        R = curves{cc};

        mx = max(R,[],'omitnan');

        if isfinite(mx) && mx ~= 0
            curves{cc} = R ./ mx;
        end

    end


    nexttile;


    plot( ...
        oriDeg,curves{1}, ...
        'o-', ...
        'LineWidth',1.3);

    hold on;


    plot( ...
        oriDeg,curves{2}, ...
        'o--', ...
        'LineWidth',1.3);


    plot( ...
        oriDeg,curves{3}, ...
        's-', ...
        'LineWidth',1.3);


    plot( ...
        oriDeg,curves{4}, ...
        'd--', ...
        'LineWidth',1.3);


    xlim([0 180]);

    xticks(0:30:150);


    title(sprintf( ...
        'Cell %d | %.2f / %.2f / %.2f / %.2f', ...
        cellIDs(k), ...
        ratio_raw(k), ...
        ratio_clipped(k), ...
        ratio_direct(k), ...
        ratio_gaussFT(k)), ...
        'FontSize',8);


    grid on;


    if jj == 1

        legend( ...
            {'Measured raw', ...
             'Measured clipped', ...
             'Direct STA', ...
             'Gaussian FT'}, ...
            'Location','best');

    end

end


sgtitle( ...
    'Measured vs STA-predicted orientation tuning');


%% ========================================================================
% 19. FINAL SUMMARY TABLE
% ========================================================================

method = { ...
    'Measured raw'; ...
    'Measured clipped'; ...
    'Direct STA'; ...
    'Gaussian FT'};


medianOrthPref = [ ...
    median(ratio_raw,'omitnan'); ...
    median(ratio_clipped,'omitnan'); ...
    median(ratio_direct,'omitnan'); ...
    median(ratio_gaussFT,'omitnan')];


medianMinMax = [ ...
    median(minmax_raw,'omitnan'); ...
    median(minmax_clipped,'omitnan'); ...
    median(minmax_direct,'omitnan'); ...
    median(minmax_gaussFT,'omitnan')];


medianPeakOSI = [ ...
    median(peakOSI_raw,'omitnan'); ...
    median(peakOSI_clipped,'omitnan'); ...
    median(peakOSI_direct,'omitnan'); ...
    median(peakOSI_gaussFT,'omitnan')];


summaryTable = table( ...
    method, ...
    medianOrthPref, ...
    medianMinMax, ...
    medianPeakOSI);


disp(summaryTable);


fprintf('============================================================\n');
%% ========================================================================
% NONLINEAR SHARPENING OF DIRECT STA TUNING
%
% Question:
% Can a simple static nonlinearity transform the broad linear STA
% prediction into the sharper orientation tuning measured in vivo?
%
% Model:
%
%       Rnorm(theta) = R_STA(theta) / max(R_STA)
%
%       Rout(theta) =
%           max(Rnorm(theta) - T, 0)^n
%
% Sweep:
%       threshold T
%       exponent n
%
% IMPORTANT:
% Parameters are selected based ONLY on recovery of measured grating
% tuning / OSI.
%
% Zp and Zc are NOT used for parameter fitting.
%
% Requires from previous Rorth/Rpref diagnostic:
%
%   tuning_directSTA
%   tuning_measured_clipped
%   tuning_measured_raw
%   cellIDs
%   avg_resp_dir_all
%
% Requires:
%   getZpZcStruct.m
% ========================================================================


%% ========================================================================
% 1. SETTINGS
% ========================================================================

oriDeg = 0:30:150;

nCells = numel(cellIDs);
nOri   = numel(oriDeg);


% Threshold expressed as fraction of each cell's maximum STA response
thresholdList = 0:0.05:0.80;


% Expansive exponent
exponentList = [1 1.25 1.5 2 3 4];


nT = numel(thresholdList);
nN = numel(exponentList);


fprintf('\n');
fprintf('============================================================\n');
fprintf('DIRECT STA NONLINEARITY SWEEP\n');
fprintf('============================================================\n');

fprintf('Thresholds: %.2f to %.2f\n', ...
    min(thresholdList),max(thresholdList));

fprintf('Exponents: ');
fprintf('%.2f ',exponentList);
fprintf('\n');


%% ========================================================================
% 2. CALCULATE MEASURED VECTOR / PEAK OSI
%
% Use clipped measured tuning for consistency with previous analysis.
% Also preserve raw version for reference.
% ========================================================================

measuredVectorOSI_clip = nan(nCells,1);
measuredPeakOSI_clip   = nan(nCells,1);

measuredVectorOSI_raw = nan(nCells,1);
measuredPeakOSI_raw   = nan(nCells,1);


for k = 1:nCells

    %% --------------------------------------------------------------------
    % CLIPPED
    % ---------------------------------------------------------------------

    R = tuning_measured_clipped(k,:);

    if any(isfinite(R)) && sum(R,'omitnan') > 0

        measuredVectorOSI_clip(k) = ...
            abs(sum( ...
                R .* exp(1i*2*deg2rad(oriDeg)), ...
                'omitnan')) ...
            ./ ...
            sum(R,'omitnan');


        [Rpref,prefInd] = max(R);

        orthInd = prefInd + 3;

        if orthInd > nOri
            orthInd = orthInd-nOri;
        end

        Rorth = R(orthInd);


        if Rpref + Rorth > 0

            measuredPeakOSI_clip(k) = ...
                (Rpref-Rorth) ./ ...
                (Rpref+Rorth);

        end

    end


    %% --------------------------------------------------------------------
    % RAW
    % ---------------------------------------------------------------------

    R = tuning_measured_raw(k,:);

    if any(isfinite(R)) && sum(R,'omitnan') ~= 0

        measuredVectorOSI_raw(k) = ...
            abs(sum( ...
                R .* exp(1i*2*deg2rad(oriDeg)), ...
                'omitnan')) ...
            ./ ...
            abs(sum(R,'omitnan'));


        [Rpref,prefInd] = max(R);

        orthInd = prefInd + 3;

        if orthInd > nOri
            orthInd = orthInd-nOri;
        end

        Rorth = R(orthInd);


        if Rpref + Rorth ~= 0

            measuredPeakOSI_raw(k) = ...
                (Rpref-Rorth) ./ ...
                (Rpref+Rorth);

        end

    end

end


%% ========================================================================
% 3. MEASURED Rorth/Rpref
%
% Use clipped tuning as the main target because that matches the measured
% OSI implementation used previously.
% ========================================================================

measuredOrthPref = nan(nCells,1);


for k = 1:nCells

    R = tuning_measured_clipped(k,:);

    if ~any(isfinite(R))
        continue
    end


    [Rpref,prefInd] = max(R);

    orthInd = prefInd + 3;

    if orthInd > nOri
        orthInd = orthInd-nOri;
    end

    Rorth = R(orthInd);


    if Rpref > 0

        measuredOrthPref(k) = ...
            Rorth ./ Rpref;

    end

end


targetMedianOrthPref = ...
    median(measuredOrthPref,'omitnan');


fprintf('\nMeasured clipped median Rorth/Rpref = %.3f\n', ...
    targetMedianOrthPref);


%% ========================================================================
% 4. CALCULATE MEASURED Zp/Zc
% ========================================================================

ZpZcStruct_all = ...
    getZpZcStruct( ...
        avg_resp_dir_all, ...
        'alignedTestDir');


Zp_selected = ...
    ZpZcStruct_all.Zp(:,cellIDs);

Zc_selected = ...
    ZpZcStruct_all.Zc(:,cellIDs);


assert(size(Zp_selected,1) == 4, ...
    'Expected four plaid phases.');


% One Zp/Zc value per cell
meanZp = ...
    mean(Zp_selected,1,'omitnan')';

meanZc = ...
    mean(Zc_selected,1,'omitnan')';


%% ========================================================================
% 5. STORAGE FOR PARAMETER SWEEP
% ========================================================================

rhoVectorMeasured = nan(nT,nN);
pVectorMeasured   = nan(nT,nN);

rhoPeakMeasured = nan(nT,nN);
pPeakMeasured   = nan(nT,nN);


medianOrthPref_NL = nan(nT,nN);


rhoVectorZc = nan(nT,nN);
pVectorZc   = nan(nT,nN);

rhoVectorZp = nan(nT,nN);
pVectorZp   = nan(nT,nN);


rhoPeakZc = nan(nT,nN);
rhoPeakZp = nan(nT,nN);


%% ========================================================================
% 6. SWEEP THRESHOLD AND EXPONENT
% ========================================================================

for iT = 1:nT

    T = thresholdList(iT);


    for iN = 1:nN

        exponentN = exponentList(iN);


        NL_vectorOSI = nan(nCells,1);
        NL_peakOSI   = nan(nCells,1);

        NL_orthPref = nan(nCells,1);


        %% ================================================================
        % CELL LOOP
        % ================================================================

        for k = 1:nCells

            R = tuning_directSTA(k,:);


            if ~any(isfinite(R))
                continue
            end


            %% ------------------------------------------------------------
            % Normalize by maximum
            %
            % IMPORTANT:
            % Do NOT subtract minimum.
            % -------------------------------------------------------------

            Rmax = max(R,[],'omitnan');


            if ~isfinite(Rmax) || Rmax <= 0
                continue
            end


            Rnorm = ...
                R ./ Rmax;


            %% ------------------------------------------------------------
            % Apply threshold + exponent
            % -------------------------------------------------------------

            Rout = ...
                max(Rnorm-T,0) .^ exponentN;


            if sum(Rout,'omitnan') <= 0
                continue
            end


            %% ------------------------------------------------------------
            % VECTOR OSI
            % -------------------------------------------------------------

            NL_vectorOSI(k) = ...
                abs(sum( ...
                    Rout .* ...
                    exp(1i*2*deg2rad(oriDeg)), ...
                    'omitnan')) ...
                ./ ...
                sum(Rout,'omitnan');


            %% ------------------------------------------------------------
            % PEAK OSI
            % -------------------------------------------------------------

            [Rpref,prefInd] = max(Rout);

            orthInd = prefInd + 3;

            if orthInd > nOri
                orthInd = orthInd-nOri;
            end

            Rorth = Rout(orthInd);


            if Rpref + Rorth > 0

                NL_peakOSI(k) = ...
                    (Rpref-Rorth) ./ ...
                    (Rpref+Rorth);

            end


            %% ------------------------------------------------------------
            % Rorth/Rpref
            % -------------------------------------------------------------

            if Rpref > 0

                NL_orthPref(k) = ...
                    Rorth ./ Rpref;

            end

        end


        %% ================================================================
        % CORRELATION WITH MEASURED VECTOR OSI
        % ================================================================

        valid = ...
            isfinite(NL_vectorOSI) & ...
            isfinite(measuredVectorOSI_clip);


        if sum(valid) >= 10

            [rhoVectorMeasured(iT,iN), ...
             pVectorMeasured(iT,iN)] = corr( ...
                NL_vectorOSI(valid), ...
                measuredVectorOSI_clip(valid), ...
                'Type','Spearman');

        end


        %% ================================================================
        % CORRELATION WITH MEASURED PEAK OSI
        % ================================================================

        valid = ...
            isfinite(NL_peakOSI) & ...
            isfinite(measuredPeakOSI_clip);


        if sum(valid) >= 10

            [rhoPeakMeasured(iT,iN), ...
             pPeakMeasured(iT,iN)] = corr( ...
                NL_peakOSI(valid), ...
                measuredPeakOSI_clip(valid), ...
                'Type','Spearman');

        end


        %% ================================================================
        % MEDIAN Rorth/Rpref
        % ================================================================

        medianOrthPref_NL(iT,iN) = ...
            median(NL_orthPref,'omitnan');


        %% ================================================================
        % Zc / Zp
        %
        % IMPORTANT:
        % These are recorded, NOT used to choose parameters.
        % ================================================================

        valid = ...
            isfinite(NL_vectorOSI) & ...
            isfinite(meanZc);


        if sum(valid) >= 10

            [rhoVectorZc(iT,iN), ...
             pVectorZc(iT,iN)] = corr( ...
                NL_vectorOSI(valid), ...
                meanZc(valid), ...
                'Type','Spearman');

        end


        valid = ...
            isfinite(NL_vectorOSI) & ...
            isfinite(meanZp);


        if sum(valid) >= 10

            [rhoVectorZp(iT,iN), ...
             pVectorZp(iT,iN)] = corr( ...
                NL_vectorOSI(valid), ...
                meanZp(valid), ...
                'Type','Spearman');

        end


        valid = ...
            isfinite(NL_peakOSI) & ...
            isfinite(meanZc);


        if sum(valid) >= 10

            rhoPeakZc(iT,iN) = corr( ...
                NL_peakOSI(valid), ...
                meanZc(valid), ...
                'Type','Spearman');

        end


        valid = ...
            isfinite(NL_peakOSI) & ...
            isfinite(meanZp);


        if sum(valid) >= 10

            rhoPeakZp(iT,iN) = corr( ...
                NL_peakOSI(valid), ...
                meanZp(valid), ...
                'Type','Spearman');

        end

    end

end


%% ========================================================================
% 7. HEATMAP:
% RECOVERY OF MEASURED VECTOR OSI
% ========================================================================

figure('Color','w');

imagesc( ...
    exponentList, ...
    thresholdList, ...
    rhoVectorMeasured);

set(gca,'YDir','normal');

colorbar;

xlabel('Exponent n');
ylabel('Threshold T');

title('Nonlinear STA vector OSI vs measured vector OSI');

clim([-1 1]);


%% ========================================================================
% 8. HEATMAP:
% RECOVERY OF MEASURED PEAK OSI
% ========================================================================

figure('Color','w');

imagesc( ...
    exponentList, ...
    thresholdList, ...
    rhoPeakMeasured);

set(gca,'YDir','normal');

colorbar;

xlabel('Exponent n');
ylabel('Threshold T');

title('Nonlinear STA peak OSI vs measured peak OSI');

clim([-1 1]);


%% ========================================================================
% 9. HEATMAP:
% MEDIAN Rorth/Rpref
% ========================================================================

figure('Color','w');

imagesc( ...
    exponentList, ...
    thresholdList, ...
    medianOrthPref_NL);

set(gca,'YDir','normal');

colorbar;

xlabel('Exponent n');
ylabel('Threshold T');

title(sprintf( ...
    'Median nonlinear R_{orth}/R_{pref}; measured target = %.3f', ...
    targetMedianOrthPref));


%% ========================================================================
% 10. FIND PARAMETERS THAT BEST RECOVER MEASURED VECTOR OSI
%
% IMPORTANT:
% This choice does NOT look at Zp or Zc.
% ========================================================================

[bestVectorRho,linearInd] = ...
    max(rhoVectorMeasured(:),[],'omitnan');

[bestTind,bestNind] = ...
    ind2sub(size(rhoVectorMeasured),linearInd);


bestT = ...
    thresholdList(bestTind);

bestN = ...
    exponentList(bestNind);


fprintf('\n');
fprintf('============================================================\n');
fprintf('BEST PARAMETERS FROM MEASURED VECTOR OSI ONLY\n');
fprintf('============================================================\n');

fprintf('Threshold T = %.2f\n',bestT);
fprintf('Exponent n  = %.2f\n',bestN);

fprintf('STA nonlinear vs measured vector OSI:\n');
fprintf('rho = %.3f, p = %.3g\n', ...
    bestVectorRho, ...
    pVectorMeasured(bestTind,bestNind));


fprintf('\nMedian nonlinear Rorth/Rpref = %.3f\n', ...
    medianOrthPref_NL(bestTind,bestNind));

fprintf('Measured median Rorth/Rpref = %.3f\n', ...
    targetMedianOrthPref);


%% ========================================================================
% 11. ALSO FIND PARAMETERS THAT BEST MATCH MEDIAN Rorth/Rpref
%
% This is a second diagnostic, not the main parameter selection.
% ========================================================================

ratioError = ...
    abs( ...
        medianOrthPref_NL - ...
        targetMedianOrthPref);


[minRatioError,ratioLinearInd] = ...
    min(ratioError(:),[],'omitnan');


[ratioTind,ratioNind] = ...
    ind2sub(size(ratioError),ratioLinearInd);


fprintf('\nClosest median Rorth/Rpref match:\n');

fprintf('T = %.2f, n = %.2f\n', ...
    thresholdList(ratioTind), ...
    exponentList(ratioNind));

fprintf('Predicted median = %.3f\n', ...
    medianOrthPref_NL(ratioTind,ratioNind));

fprintf('Measured median  = %.3f\n', ...
    targetMedianOrthPref);


%% ========================================================================
% 12. RECOMPUTE CELL VALUES USING BEST VECTOR-OSI PARAMETERS
% ========================================================================

best_NL_tuning = nan(nCells,nOri);

best_NL_vectorOSI = nan(nCells,1);
best_NL_peakOSI   = nan(nCells,1);

best_NL_orthPref = nan(nCells,1);


for k = 1:nCells

    R = tuning_directSTA(k,:);


    if ~any(isfinite(R))
        continue
    end


    Rmax = max(R,[],'omitnan');


    if ~isfinite(Rmax) || Rmax <= 0
        continue
    end


    Rnorm = ...
        R ./ Rmax;


    Rout = ...
        max(Rnorm-bestT,0) .^ bestN;


    if sum(Rout) <= 0
        continue
    end


    best_NL_tuning(k,:) = ...
        Rout;


    %% Vector

    best_NL_vectorOSI(k) = ...
        abs(sum( ...
            Rout .* ...
            exp(1i*2*deg2rad(oriDeg)))) ...
        ./ ...
        sum(Rout);


    %% Peak

    [Rpref,prefInd] = max(Rout);

    orthInd = prefInd + 3;

    if orthInd > nOri
        orthInd = orthInd-nOri;
    end


    Rorth = Rout(orthInd);


    if Rpref + Rorth > 0

        best_NL_peakOSI(k) = ...
            (Rpref-Rorth) ./ ...
            (Rpref+Rorth);

    end


    if Rpref > 0

        best_NL_orthPref(k) = ...
            Rorth ./ Rpref;

    end

end


%% ========================================================================
% 13. BEST NONLINEAR STA vs MEASURED VECTOR OSI
% ========================================================================

valid = ...
    isfinite(best_NL_vectorOSI) & ...
    isfinite(measuredVectorOSI_clip);


[rBest,pBest] = corr( ...
    best_NL_vectorOSI(valid), ...
    measuredVectorOSI_clip(valid), ...
    'Type','Spearman');


figure('Color','w');

scatter( ...
    measuredVectorOSI_clip(valid), ...
    best_NL_vectorOSI(valid), ...
    50,'filled');

xlabel('Measured grating vector OSI');
ylabel('Nonlinear STA vector OSI');

title(sprintf( ...
    'T=%.2f, n=%.2f: \\rho=%.3f, p=%.3g', ...
    bestT,bestN,rBest,pBest));

axis square;
grid on;
box off;


%% ========================================================================
% 14. Rorth/Rpref:
% MEASURED vs LINEAR STA vs NONLINEAR STA
% ========================================================================

ratioMatrix = [ ...
    measuredOrthPref, ...
    ratio_direct, ...
    best_NL_orthPref];


figure('Color','w');

boxplot( ...
    ratioMatrix, ...
    'Labels',{ ...
        'Measured', ...
        'Linear STA', ...
        'Nonlinear STA'});

ylabel('R_{orth}/R_{pref}');

title(sprintf( ...
    'Effect of nonlinearity: T=%.2f, n=%.2f', ...
    bestT,bestN));

grid on;
box off;


%% ========================================================================
% 15. IMPORTANT FINAL TEST:
% NONLINEAR STA VECTOR OSI vs Zc
% ========================================================================

valid = ...
    isfinite(best_NL_vectorOSI) & ...
    isfinite(meanZc);


[rBestZc,pBestZc] = corr( ...
    best_NL_vectorOSI(valid), ...
    meanZc(valid), ...
    'Type','Spearman');


figure('Color','w');

scatter( ...
    best_NL_vectorOSI(valid), ...
    meanZc(valid), ...
    50,'filled');

xlabel('Nonlinear STA vector OSI');
ylabel('Mean Z_c');

title(sprintf( ...
    'Nonlinear STA OSI vs Z_c: \\rho=%.3f, p=%.3g', ...
    rBestZc,pBestZc));

grid on;
box off;


%% ========================================================================
% 16. NONLINEAR STA VECTOR OSI vs Zp
% ========================================================================

valid = ...
    isfinite(best_NL_vectorOSI) & ...
    isfinite(meanZp);


[rBestZp,pBestZp] = corr( ...
    best_NL_vectorOSI(valid), ...
    meanZp(valid), ...
    'Type','Spearman');


figure('Color','w');

scatter( ...
    best_NL_vectorOSI(valid), ...
    meanZp(valid), ...
    50,'filled');

xlabel('Nonlinear STA vector OSI');
ylabel('Mean Z_p');

title(sprintf( ...
    'Nonlinear STA OSI vs Z_p: \\rho=%.3f, p=%.3g', ...
    rBestZp,pBestZp));

grid on;
box off;


%% ========================================================================
% 17. PEAK OSI vs Zc / Zp
% ========================================================================

valid = ...
    isfinite(best_NL_peakOSI) & ...
    isfinite(meanZc);


[rPeakBestZc,pPeakBestZc] = corr( ...
    best_NL_peakOSI(valid), ...
    meanZc(valid), ...
    'Type','Spearman');


valid = ...
    isfinite(best_NL_peakOSI) & ...
    isfinite(meanZp);


[rPeakBestZp,pPeakBestZp] = corr( ...
    best_NL_peakOSI(valid), ...
    meanZp(valid), ...
    'Type','Spearman');


%% ========================================================================
% 18. SHOW EXAMPLE TUNING CURVES
%
% Compare:
%
% measured
% linear STA
% nonlinear STA
% ========================================================================

nExample = min(12,nCells);


figure( ...
    'Color','w', ...
    'Position',[100 100 1200 800]);

tiledlayout( ...
    3,4, ...
    'TileSpacing','compact', ...
    'Padding','compact');


for k = 1:nExample

    Rdata = ...
        tuning_measured_clipped(k,:);

    Rlinear = ...
        tuning_directSTA(k,:);

    Rnonlinear = ...
        best_NL_tuning(k,:);


    %% Normalize each for visualization only

    if max(Rdata)>0
        Rdata = Rdata ./ max(Rdata);
    end

    if max(Rlinear)>0
        Rlinear = Rlinear ./ max(Rlinear);
    end

    if max(Rnonlinear)>0
        Rnonlinear = Rnonlinear ./ max(Rnonlinear);
    end


    nexttile;

    plot( ...
        oriDeg,Rdata, ...
        'o-', ...
        'LineWidth',1.4);

    hold on;

    plot( ...
        oriDeg,Rlinear, ...
        's--', ...
        'LineWidth',1.4);

    plot( ...
        oriDeg,Rnonlinear, ...
        'd-', ...
        'LineWidth',1.4);


    xlim([0 180]);
    ylim([0 1.05]);

    xticks(0:30:150);

    title(sprintf( ...
        'Cell %d', ...
        cellIDs(k)));

    grid on;


    if k == 1

        legend( ...
            {'Measured','Linear STA','Nonlinear STA'}, ...
            'Location','best');

    end

end


sgtitle(sprintf( ...
    'Effect of output nonlinearity: T=%.2f, n=%.2f', ...
    bestT,bestN));


%% ========================================================================
% 19. FINAL SUMMARY
% ========================================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('NONLINEAR STA FINAL RESULTS\n');
fprintf('============================================================\n');

fprintf('Selected WITHOUT using Zp/Zc:\n');
fprintf('T = %.2f\n',bestT);
fprintf('n = %.2f\n\n',bestN);


fprintf('Measured OSI recovery:\n');

fprintf( ...
    'Vector OSI: rho = %.3f, p = %.3g\n', ...
    rBest,pBest);


valid = ...
    isfinite(best_NL_peakOSI) & ...
    isfinite(measuredPeakOSI_clip);

[rBestPeak,pBestPeak] = corr( ...
    best_NL_peakOSI(valid), ...
    measuredPeakOSI_clip(valid), ...
    'Type','Spearman');


fprintf( ...
    'Peak OSI:   rho = %.3f, p = %.3g\n', ...
    rBestPeak,pBestPeak);


fprintf('\nMedian Rorth/Rpref:\n');

fprintf( ...
    'Measured      = %.3f\n', ...
    median(measuredOrthPref,'omitnan'));

fprintf( ...
    'Linear STA    = %.3f\n', ...
    median(ratio_direct,'omitnan'));

fprintf( ...
    'Nonlinear STA = %.3f\n', ...
    median(best_NL_orthPref,'omitnan'));


fprintf('\nPlaid selectivity:\n');

fprintf( ...
    'Vector OSI vs Zc: rho = %.3f, p = %.3g\n', ...
    rBestZc,pBestZc);

fprintf( ...
    'Vector OSI vs Zp: rho = %.3f, p = %.3g\n', ...
    rBestZp,pBestZp);

fprintf( ...
    'Peak OSI vs Zc:   rho = %.3f, p = %.3g\n', ...
    rPeakBestZc,pPeakBestZc);

fprintf( ...
    'Peak OSI vs Zp:   rho = %.3f, p = %.3g\n', ...
    rPeakBestZp,pPeakBestZp);

fprintf('============================================================\n');
%% ========================================================================
% LOCAL FUNCTION
%
% Rotated 2D Gaussian used by the paper-style Fourier fit.
%
% p =
%   1 A
%   2 Aoff
%   3 x0
%   4 y0
%   5 sigmaU
%   6 sigmaV
%   7 phi
% ========================================================================

function z = gaussian2D_rotated(p,XY)

    A      = p(1);
    Aoff   = p(2);

    x0     = p(3);
    y0     = p(4);

    sigmaU = p(5);
    sigmaV = p(6);

    phi    = p(7);


    x = XY(:,1);
    y = XY(:,2);


    % Shift to Gaussian center
    dx = x-x0;
    dy = y-y0;


    % Paper coordinate transform
    u = ...
        dx.*cos(phi) + ...
        dy.*sin(phi);

    v = ...
       -dx.*sin(phi) + ...
        dy.*cos(phi);


    z = ...
        A .* exp( ...
        -( ...
        u.^2./(2*sigmaU.^2) + ...
        v.^2./(2*sigmaV.^2))) ...
        + Aoff;

end
