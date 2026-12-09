% Compute F0, F1, F1/F0 from binned marmoset spiking response
%
% Inputs
%   - resp_cell : nCells x nDirs x nPhas x 2 x nTrials x nBins (counts per 10 ms bin,
%                 stim window only, i.e. baseline already removed)
%   - iType     : 1 = grating, 2 = plaid
%   - iPhase    : phase index to use (gratings only have phase 1 filled)
% Outputs (each nCells x nDirs)
%   - f0mat, f1mat, f1overf0mat

function [f0mat, f1mat, f1overf0mat] = getF1_marmoset(resp_cell, iType, iPhase)

    stimFreq = 2;        % Hz
    binSize  = 0.01;     % 10 ms bins
    Fs       = 1/binSize;

    nCells = size(resp_cell,1);
    nDirs  = size(resp_cell,2);
    nBins  = size(resp_cell,6);

    % Average across trials -> nCells x nDirs x nBins (same as mouse psthCounts / nTrials)
    psthCounts = mean(resp_cell(:,:,iPhase,iType,:,:), 5, 'omitnan');
    psthCounts = reshape(psthCounts, [nCells nDirs nBins]);
    psthRate   = psthCounts / binSize;                  % spikes/s

    % F0 = mean rate
    f0mat = mean(psthRate, 3);

    % F1 = amplitude of the FFT bin closest to the stimulus frequency
    fftVals = fft(psthRate, [], 3) / nBins;
    f = (0:nBins-1) * (Fs/nBins);
    [~, idx] = min(abs(f - stimFreq));
    f1mat = 2 * abs(fftVals(:,:,idx));

    f1overf0mat = f1mat ./ f0mat;
end