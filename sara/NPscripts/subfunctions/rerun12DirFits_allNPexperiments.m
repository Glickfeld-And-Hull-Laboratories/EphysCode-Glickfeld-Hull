
clear all; close all; clc
baseDir = '\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_staff\home\';
exptloc = 'V1'; %LG

for iexp = [13 18 19 20 21 22 23 24 25 26 27 28 29 30 31]
    
    fprintf(['expt ' num2str(iexp) '\n'])

    [exptStruct] = createExptStruct(iexp,exptloc); % Load relevant times and directories for this experiment
    
    if exptloc == "LG" || iexp > 22
        cd(fullfile(baseDir, exptStruct.loc, 'Analysis', 'Neuropixel', exptStruct.date, 'kilosort4\')) % Navigate to KS_Output folder
    else
        cd(fullfile(baseDir, exptStruct.loc, 'Analysis', 'Neuropixel', exptStruct.date, 'KS_Output\')) % Navigate to KS_Output folder
    end
    
    if iexp < 13
        b = 4;
    else
        b = 5; % What stimulus presentation block to use for RandDirFourPhase analysis?
    end
    
    
    load(fullfile(baseDir, '\sara\Analysis\Neuropixel', [exptStruct.date], [exptStruct.date '_' exptStruct.mouse '_unitStructs.mat']))
    load(fullfile(baseDir, '\sara\Analysis\Neuropixel', [exptStruct.date], [exptStruct.date '_' exptStruct.mouse '_stimStruct.mat']))
    [trialStruct, gratingRespMatrix, gratingRespOFFMatrix, spikeMatForPSTH, resp, base] = createTrialStruct12Dir4Phase(stimStruct, goodUnitStruct, b);     
    
    
    get12Dir4PhaseFits(resp,base,exptStruct,goodUnitStruct,0)

end