%% TEST_INVIVO_M_COMPONENT_BALANCE
% Test whether measured grating component balance predicts in-vivo plaid
% phase sensitivity.
%
% For each final-criteria cell:
%   A  = grating F0 at the cell's preferred measured direction
%   C1 = grating F0 at PD-60 deg
%   C2 = grating F0 at PD+60 deg
%   M  = min(C1,C2)/A
%
% In a two-component linear phasor model, M exactly equals the normalized
% half-range of the preferred-pattern-direction response across relative
% plaid phase. In vivo this exact identity is not assumed; it is tested.

close all; clearvars; clc;

%% -----------------------------
% Inputs
%% -----------------------------

summaryFile = '\\duhs-user-nc1.dhe.duke.edu\dusom_glickfeldlab\All_Staff\home\sara\Analysis\Neuropixel\CrossOri\randDirFourPhase\CrossOri_randDirFourPhase_summary.mat';
resultsRoot = fullfile(fileparts(mfilename('fullpath')),'lgn_results');
final86Folder = ''; % empty: use newest invivo_dog_sf_final86_* folder

directionsDeg = 0:30:330;
phaseDeg = [0 90 180 270];
componentOffsetSteps = 2; % 2*30 = 60 degrees

% avg_resp_dir_all contains baseline-subtracted F0 and can be negative.
% Linear component amplitudes cannot be negative, so the primary analysis
% rectifies F0 at zero. Signed and shifted alternatives are also exported.
primaryResponseRule = 'rectified';

assert(isfile(summaryFile),'Cannot find %s',summaryFile);
if isempty(final86Folder)
    folders=dir(fullfile(resultsRoot,'invivo_dog_sf_final86_*'));
    folders=folders([folders.isdir]);
    assert(~isempty(folders),'Run run_invivo_dog_sf_final86_analysis first.');
    [~,newest]=max([folders.datenum]);
    final86Folder=fullfile(folders(newest).folder,folders(newest).name);
end

finalResultFile=fullfile(final86Folder,'final86_results.mat');
assert(isfile(finalResultFile),'Cannot find %s',finalResultFile);

summary=load(summaryFile);
prior=load(finalResultFile,'resultTable');
cellIDs=prior.resultTable.cellID;
nCells=numel(cellIDs);
assert(nCells==86,'Expected 86 final cells; found %d.',nCells);

outputDir=fullfile(resultsRoot,['invivo_M_component_balance_' datestr(now,'yyyymmdd_HHMMSS')]);
mkdir(outputDir);

%% -----------------------------
% Allocate measurements
%% -----------------------------

preferredDirectionDeg=nan(nCells,1);
A=nan(nCells,1); C1=nan(nCells,1); C2=nan(nCells,1);
M=nan(nCells,1);
componentMeanRatio=nan(nCells,1);
componentAsymmetry=nan(nCells,1);
OSI60=nan(nCells,1);

M_signed=nan(nCells,1);
M_shifted=nan(nCells,1);
M_fitted=nan(nCells,1);

plaidF0Baseline=nan(nCells,1);
plaidF0HalfRange=nan(nCells,1);
plaidF0Harmonic=nan(nCells,1);

localLMean=nan(nCells,1);
localLRange=nan(nCells,1);
localLHalfRange=nan(nCells,1);
localLSwitches=false(nCells,1);
localLSwitchingDepth=zeros(nCells,1);

deltaZMean=nan(nCells,1);
deltaZHalfRange=nan(nCells,1);
deltaZHarmonic=nan(nCells,1);

gratingCurves=nan(nCells,12);
plaidPDCurves=nan(nCells,4);
localLCurves=nan(nCells,4);

%% -----------------------------
% Cell-by-cell extraction
%% -----------------------------

for row=1:nCells
    cellID=cellIDs(row);

    gratingSigned=squeeze(summary.avg_resp_dir_all(cellID,:,1,1,1));
    gratingSigned=gratingSigned(:)';
    if any(~isfinite(gratingSigned)), continue; end
    [~,pdIndex]=max(gratingSigned);
    c1Index=wrapIndex(pdIndex-componentOffsetSteps,numel(directionsDeg));
    c2Index=wrapIndex(pdIndex+componentOffsetSteps,numel(directionsDeg));
    preferredDirectionDeg(row)=directionsDeg(pdIndex);
    gratingCurves(row,:)=gratingSigned;

    % Primary nonnegative response-amplitude definition.
    gratingRectified=max(gratingSigned,0);
    Arow=gratingRectified(pdIndex);
    C1row=gratingRectified(c1Index);
    C2row=gratingRectified(c2Index);
    A(row)=Arow; C1(row)=C1row; C2(row)=C2row;
    if Arow>eps
        M(row)=min(C1row,C2row)/Arow;
        componentMeanRatio(row)=mean([C1row C2row])/Arow;
        componentAsymmetry(row)=abs(C1row-C2row)/(C1row+C2row+eps);
        OSI60(row)=(Arow-mean([C1row C2row]))/(Arow+mean([C1row C2row])+eps);
    end

    % Sensitivity analyses for baseline handling.
    Asigned=gratingSigned(pdIndex);
    if Asigned>eps
        M_signed(row)=min(gratingSigned(c1Index),gratingSigned(c2Index))/Asigned;
    end
    shifted=gratingSigned-min(gratingSigned);
    if shifted(pdIndex)>eps
        M_shifted(row)=min(shifted(c1Index),shifted(c2Index))/shifted(pdIndex);
    end

    % Optional smooth grating fit already stored in the summary. Evaluate it
    % at the SAME measured PD and component directions.
    if isfield(summary,'dir_yfit') && size(summary.dir_yfit,2)>=cellID
        fitted=squeeze(summary.dir_yfit(:,cellID));
        fitted=max(fitted(:),0);
        fitDirection=(0:numel(fitted)-1)';
        pd=preferredDirectionDeg(row);
        Af=periodicSample(fitDirection,fitted,pd,360);
        C1f=periodicSample(fitDirection,fitted,pd-60,360);
        C2f=periodicSample(fitDirection,fitted,pd+60,360);
        if Af>eps, M_fitted(row)=min(C1f,C2f)/Af; end
    end

    % Measured plaid F0 at the same measured grating PD.
    plaidDirectionPhase=squeeze(summary.avg_resp_dir_all(cellID,:,:,2,1));
    if size(plaidDirectionPhase,1)~=12
        plaidDirectionPhase=plaidDirectionPhase';
    end
    if any(~isfinite(plaidDirectionPhase(:))), continue; end

    % Apply the same nonnegative amplitude interpretation used for M.
    plaidRectified=max(plaidDirectionPhase,0);
    P=plaidRectified(pdIndex,:);
    componentAverage=(plaidRectified(c1Index,:)+plaidRectified(c2Index,:))/2;
    plaidPDCurves(row,:)=P;

    if Arow>eps
        plaidF0Baseline(row)=mean(P)/Arow;
        plaidF0HalfRange(row)=(max(P)-min(P))/(2*Arow);
        plaidF0Harmonic(row)=harmonicAmplitudeM(P,phaseDeg)/Arow;
    end

    % A local pattern/component index computed from the actual three plaid
    % directions at every phase. Positive: pattern-direction response wins.
    % Negative: average component-direction response wins.
    denominator=P+componentAverage;
    L=nan(1,4);
    usable=denominator>eps;
    L(usable)=(P(usable)-componentAverage(usable))./denominator(usable);
    localLCurves(row,:)=L;
    if sum(isfinite(L))>=3
        localLMean(row)=mean(L,'omitnan');
        localLRange(row)=max(L,[],'omitnan')-min(L,[],'omitnan');
        localLHalfRange(row)=localLRange(row)/2;
        localLSwitches(row)=min(L,[],'omitnan')<0 && max(L,[],'omitnan')>0;
        if localLSwitches(row)
            localLSwitchingDepth(row)=min(max(L,[],'omitnan'),-min(L,[],'omitnan'));
        end
    end

    dz=summary.Zp_all(:,cellID)'-summary.Zc_all(:,cellID)';
    deltaZMean(row)=mean(dz,'omitnan');
    deltaZHalfRange(row)=(max(dz)-min(dz))/2;
    deltaZHarmonic(row)=harmonicAmplitudeM(dz,phaseDeg);
end

valid=isfinite(M)&isfinite(plaidF0HalfRange)&isfinite(localLRange)&isfinite(deltaZHalfRange);
fprintf('Complete M analyses: %d/%d final cells.\n',sum(valid),nCells);

%% -----------------------------
% Save numerical outputs
%% -----------------------------

resultTable=table(cellIDs,valid,preferredDirectionDeg,A,C1,C2,M,M_fitted, ...
    M_signed,M_shifted,componentMeanRatio,componentAsymmetry,OSI60, ...
    plaidF0Baseline,plaidF0HalfRange,plaidF0Harmonic, ...
    localLMean,localLRange,localLHalfRange,localLSwitches,localLSwitchingDepth, ...
    deltaZMean,deltaZHalfRange,deltaZHarmonic);
writetable(resultTable,fullfile(outputDir,'in_vivo_M_metrics.csv'));
save(fullfile(outputDir,'in_vivo_M_results.mat'),'resultTable','gratingCurves', ...
    'plaidPDCurves','localLCurves','phaseDeg','directionsDeg','primaryResponseRule','-v7.3');

%% -----------------------------
% Figure 1: the central M test
%% -----------------------------

figure('Color','w','Position',[40 40 1500 850]);
tiledlayout(2,3,'TileSpacing','compact','Padding','compact');

correlationPanelM(M(valid),plaidF0HalfRange(valid), ...
    'M = min(C_1,C_2)/A','Measured plaid F0 half-range','Response modulation');
correlationPanelM(M(valid),plaidF0Harmonic(valid), ...
    'M = min(C_1,C_2)/A','Measured plaid F0 harmonic','Response modulation');
correlationPanelM(M(valid),localLRange(valid), ...
    'M = min(C_1,C_2)/A','Local P/C full phase range','Local selectivity modulation');
correlationPanelM(M(valid),deltaZHalfRange(valid), ...
    'M = min(C_1,C_2)/A','Z_p-Z_c half-range','Global-template modulation');
correlationPanelM(M(valid),deltaZHarmonic(valid), ...
    'M = min(C_1,C_2)/A','Z_p-Z_c harmonic amplitude','Global-template modulation');
correlationPanelM(plaidF0HalfRange(valid),localLRange(valid), ...
    'Measured plaid F0 half-range','Local P/C full phase range','Response to local selectivity');

sgtitle({'Does measured grating component balance predict in-vivo plaid-phase sensitivity?', ...
    'All quantities are measured responses; no STA or DoG predictor is used'});
saveMFigure(gcf,outputDir,'01_M_primary_test');

%% -----------------------------
% Figure 2: definition and robustness checks
%% -----------------------------

figure('Color','w','Position',[50 50 1500 820]);
tiledlayout(2,3,'TileSpacing','compact','Padding','compact');
correlationPanelM(M(valid),OSI60(valid),'M','OSI-60','Relation between predictors');
correlationPanelM(M(valid),componentAsymmetry(valid),'M','|C_1-C_2|/(C_1+C_2)','Component imbalance');
correlationPanelM(M(valid),M_fitted(valid),'Discrete measured M','Direction-fit M','Sampling robustness');
correlationPanelM(M(valid),M_shifted(valid),'Rectified M','Minimum-shifted M','Baseline robustness');
correlationPanelM(M(valid),M_signed(valid),'Rectified M','Signed M','Why rectification matters');

nexttile;
histogram(M(valid),15); hold on; xline(median(M(valid),'omitnan'),'r-','LineWidth',2);
xlabel('Measured M'); ylabel('Cells'); title(sprintf('n=%d, median %.2f',sum(valid),median(M(valid),'omitnan')));
sgtitle('M definition and response-baseline sensitivity');
saveMFigure(gcf,outputDir,'02_M_robustness');

%% -----------------------------
% Figure 3: baseline versus modulation and switching
%% -----------------------------

figure('Color','w','Position',[70 70 1450 760]);
tiledlayout(2,3,'TileSpacing','compact','Padding','compact');
correlationPanelM(M(valid),localLMean(valid),'M','Mean local P/C index','Baseline selectivity');
correlationPanelM(M(valid),localLRange(valid),'M','Local P/C full range','Selectivity modulation');
correlationPanelM(localLMean(valid),localLRange(valid),'Mean local index','Local index range','Baseline versus modulation');

nexttile;
scatter(M(valid & ~localLSwitches),localLRange(valid & ~localLSwitches),30,[.55 .55 .55],'filled'); hold on
scatter(M(valid & localLSwitches),localLRange(valid & localLSwitches),45,[.85 .2 .2],'filled');
xlabel('M'); ylabel('Local P/C range'); legend('No sign switch','Pattern/component switch','Location','best');
title(sprintf('%d/%d cells cross L=0',sum(valid&localLSwitches),sum(valid)));

correlationPanelM(M(valid),localLSwitchingDepth(valid),'M','Switching depth','Crossing strength');
correlationPanelM(localLRange(valid),deltaZHalfRange(valid),'Local P/C range','Z_p-Z_c half-range','Local versus global');
sgtitle('Modulation magnitude is distinct from actually switching classification');
saveMFigure(gcf,outputDir,'03_M_baseline_switching');

%% -----------------------------
% Figure 4: low-, middle-, and high-M examples
%% -----------------------------

validRows=find(valid);
[~,order]=sort(M(validRows));
exampleRows=validRows(order([1,round(numel(order)/2),numel(order)]));
labels={'Low M','Middle M','High M'};

figure('Color','w','Position',[30 30 1550 920]);
tiledlayout(3,3,'TileSpacing','compact','Padding','compact');
for exampleIndex=1:3
    row=exampleRows(exampleIndex);
    nexttile;
    plot(directionsDeg,max(gratingCurves(row,:),0),'ko-','LineWidth',1.8,'MarkerFaceColor','k'); hold on
    pd=preferredDirectionDeg(row);
    xline(pd,'r-'); xline(mod(pd-60,360),'b:'); xline(mod(pd+60,360),'b:');
    xlim([0 330]); xlabel('Grating direction (deg)'); ylabel('Rectified F0');
    title(sprintf('%s: cell %d, M=%.2f',labels{exampleIndex},cellIDs(row),M(row)));

    nexttile;
    plot(phaseDeg,plaidPDCurves(row,:)/max(A(row),eps),'bo-','LineWidth',2,'MarkerFaceColor','b');
    xticks(phaseDeg); xlabel('Plaid phase (deg)'); ylabel('PD F0 / preferred grating F0');
    title(sprintf('F0 half-range %.2f',plaidF0HalfRange(row)));

    nexttile;
    plot(phaseDeg,localLCurves(row,:),'ko-','LineWidth',2,'MarkerFaceColor','k'); hold on; yline(0,'r:');
    xticks(phaseDeg); ylim([-1 1]); xlabel('Plaid phase (deg)'); ylabel('Local P/C index L');
    title(sprintf('L mean %.2f, range %.2f, switch %d',localLMean(row),localLRange(row),localLSwitches(row)));
end
sgtitle('Measured in-vivo examples: component strength, response modulation, and local classification');
saveMFigure(gcf,outputDir,'04_M_examples');

%% -----------------------------
% Text summary
%% -----------------------------

fileID=fopen(fullfile(outputDir,'M_summary.txt'),'w');
fprintf(fileID,'In-vivo measured component-balance analysis\n');
fprintf(fileID,'Final cells: %d; complete cases: %d\n',nCells,sum(valid));
fprintf(fileID,'Primary response rule: %s\n',primaryResponseRule);
writeMCorr(fileID,'M vs measured plaid F0 half-range',M(valid),plaidF0HalfRange(valid));
writeMCorr(fileID,'M vs measured plaid F0 harmonic',M(valid),plaidF0Harmonic(valid));
writeMCorr(fileID,'M vs local P/C full range',M(valid),localLRange(valid));
writeMCorr(fileID,'M vs Zp-Zc half-range',M(valid),deltaZHalfRange(valid));
writeMCorr(fileID,'M vs Zp-Zc harmonic',M(valid),deltaZHarmonic(valid));
fprintf(fileID,'Cells crossing local L=0: %d/%d\n',sum(valid&localLSwitches),sum(valid));
fclose(fileID);

fprintf('Finished. Results saved to:\n%s\n',outputDir);

%% ========================================================================
% Local functions
%% ========================================================================

function index=wrapIndex(index,n)
index=mod(index-1,n)+1;
end

function value=periodicSample(x,y,query,period)
x=x(:); y=y(:); query=mod(query,period);
xExtended=[x-period;x;x+period]; yExtended=[y;y;y];
value=interp1(xExtended,yExtended,query,'linear');
end

function amplitude=harmonicAmplitudeM(response,phaseDeg)
response=response(:); phaseDeg=phaseDeg(:);
keep=isfinite(response)&isfinite(phaseDeg);
if sum(keep)<3, amplitude=NaN; return; end
X=[ones(sum(keep),1),cosd(phaseDeg(keep)),sind(phaseDeg(keep))];
b=X\response(keep); amplitude=hypot(b(2),b(3));
end

function correlationPanelM(x,y,xLabelText,yLabelText,titlePrefix)
nexttile; x=x(:); y=y(:); keep=isfinite(x)&isfinite(y);
scatter(x(keep),y(keep),32,'filled','MarkerFaceAlpha',.48); hold on
if sum(keep)>=3 && range(x(keep))>eps
    p=polyfit(x(keep),y(keep),1); xx=linspace(min(x(keep)),max(x(keep)),100);
    plot(xx,polyval(p,xx),'k-','LineWidth',1.8);
end
xlabel(xLabelText); ylabel(yLabelText);
if sum(keep)>=3
    [r,pValue]=corr(x(keep),y(keep));
    title(sprintf('%s; r=%.2f, p=%.3g, n=%d',titlePrefix,r,pValue,sum(keep)));
else
    title([titlePrefix '; insufficient data']);
end
end

function saveMFigure(fig,outputDir,name)
exportgraphics(fig,fullfile(outputDir,[name '.png']),'Resolution',220);
savefig(fig,fullfile(outputDir,[name '.fig']));
end

function writeMCorr(fileID,label,x,y)
x=x(:); y=y(:); keep=isfinite(x)&isfinite(y);
if sum(keep)<3
    fprintf(fileID,'%s: insufficient data\n',label); return
end
[r,p]=corr(x(keep),y(keep));
fprintf(fileID,'%s: r=%.5f, p=%.5g, n=%d\n',label,r,p,sum(keep));
end
