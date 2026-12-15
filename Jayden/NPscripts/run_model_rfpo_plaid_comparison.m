clear; close all; clc

% Reproduce the four in-vivo-style comparisons with the LGN model.
% RF PO is estimated independently from the signed spatial RF at the
% stimulus SF. Spike PD is estimated from the model grating F1 tuning.

rng(20261023)
nCells=120; maxCandidates=20000; nc=12; corticalThreshold=.05;
SF=.05; tau=.20; lagOverLambda=.10; lagAxisDeg=0;
% Size is now specified as a 4-sigma equivalent RF diameter. The sampled
% population therefore spans 20%-100% of one grating wavelength.
rfDiameterOverLambdaRange=[.20 1.00]; aspectRatio=[1 3]; offsetOverSigma=[0 2];
minimumDSI=.5; minimumOSI=.3; wavelength=1/SF;

% Match the experimental RF sampling. Change these if the STA dimensions
% differ; coordinates and SF remain in degrees and cycles/degree.
pixelSizeDeg=2; rfPixels=[20 20]; afferentKernelSigmaDeg=1.2;

cellNumber=nan(nCells,1); rfPODeg=nan(nCells,1); rfDirectionDeg=nan(nCells,1);
spikePDDeg=nan(nCells,1); directionDifferenceDeg=nan(nCells,1);
gaborPODeg=nan(nCells,1); gaborDirectionDeg=nan(nCells,1); gaborDirectionDifferenceDeg=nan(nCells,1);
dogPODeg=nan(nCells,1); dogDirectionDeg=nan(nCells,1); dogDirectionDifferenceDeg=nan(nCells,1);
gaborFitR2=nan(nCells,1); dogFitR2=nan(nCells,1);
deltaZBaseline=nan(nCells,1); deltaZAmplitude=nan(nCells,1);
rfPlaidBaseline=nan(nCells,1); rfPlaidAmplitude=nan(nCells,1);
spikePlaidBaseline=nan(nCells,1); spikePlaidAmplitude=nan(nCells,1);
rfPlaidVmBaseline=nan(nCells,1); rfPlaidVmAmplitude=nan(nCells,1);
spikePlaidVmBaseline=nan(nCells,1); spikePlaidVmAmplitude=nan(nCells,1);
gaborPlaidBaseline=nan(nCells,1); gaborPlaidAmplitude=nan(nCells,1);
dogPlaidBaseline=nan(nCells,1); dogPlaidAmplitude=nan(nCells,1);
gaborPlaidVmBaseline=nan(nCells,1); gaborPlaidVmAmplitude=nan(nCells,1);
dogPlaidVmBaseline=nan(nCells,1); dogPlaidVmAmplitude=nan(nCells,1);
% Keep the observed max-min ranges as a definition-independent check.
deltaZObservedRange=nan(nCells,1);
rfPlaidObservedRange=nan(nCells,1); spikePlaidObservedRange=nan(nCells,1);
rfPlaidVmObservedRange=nan(nCells,1); spikePlaidVmObservedRange=nan(nCells,1);
osiUsed=nan(nCells,1); dsiUsed=nan(nCells,1); accepted=0;
nominalDiameterOverLambda=nan(nCells,1); majorDiameterOverLambda=nan(nCells,1);
mapDiameterOverLambda=nan(nCells,1); RFStore=cell(nCells,1); responseStore=cell(nCells,1);

for candidate=1:maxCandidates
    sampledDiameter=rfDiameterOverLambdaRange(1)+diff(rfDiameterOverLambdaRange)*rand;
    equivalentSigma=.25*wavelength*sampledDiameter;
    ar=aspectRatio(1)+diff(aspectRatio)*rand;
    sx=equivalentSigma/sqrt(ar); sy=equivalentSigma*sqrt(ar);
    offset=min(equivalentSigma*(offsetOverSigma(1)+diff(offsetOverSigma)*rand),4*sx);

    [~,response,info]=lgncompare_single_onoff_matched_orientedtranslation_v1( ...
        sx,sy,nc,corticalThreshold,[offset 0],tau, ...
        lagOverLambda*wavelength,lagAxisDeg,true);

    [peakResponse,spikeIndex]=max(response.f1);
    nullIndex=mod(spikeIndex-1+numel(info.orisDeg)/2,numel(info.orisDeg))+1;
    dsi=(peakResponse-response.f1(nullIndex))/max(peakResponse+response.f1(nullIndex),eps);
    osi=real(response.os);
    if dsi<=minimumDSI || osi<=minimumOSI, continue; end

    % Construct the signed, experimentally sampled RF matrix.
    [RF,xgrid,ygrid]=make_signed_rf(info,pixelSizeDeg,rfPixels,afferentKernelSigmaDeg);

    % Evaluate all RF representations at the same stimulus SF and on the
    % same fine orientation grid. Only the subsequent extraction of model
    % plaid responses is mapped to the nearest simulated direction.
    orientationCandidates=0:1:179;
    rfEnergy=rf_fourier_tuning(RF,xgrid,ygrid,orientationCandidates,SF);
    [~,rfOrientationIndex]=max(rfEnergy);
    rfPO=orientationCandidates(rfOrientationIndex);

    % Fit two continuous RF descriptions. Gabor represents an oriented,
    % alternating RF; the nonconcentric DoG represents displaced positive
    % and negative Gaussian subregions. PO is still read from each fitted
    % map at the actual stimulus SF, so all three methods are comparable.
    [gaborRF,gaborR2]=fit_gabor_rf(RF,xgrid,ygrid,rfPO,SF);
    [dogRF,dogR2]=fit_nonconcentric_dog_rf(RF,xgrid,ygrid);
    gaborEnergy=rf_fourier_tuning(gaborRF,xgrid,ygrid,orientationCandidates,SF);
    dogEnergy=rf_fourier_tuning(dogRF,xgrid,ygrid,orientationCandidates,SF);
    [~,gaborOrientationIndex]=max(gaborEnergy); gaborPO=orientationCandidates(gaborOrientationIndex);
    [~,dogOrientationIndex]=max(dogEnergy); dogPO=orientationCandidates(dogOrientationIndex);

    % A static RF gives orientation, not direction. Resolve the two possible
    % directions using the larger simulated grating response.
    firstDirection=nearest_direction(info.orisDeg,rfPO);
    secondDirection=nearest_direction(info.orisDeg,mod(rfPO+180,360));
    if response.f1(firstDirection)>=response.f1(secondDirection)
        rfDirectionIndex=firstDirection;
    else
        rfDirectionIndex=secondDirection;
    end
    gaborDirectionIndex=resolve_rf_direction(gaborPO,info.orisDeg,response.f1);
    dogDirectionIndex=resolve_rf_direction(dogPO,info.orisDeg,response.f1);

    dz=response.Zp-response.Zc;
    [dzBase,dzAmp,dzRange]=phase_summary(dz,info.plaidPhasesDeg);
    % Match the in-vivo analysis: at every plaid phase, express the plaid
    % response relative to the grating response at the same tested direction.
    % The resulting baseline is a dimensionless plaid/grating response ratio.
    rfPlaidNormalized=response.pf1(:,rfDirectionIndex)/max(response.f1(rfDirectionIndex),eps);
    spikePlaidNormalized=response.pf1(:,spikeIndex)/max(response.f1(spikeIndex),eps);
    rfPlaidVmNormalized=response.pf1v(:,rfDirectionIndex)/max(response.f1v(rfDirectionIndex),eps);
    spikePlaidVmNormalized=response.pf1v(:,spikeIndex)/max(response.f1v(spikeIndex),eps);
    gaborPlaidNormalized=response.pf1(:,gaborDirectionIndex)/max(response.f1(gaborDirectionIndex),eps);
    dogPlaidNormalized=response.pf1(:,dogDirectionIndex)/max(response.f1(dogDirectionIndex),eps);
    gaborPlaidVmNormalized=response.pf1v(:,gaborDirectionIndex)/max(response.f1v(gaborDirectionIndex),eps);
    dogPlaidVmNormalized=response.pf1v(:,dogDirectionIndex)/max(response.f1v(dogDirectionIndex),eps);

    [rfBase,rfAmp,rfRange]=phase_summary(rfPlaidNormalized,info.plaidPhasesDeg);
    [spikeBase,spikeAmp,spikeRange]=phase_summary(spikePlaidNormalized,info.plaidPhasesDeg);
    [rfVmBase,rfVmAmp,rfVmRange]=phase_summary(rfPlaidVmNormalized,info.plaidPhasesDeg);
    [spikeVmBase,spikeVmAmp,spikeVmRange]=phase_summary(spikePlaidVmNormalized,info.plaidPhasesDeg);
    [gaborBase,gaborAmp]=phase_summary(gaborPlaidNormalized,info.plaidPhasesDeg);
    [dogBase,dogAmp]=phase_summary(dogPlaidNormalized,info.plaidPhasesDeg);
    [gaborVmBase,gaborVmAmp]=phase_summary(gaborPlaidVmNormalized,info.plaidPhasesDeg);
    [dogVmBase,dogVmAmp]=phase_summary(dogPlaidVmNormalized,info.plaidPhasesDeg);

    accepted=accepted+1; cellNumber(accepted)=accepted;
    rfPODeg(accepted)=rfPO; rfDirectionDeg(accepted)=info.orisDeg(rfDirectionIndex);
    spikePDDeg(accepted)=info.orisDeg(spikeIndex);
    directionDifferenceDeg(accepted)=circular_difference(rfDirectionDeg(accepted),spikePDDeg(accepted));
    gaborPODeg(accepted)=gaborPO; gaborDirectionDeg(accepted)=info.orisDeg(gaborDirectionIndex);
    dogPODeg(accepted)=dogPO; dogDirectionDeg(accepted)=info.orisDeg(dogDirectionIndex);
    gaborDirectionDifferenceDeg(accepted)=circular_difference(gaborDirectionDeg(accepted),spikePDDeg(accepted));
    dogDirectionDifferenceDeg(accepted)=circular_difference(dogDirectionDeg(accepted),spikePDDeg(accepted));
    gaborFitR2(accepted)=gaborR2; dogFitR2(accepted)=dogR2;
    deltaZBaseline(accepted)=dzBase; deltaZAmplitude(accepted)=dzAmp;
    deltaZObservedRange(accepted)=dzRange;
    rfPlaidBaseline(accepted)=rfBase; rfPlaidAmplitude(accepted)=rfAmp;
    spikePlaidBaseline(accepted)=spikeBase; spikePlaidAmplitude(accepted)=spikeAmp;
    rfPlaidObservedRange(accepted)=rfRange; spikePlaidObservedRange(accepted)=spikeRange;
    rfPlaidVmBaseline(accepted)=rfVmBase; rfPlaidVmAmplitude(accepted)=rfVmAmp;
    spikePlaidVmBaseline(accepted)=spikeVmBase; spikePlaidVmAmplitude(accepted)=spikeVmAmp;
    gaborPlaidBaseline(accepted)=gaborBase; gaborPlaidAmplitude(accepted)=gaborAmp;
    dogPlaidBaseline(accepted)=dogBase; dogPlaidAmplitude(accepted)=dogAmp;
    gaborPlaidVmBaseline(accepted)=gaborVmBase; gaborPlaidVmAmplitude(accepted)=gaborVmAmp;
    dogPlaidVmBaseline(accepted)=dogVmBase; dogPlaidVmAmplitude(accepted)=dogVmAmp;
    rfPlaidVmObservedRange(accepted)=rfVmRange; spikePlaidVmObservedRange(accepted)=spikeVmRange;
    osiUsed(accepted)=osi; dsiUsed(accepted)=dsi;
    nominalDiameterOverLambda(accepted)=4*equivalentSigma/wavelength;
    majorDiameterOverLambda(accepted)=4*max(sx,sy)/wavelength;
    mapDiameterOverLambda(accepted)=weighted_map_diameter(RF,xgrid,ygrid)/wavelength;
    RFStore{accepted}=struct('RF',RF,'gaborRF',gaborRF,'dogRF',dogRF,'x',xgrid,'y',ygrid, ...
        'fourierOrientation',orientationCandidates,'fourierEnergy',rfEnergy, ...
        'gaborEnergy',gaborEnergy,'dogEnergy',dogEnergy);
    responseStore{accepted}=struct('response',response,'info',info,'rfDirectionIndex',rfDirectionIndex, ...
        'gaborDirectionIndex',gaborDirectionIndex,'dogDirectionIndex',dogDirectionIndex,'spikeIndex',spikeIndex);
    if accepted==nCells, break; end
end

names=who;
for j=1:numel(names)
    v=eval(names{j});
    if isnumeric(v) && iscolumn(v) && numel(v)==nCells
        eval([names{j} '=' names{j} '(1:accepted);'])
    end
end

T=table(cellNumber,rfPODeg,rfDirectionDeg,spikePDDeg,directionDifferenceDeg, ...
    deltaZBaseline,deltaZAmplitude,rfPlaidBaseline,rfPlaidAmplitude, ...
    spikePlaidBaseline,spikePlaidAmplitude,rfPlaidVmBaseline,rfPlaidVmAmplitude, ...
    spikePlaidVmBaseline,spikePlaidVmAmplitude,osiUsed,dsiUsed);
T.DeltaZObservedRange=deltaZObservedRange;
T.RFPlaidObservedRange=rfPlaidObservedRange;
T.SpikePlaidObservedRange=spikePlaidObservedRange;
T.RFPlaidVmObservedRange=rfPlaidVmObservedRange;
T.SpikePlaidVmObservedRange=spikePlaidVmObservedRange;
T.GaborPODeg=gaborPODeg; T.GaborDirectionDeg=gaborDirectionDeg;
T.GaborDirectionDifferenceDeg=gaborDirectionDifferenceDeg; T.GaborFitR2=gaborFitR2;
T.DoGPODeg=dogPODeg; T.DoGDirectionDeg=dogDirectionDeg;
T.DoGDirectionDifferenceDeg=dogDirectionDifferenceDeg; T.DoGFitR2=dogFitR2;
T.GaborPlaidBaseline=gaborPlaidBaseline; T.GaborPlaidPeakToTrough=gaborPlaidAmplitude;
T.DoGPlaidBaseline=dogPlaidBaseline; T.DoGPlaidPeakToTrough=dogPlaidAmplitude;
T.GaborPlaidVmBaseline=gaborPlaidVmBaseline; T.GaborPlaidVmPeakToTrough=gaborPlaidVmAmplitude;
T.DoGPlaidVmBaseline=dogPlaidVmBaseline; T.DoGPlaidVmPeakToTrough=dogPlaidVmAmplitude;
T.NominalEquivalentDiameterOverLambda=nominalDiameterOverLambda;
T.MajorAxisDiameterOverLambda=majorDiameterOverLambda;
T.MeasuredMapDiameterOverLambda=mapDiameterOverLambda;

stamp=datestr(now,'yyyymmdd_HHMMSS');
out=fullfile('lgn_results',['rfpo_plaid_comparison_' stamp]); mkdir(out)
writetable(T,fullfile(out,'cell_metrics.csv'))

Sspike=make_report_figure(deltaZAmplitude,deltaZBaseline, ...
    rfPlaidAmplitude,rfPlaidBaseline,spikePlaidAmplitude,spikePlaidBaseline, ...
    'Grating-normalized post-threshold LGN output');
exportgraphics(gcf,fullfile(out,'rfpo_vs_spikepd_postthreshold.png'),'Resolution',300)
exportgraphics(gcf,fullfile(out,'rfpo_vs_spikepd_postthreshold.pdf'),'ContentType','vector')
savefig(gcf,fullfile(out,'rfpo_vs_spikepd_postthreshold.fig'))

SgaborSpike=make_report_figure(deltaZAmplitude,deltaZBaseline, ...
    gaborPlaidAmplitude,gaborPlaidBaseline,spikePlaidAmplitude,spikePlaidBaseline, ...
    'Gabor-fit PO: grating-normalized post-threshold LGN output');
exportgraphics(gcf,fullfile(out,'gaborpo_vs_spikepd_postthreshold.png'),'Resolution',300)
exportgraphics(gcf,fullfile(out,'gaborpo_vs_spikepd_postthreshold.pdf'),'ContentType','vector')
savefig(gcf,fullfile(out,'gaborpo_vs_spikepd_postthreshold.fig'))

SdogSpike=make_report_figure(deltaZAmplitude,deltaZBaseline, ...
    dogPlaidAmplitude,dogPlaidBaseline,spikePlaidAmplitude,spikePlaidBaseline, ...
    'Nonconcentric-DoG PO: grating-normalized post-threshold LGN output');
exportgraphics(gcf,fullfile(out,'dogpo_vs_spikepd_postthreshold.png'),'Resolution',300)
exportgraphics(gcf,fullfile(out,'dogpo_vs_spikepd_postthreshold.pdf'),'ContentType','vector')
savefig(gcf,fullfile(out,'dogpo_vs_spikepd_postthreshold.fig'))

Svm=make_report_figure(deltaZAmplitude,deltaZBaseline, ...
    rfPlaidVmAmplitude,rfPlaidVmBaseline,spikePlaidVmAmplitude,spikePlaidVmBaseline, ...
    'Grating-normalized pre-cortical-threshold feedforward signal');
exportgraphics(gcf,fullfile(out,'rfpo_vs_spikepd_prethreshold.png'),'Resolution',300)
exportgraphics(gcf,fullfile(out,'rfpo_vs_spikepd_prethreshold.pdf'),'ContentType','vector')
savefig(gcf,fullfile(out,'rfpo_vs_spikepd_prethreshold.fig'))

SgaborVm=make_report_figure(deltaZAmplitude,deltaZBaseline, ...
    gaborPlaidVmAmplitude,gaborPlaidVmBaseline,spikePlaidVmAmplitude,spikePlaidVmBaseline, ...
    'Gabor-fit PO: grating-normalized pre-threshold feedforward signal');
exportgraphics(gcf,fullfile(out,'gaborpo_vs_spikepd_prethreshold.png'),'Resolution',300)
exportgraphics(gcf,fullfile(out,'gaborpo_vs_spikepd_prethreshold.pdf'),'ContentType','vector')
savefig(gcf,fullfile(out,'gaborpo_vs_spikepd_prethreshold.fig'))

SdogVm=make_report_figure(deltaZAmplitude,deltaZBaseline, ...
    dogPlaidVmAmplitude,dogPlaidVmBaseline,spikePlaidVmAmplitude,spikePlaidVmBaseline, ...
    'Nonconcentric-DoG PO: grating-normalized pre-threshold feedforward signal');
exportgraphics(gcf,fullfile(out,'dogpo_vs_spikepd_prethreshold.png'),'Resolution',300)
exportgraphics(gcf,fullfile(out,'dogpo_vs_spikepd_prethreshold.pdf'),'ContentType','vector')
savefig(gcf,fullfile(out,'dogpo_vs_spikepd_prethreshold.fig'))

writetable(Sspike,fullfile(out,'correlations_postthreshold.csv'))
writetable(Svm,fullfile(out,'correlations_prethreshold.csv'))
writetable(SgaborSpike,fullfile(out,'correlations_gabor_postthreshold.csv'))
writetable(SdogSpike,fullfile(out,'correlations_dog_postthreshold.csv'))
writetable(SgaborVm,fullfile(out,'correlations_gabor_prethreshold.csv'))
writetable(SdogVm,fullfile(out,'correlations_dog_prethreshold.csv'))

% Directly compare the fitted peak-to-trough definition with max-min.
make_amplitude_definition_figure(deltaZAmplitude,deltaZObservedRange, ...
    rfPlaidAmplitude,rfPlaidObservedRange,spikePlaidAmplitude,spikePlaidObservedRange)
exportgraphics(gcf,fullfile(out,'amplitude_definition_check.png'),'Resolution',300)
exportgraphics(gcf,fullfile(out,'amplitude_definition_check.pdf'),'ContentType','vector')
savefig(gcf,fullfile(out,'amplitude_definition_check.fig'))

% Directly show whether either continuous RF fit improves PO recovery and
% the prediction of plaid baseline/modulation.
SfitPost=make_fit_comparison_figure(deltaZAmplitude,deltaZBaseline, ...
    spikePlaidAmplitude,spikePlaidBaseline, ...
    rfPlaidAmplitude,rfPlaidBaseline,gaborPlaidAmplitude,gaborPlaidBaseline, ...
    dogPlaidAmplitude,dogPlaidBaseline,directionDifferenceDeg, ...
    gaborDirectionDifferenceDeg,dogDirectionDifferenceDeg,gaborFitR2,dogFitR2, ...
    'Post-threshold RF representation comparison');
exportgraphics(gcf,fullfile(out,'raw_gabor_dog_prediction_postthreshold.png'),'Resolution',300)
exportgraphics(gcf,fullfile(out,'raw_gabor_dog_prediction_postthreshold.pdf'),'ContentType','vector')
savefig(gcf,fullfile(out,'raw_gabor_dog_prediction_postthreshold.fig'))
writetable(SfitPost,fullfile(out,'raw_gabor_dog_correlations_postthreshold.csv'))

SfitVm=make_fit_comparison_figure(deltaZAmplitude,deltaZBaseline, ...
    spikePlaidVmAmplitude,spikePlaidVmBaseline, ...
    rfPlaidVmAmplitude,rfPlaidVmBaseline,gaborPlaidVmAmplitude,gaborPlaidVmBaseline, ...
    dogPlaidVmAmplitude,dogPlaidVmBaseline,directionDifferenceDeg, ...
    gaborDirectionDifferenceDeg,dogDirectionDifferenceDeg,gaborFitR2,dogFitR2, ...
    'Pre-threshold RF representation comparison');
exportgraphics(gcf,fullfile(out,'raw_gabor_dog_prediction_prethreshold.png'),'Resolution',300)
exportgraphics(gcf,fullfile(out,'raw_gabor_dog_prediction_prethreshold.pdf'),'ContentType','vector')
savefig(gcf,fullfile(out,'raw_gabor_dog_prediction_prethreshold.fig'))
writetable(SfitVm,fullfile(out,'raw_gabor_dog_correlations_prethreshold.csv'))

make_size_figure(nominalDiameterOverLambda,majorDiameterOverLambda,mapDiameterOverLambda,wavelength)
exportgraphics(gcf,fullfile(out,'population_rf_size.png'),'Resolution',300)
exportgraphics(gcf,fullfile(out,'population_rf_size.pdf'),'ContentType','vector')
savefig(gcf,fullfile(out,'population_rf_size.fig'))

make_example_cells(RFStore,responseStore,nominalDiameterOverLambda, ...
    deltaZBaseline,deltaZAmplitude,rfPlaidBaseline,rfPlaidAmplitude,SF,wavelength,out)
make_fft_mechanism_examples(RFStore,responseStore,nominalDiameterOverLambda,SF,wavelength,out)
make_rf_fit_examples(RFStore,responseStore,nominalDiameterOverLambda,out)

save(fullfile(out,'results.mat'),'T','Sspike','Svm','SgaborSpike','SdogSpike', ...
    'SgaborVm','SdogVm','SfitPost','SfitVm', ...
    'SF','pixelSizeDeg','rfPixels', ...
    'afferentKernelSigmaDeg','RFStore','responseStore')
fprintf('Accepted %d cells. No cells were excluded by RF/spiking PO agreement.\n',accepted)
fprintf('Amplitude is fitted peak-to-trough (twice the previous semi-amplitude).\n')
fprintf('Saved %s\n',out)
disp(Sspike)

function [RF,xgrid,ygrid]=make_signed_rf(info,pixelSizeDeg,rfPixels,kernelSigma)
nx=rfPixels(2); ny=rfPixels(1);
xgrid=((1:nx)-(nx+1)/2)*pixelSizeDeg;
ygrid=((1:ny)-(ny+1)/2)*pixelSizeDeg;
[X,Y]=meshgrid(xgrid,ygrid); RF=zeros(ny,nx);
x=[info.xs info.xsLagged info.xsoff info.xsoffLagged];
y=[info.ys info.ysLagged info.ysoff info.ysoffLagged];
w=[ones(size(info.xs)) ones(size(info.xsLagged)) -ones(size(info.xsoff)) -ones(size(info.xsoffLagged))];
for j=1:numel(x)
    RF=RF+w(j)*exp(-((X-x(j)).^2+(Y-y(j)).^2)/(2*kernelSigma^2));
end
RF=RF-mean(RF(:));
end

function energy=rf_fourier_tuning(RF,xgrid,ygrid,orientationsDeg,SF)
[X,Y]=meshgrid(xgrid,ygrid); energy=zeros(size(orientationsDeg));
for j=1:numel(orientationsDeg)
    % Grating direction is the spatial wavevector direction. Its bars are
    % perpendicular to this axis; this convention matches the model oris.
    phase=2*pi*SF*(X*cosd(orientationsDeg(j))+Y*sind(orientationsDeg(j)));
    coefficient=sum(RF(:).*exp(-1i*phase(:)));
    energy(j)=abs(coefficient);
end
end

function index=nearest_direction(directionsDeg,targetDeg)
distance=abs(mod(directionsDeg-targetDeg+180,360)-180);
[~,index]=min(distance);
end

function d=circular_difference(a,b)
d=abs(mod(a-b+180,360)-180);
end

function index=resolve_rf_direction(poDeg,directionsDeg,gratingResponse)
% A static spatial RF supplies an orientation. Resolve its 180-degree
% ambiguity using the model's two opposite grating responses.
first=nearest_direction(directionsDeg,poDeg);
second=nearest_direction(directionsDeg,mod(poDeg+180,360));
if gratingResponse(first)>=gratingResponse(second), index=first; else, index=second; end
end

function [fitRF,R2]=fit_gabor_rf(RF,xgrid,ygrid,initialPO,initialSF)
% Unconstrained least-squares Gabor fit using base-MATLAB fminsearch.
% Positive parameters are represented in log units. Several phase/
% orientation starts reduce dependence on a single local optimum.
[X,Y]=meshgrid(xgrid,ygrid);
w=abs(RF); den=sum(w(:));
if den<=eps, fitRF=zeros(size(RF)); R2=NaN; return; end
cx=sum(w(:).*X(:))/den; cy=sum(w(:).*Y(:))/den;
span=max([max(xgrid)-min(xgrid) max(ygrid)-min(ygrid)]);
sigma0=max(span/6,mean([mean(diff(xgrid)) mean(diff(ygrid))]));
amp0=2*std(RF(:)); offset0=mean(RF(:));
thetaStarts=deg2rad([initialPO mod(initialPO+90,180)]);
phaseStarts=[0 pi/2]; bestLoss=Inf; bestP=[];
options=optimset('Display','off','MaxIter',900,'MaxFunEvals',4500,'TolX',1e-7,'TolFun',1e-9);
for a=1:numel(thetaStarts)
    for b=1:numel(phaseStarts)
        p0=[offset0 amp0 cx cy log(sigma0) log(sigma0) log(max(initialSF,1e-4)) thetaStarts(a) phaseStarts(b)];
        [p,loss]=fminsearch(@(q)gabor_loss(q,RF,X,Y,xgrid,ygrid),p0,options);
        if loss<bestLoss, bestLoss=loss; bestP=p; end
    end
end
fitRF=gabor_from_parameters(bestP,X,Y);
R2=fit_r_squared(RF,fitRF);
end

function loss=gabor_loss(p,RF,X,Y,xgrid,ygrid)
fitRF=gabor_from_parameters(p,X,Y);
loss=mean((RF(:)-fitRF(:)).^2)/max(var(RF(:),1),eps);
sx=exp(p(5)); sy=exp(p(6)); frequency=exp(p(7));
pixel=min([abs(mean(diff(xgrid))) abs(mean(diff(ygrid)))]);
span=max([max(xgrid)-min(xgrid) max(ygrid)-min(ygrid)]);
nyquist=1/(2*pixel);
% Soft biological/numerical limits prevent degenerate one-pixel or
% nearly constant solutions while leaving the fit continuous.
loss=loss+10*max(0,pixel/2-sx)^2+10*max(0,pixel/2-sy)^2;
loss=loss+10*max(0,sx-2*span)^2+10*max(0,sy-2*span)^2;
loss=loss+10*max(0,frequency-nyquist)^2;
end

function fitRF=gabor_from_parameters(p,X,Y)
offset=p(1); amplitude=p(2); cx=p(3); cy=p(4);
sx=exp(p(5)); sy=exp(p(6)); frequency=exp(p(7)); theta=p(8); phase=p(9);
dx=X-cx; dy=Y-cy;
u=dx*cos(theta)+dy*sin(theta); v=-dx*sin(theta)+dy*cos(theta);
fitRF=offset+amplitude.*exp(-.5*((u./sx).^2+(v./sy).^2)).*cos(2*pi*frequency*u+phase);
end

function [fitRF,R2]=fit_nonconcentric_dog_rf(RF,xgrid,ygrid)
% Moment fit of two independently centered anisotropic Gaussian lobes.
% Their difference is a nonconcentric DoG-like signed RF. This avoids
% assuming that ON and OFF share a center, size, or major-axis direction.
[X,Y]=meshgrid(xgrid,ygrid);
positive=max(RF,0); negative=max(-RF,0);
on=gaussian_lobe_from_moments(positive,X,Y,xgrid,ygrid);
off=gaussian_lobe_from_moments(negative,X,Y,xgrid,ygrid);
fitRF=on-off;
% Fit one global scale and offset after the spatial lobe shapes are fixed.
A=[ones(numel(RF),1) fitRF(:)]; coefficient=A\RF(:);
fitRF=coefficient(1)+coefficient(2)*fitRF;
R2=fit_r_squared(RF,fitRF);
end

function lobe=gaussian_lobe_from_moments(weight,X,Y,xgrid,ygrid)
den=sum(weight(:));
if den<=eps, lobe=zeros(size(weight)); return; end
mx=sum(weight(:).*X(:))/den; my=sum(weight(:).*Y(:))/den;
dx=X(:)-mx; dy=Y(:)-my;
C=[sum(weight(:).*dx.^2) sum(weight(:).*dx.*dy); ...
   sum(weight(:).*dx.*dy) sum(weight(:).*dy.^2)]/den;
minimumVariance=(.5*min([abs(mean(diff(xgrid))) abs(mean(diff(ygrid)))]))^2;
[V,D]=eig((C+C')/2); D=diag(max(diag(D),minimumVariance)); C=V*D*V';
Q=[X(:)-mx Y(:)-my]/C;
lobe=reshape(exp(-.5*sum(Q.*[X(:)-mx Y(:)-my],2)),size(weight));
lobe=lobe*max(weight(:));
end

function R2=fit_r_squared(observed,predicted)
sse=sum((observed(:)-predicted(:)).^2);
sst=sum((observed(:)-mean(observed(:))).^2);
R2=1-sse/max(sst,eps);
end

function [baseline,amplitude,observedRange]=phase_summary(values,phasesDeg)
X=[ones(numel(phasesDeg),1) cosd(phasesDeg(:)) sind(phasesDeg(:))];
b=X\values(:);
baseline=b(1);
% Peak-to-trough range of the fitted first harmonic. The old code used
% hypot(b(2),b(3)), which is the baseline-to-peak semi-amplitude.
amplitude=2*hypot(b(2),b(3));
% Raw max-min is exported separately so the fitted and nonparametric
% modulation definitions can be compared rather than conflated.
observedRange=max(values)-min(values);
end

function make_amplitude_definition_figure(dzFit,dzRange,rfFit,rfRange,spikeFit,spikeRange)
figure('Color','w','Position',[100 100 1080 360]);
amplitude_panel(dzFit,dzRange,'Zp-Zc')
subplot(1,3,2); amplitude_scatter(rfFit,rfRange,'RF Fourier PO')
subplot(1,3,3); amplitude_scatter(spikeFit,spikeRange,'Spiking PD')
sgtitle('Modulation definition check','FontWeight','bold')
end

function amplitude_panel(fitted,observed,labelText)
subplot(1,3,1); amplitude_scatter(fitted,observed,labelText)
end

function amplitude_scatter(fitted,observed,labelText)
good=isfinite(fitted)&isfinite(observed); fitted=fitted(good); observed=observed(good);
scatter(fitted,observed,32,[0 .45 .75],'filled'); hold on
limit=max([fitted(:);observed(:)]); plot([0 limit],[0 limit],'k--','LineWidth',1.2)
[r,p]=corr(fitted,observed);
xlabel('Fitted peak-to-trough'); ylabel('Observed max-min')
title(sprintf('%s: r = %.2f, p = %.3g',labelText,r,p),'FontWeight','normal')
axis square; box off; set(gca,'FontSize',11)
end

function S=make_fit_comparison_figure(dzAmp,dzBase,spikeAmp,spikeBase, ...
    rawAmp,rawBase,gaborAmp,gaborBase,dogAmp,dogBase,rawError,gaborError,dogError, ...
    gaborR2,dogR2,figureTitle)
methods={'Raw RF','Gabor fit','Nonconcentric DoG'};
amps={rawAmp,gaborAmp,dogAmp}; bases={rawBase,gaborBase,dogBase};
errors={rawError,gaborError,dogError}; fitR2={nan(size(rawError)),gaborR2,dogR2};
colors=[.15 .45 .75; .75 .3 .2; .25 .65 .4];
figure('Color','w','Position',[50 50 1200 720]);
rSpikeAmp=nan(3,1); pSpikeAmp=nan(3,1); rSpikeBase=nan(3,1); pSpikeBase=nan(3,1);
rDzAmp=nan(3,1); pDzAmp=nan(3,1); rDzBase=nan(3,1); pDzBase=nan(3,1);
medianDirectionError=nan(3,1); matchedFraction=nan(3,1); medianFitR2=nan(3,1);
for j=1:3
    subplot(2,3,j); [rSpikeAmp(j),pSpikeAmp(j)]=method_panel(spikeAmp,amps{j},colors(j,:), ...
        'Spiking-PD peak-to-trough',[methods{j} ' peak-to-trough']);
    subplot(2,3,j+3); [rSpikeBase(j),pSpikeBase(j)]=method_panel(spikeBase,bases{j},colors(j,:), ...
        'Spiking-PD baseline',[methods{j} ' baseline']);
    [rDzAmp(j),pDzAmp(j)]=safe_corr(dzAmp,amps{j});
    [rDzBase(j),pDzBase(j)]=safe_corr(dzBase,bases{j});
    medianDirectionError(j)=median(errors{j},'omitnan');
    matchedFraction(j)=mean(errors{j}<1e-6,'omitnan');
    medianFitR2(j)=median(fitR2{j},'omitnan');
    subplot(2,3,j); title(sprintf('%s: r=%.2f; median |\DeltaPD|=%.0f^\circ', ...
        methods{j},rSpikeAmp(j),medianDirectionError(j)),'FontWeight','normal')
end
sgtitle(figureTitle,'FontWeight','bold')
Method=methods';
S=table(Method,medianDirectionError,matchedFraction,medianFitR2, ...
    rSpikeAmp,pSpikeAmp,rSpikeBase,pSpikeBase,rDzAmp,pDzAmp,rDzBase,pDzBase);
end

function [r,p]=method_panel(x,y,color,xText,yText)
good=isfinite(x)&isfinite(y); x=x(good); y=y(good);
scatter(x,y,30,color,'filled','MarkerFaceAlpha',.75); hold on
[r,p]=safe_corr(x,y);
if numel(x)>=2
    q=polyfit(x,y,1); xx=linspace(min(x),max(x),100); plot(xx,polyval(q,xx),'k','LineWidth',1.3)
end
xlabel(xText); ylabel(yText); axis square; box off; set(gca,'FontSize',10)
end

function [r,p]=safe_corr(x,y)
good=isfinite(x)&isfinite(y); x=x(good); y=y(good);
if numel(x)<3 || std(x)==0 || std(y)==0, r=NaN; p=NaN; else, [r,p]=corr(x,y); end
end

function diameter=weighted_map_diameter(RF,xgrid,ygrid)
% Four-SD diameter of |RF| along its principal spatial axis.
[X,Y]=meshgrid(xgrid,ygrid); w=abs(RF); den=sum(w(:));
if den==0, diameter=NaN; return; end
mx=sum(w(:).*X(:))/den; my=sum(w(:).*Y(:))/den;
dx=X(:)-mx; dy=Y(:)-my;
C=[sum(w(:).*dx.^2) sum(w(:).*dx.*dy); ...
   sum(w(:).*dx.*dy) sum(w(:).*dy.^2)]/den;
diameter=4*sqrt(max(eig(C)));
end

function make_size_figure(nominal,major,mapDiameter,wavelength)
figure('Color','w','Position',[100 100 1020 360]);
subplot(1,3,1); histogram(nominal,12,'FaceColor',[.15 .5 .75]); xline(1,'k--','1 wavelength');
xlabel('Equivalent RF diameter / wavelength'); ylabel('Cells'); title('Sampled size')
subplot(1,3,2); histogram(major,12,'FaceColor',[.35 .65 .45]); xline(1,'k--','1 wavelength');
xlabel('Major-axis diameter / wavelength'); title('Aspect-ratio-adjusted size')
subplot(1,3,3); histogram(mapDiameter,12,'FaceColor',[.75 .45 .2]); xline(1,'k--','1 wavelength');
xlabel('Measured |RF| diameter / wavelength'); title(sprintf('Signed RF maps; \lambda = %.1f deg',wavelength))
for k=1:3, subplot(1,3,k); box off; set(gca,'FontSize',11); end
sgtitle('Actual spatial size of the accepted model population','FontWeight','bold')
end

function make_example_cells(RFStore,responseStore,sizeMetric,dzBase,dzAmp,rfBase,rfAmp,SF,wavelength,out)
% Six cells spanning the accepted RF-size distribution.
[~,order]=sort(sizeMetric); fractions=[.03 .20 .40 .60 .80 .97];
indices=order(max(1,min(numel(order),round(fractions*numel(order)))));
pdfFile=fullfile(out,'example_cells.pdf');
for page=1:numel(indices)
    i=indices(page); R=RFStore{i}; D=responseStore{i}; response=D.response; info=D.info;
    phases=info.plaidPhasesDeg(:);
    rfNorm=response.pf1(:,D.rfDirectionIndex)/max(response.f1(D.rfDirectionIndex),eps);
    spikeNorm=response.pf1(:,D.spikeIndex)/max(response.f1(D.spikeIndex),eps);

    f=figure('Color','w','Position',[40 40 1150 720]);
    subplot(2,3,1); imagesc(R.x,R.y,R.RF); axis image; set(gca,'YDir','normal'); colorbar
    xlabel('deg'); ylabel('deg'); title('Signed simulated RF')

    subplot(2,3,2); plot(R.fourierOrientation,R.fourierEnergy/max(R.fourierEnergy),'k-o','LineWidth',1.3);
    xline(mod(info.orisDeg(D.rfDirectionIndex),180),'Color',[0 .55 .25],'LineWidth',1.5);
    xlabel('Orientation (deg)'); ylabel('Normalized Fourier amplitude'); title('RF Fourier orientation')

    subplot(2,3,3); polarplot(deg2rad(info.orisDeg),response.f1,'k-o','LineWidth',1.3); hold on
    polarplot(deg2rad(info.orisDeg(D.spikeIndex)),response.f1(D.spikeIndex),'ro','MarkerFaceColor','r');
    title('Grating F1 tuning')

    subplot(2,3,4); plot(phases,rfNorm,'o-','LineWidth',1.4); hold on; plot(phases,spikeNorm,'s--','LineWidth',1.2)
    xlabel('Plaid spatial phase (deg)'); ylabel('Plaid / grating F1'); legend('RF Fourier PO','Spiking PD','Location','best');
    title(sprintf('Normalized plaid response; baseline %.2f, peak-to-trough %.2f',rfBase(i),rfAmp(i)))

    subplot(2,3,5); plot(phases,response.Zp,'o-','LineWidth',1.3); hold on; plot(phases,response.Zc,'s-','LineWidth',1.3)
    xlabel('Plaid spatial phase (deg)'); ylabel('Z score'); legend('Zp','Zc','Location','best'); title('Pattern/component correlations')

    subplot(2,3,6); plot(phases,response.Zp-response.Zc,'o-','LineWidth',1.4); yline(0,'k:')
    xlabel('Plaid spatial phase (deg)'); ylabel('Zp-Zc'); title(sprintf('\DeltaZ baseline %.2f, peak-to-trough %.2f',dzBase(i),dzAmp(i)))

    sgtitle(sprintf('Example %d: equivalent RF diameter %.0f%% of wavelength (\lambda = %.1f deg)', ...
        page,100*sizeMetric(i),wavelength),'FontWeight','bold')
    exportgraphics(f,pdfFile,'ContentType','vector','Append',page>1)
    exportgraphics(f,fullfile(out,sprintf('example_cell_%02d.png',page)),'Resolution',250)
    close(f)
end
end

function make_fft_mechanism_examples(RFStore,responseStore,sizeMetric,SF,wavelength,out)
% Static-RF linear analysis corresponding to the G1/G2 example diagrams.
[~,order]=sort(sizeMetric); fractions=[.03 .20 .40 .60 .80 .97];
indices=order(max(1,min(numel(order),round(fractions*numel(order)))));
spatialPdf=fullfile(out,'example_cells_spatial_overlap.pdf');
phasorPdf=fullfile(out,'example_cells_fft_phasor.pdf');
colors=[.85 .15 .15; .15 .35 .85; .1 .65 .65; .75 .65 .05];

for page=1:numel(indices)
    i=indices(page); R=RFStore{i}; D=responseStore{i}; info=D.info;
    patternDirection=info.orisDeg(D.rfDirectionIndex);
    componentDirections=mod(patternDirection+[-60 60],360);
    [X,Y]=meshgrid(R.x,R.y); den=max(sum(abs(R.RF(:))),eps);

    products=cell(2,2); gratings=cell(2,1); G=zeros(1,2);
    for c=1:2
        spatialPhase=2*pi*SF*(X*cosd(componentDirections(c))+Y*sind(componentDirections(c)));
        gratings{c}=cos(spatialPhase);
        products{c,1}=R.RF.*cos(spatialPhase);
        products{c,2}=R.RF.*sin(spatialPhase);
        G(c)=sum(R.RF(:).*exp(-1i*spatialPhase(:)))/den;
    end

    % Figure A: keep the spatial multiplication panels on their own page.
    f=figure('Color','w','Position',[20 20 1500 760]);
    tiledlayout(f,2,4,'TileSpacing','compact','Padding','compact');
    for c=1:2
        nexttile; signed_image(R.x,R.y,R.RF); colorbar; title(sprintf('Component %d: signed RF',c))
        nexttile; imagesc(R.x,R.y,gratings{c}); axis image; set(gca,'YDir','normal'); caxis([-1 1]); colorbar
        colormap(gca,redblue_map(256)); title(sprintf('Component %d cosine grating, %.0f^\circ',c,componentDirections(c))); xlabel('deg'); ylabel('deg')
        nexttile; signed_image(R.x,R.y,products{c,1}); colorbar
        title(sprintf('RF \times cos: Re(G_%d)=%.3f',c,real(G(c))))
        nexttile; signed_image(R.x,R.y,products{c,2}); colorbar
        title(sprintf('RF \times sin: Im(G_%d)=%.3f',c,-imag(G(c))))
    end
    sgtitle(sprintf(['Example %dA: spatial origin of the two complex component responses\n' ...
        'RF diameter %.0f%% \lambda; red = positive/ON-like, blue = negative/OFF-like'], ...
        page,100*sizeMetric(i)),'FontWeight','bold')
    exportgraphics(f,spatialPdf,'ContentType','vector','Append',page>1)
    exportgraphics(f,fullfile(out,sprintf('example_cell_%02d_A_spatial_overlap.png',page)),'Resolution',250)
    close(f)

    % Figure B: FFT sampling, four explicit vector sums, and plaid tuning.
    f=figure('Color','w','Position',[20 20 1500 1000]);
    tiledlayout(f,3,4,'TileSpacing','compact','Padding','compact');
    nexttile([1 2])
    dx=mean(diff(R.x)); dy=mean(diff(R.y)); nx=numel(R.x); ny=numel(R.y);
    fx=((-floor(nx/2)):(ceil(nx/2)-1))/(nx*dx);
    fy=((-floor(ny/2)):(ceil(ny/2)-1))/(ny*dy);
    spectrum=fftshift(abs(fft2(R.RF)));
    imagesc(fx,fy,spectrum); axis image; set(gca,'YDir','normal'); colormap(gca,turbo)
    hold on
    pointHandles=gobjects(1,2);
    for c=1:2
        pointHandles(c)=plot(SF*cosd(componentDirections(c)),SF*sind(componentDirections(c)),'o', ...
            'MarkerSize',9,'MarkerFaceColor',colors(c,:),'MarkerEdgeColor','w', ...
            'DisplayName',sprintf('Component %d: %.0f^\circ',c,componentDirections(c)));
    end
    colorbar; xlabel('f_x (cpd)'); ylabel('f_y (cpd)'); title('|FFT(RF)| and component samples')
    legend(pointHandles,'Location','best')

    nexttile
    hCurve=plot(R.fourierOrientation,R.fourierEnergy/max(R.fourierEnergy),'Color',[.35 .35 .35],'LineWidth',2,'DisplayName','|G| at stimulus SF'); hold on
    hPO=xline(mod(patternDirection,180),'Color',[0 .55 .25],'LineWidth',1.7,'DisplayName','RF preferred orientation');
    normalizedFourierPeak=max(R.fourierEnergy)/den;
    hC1=scatter(mod(componentDirections(1),180),abs(G(1))/max(normalizedFourierPeak,eps),65,colors(1,:),'filled','DisplayName','Component 1');
    hC2=scatter(mod(componentDirections(2),180),abs(G(2))/max(normalizedFourierPeak,eps),65,colors(2,:),'filled','DisplayName','Component 2');
    xlim([0 180]); xlabel('Test direction/orientation (deg)'); ylabel('|G| / peak'); title('RF Fourier orientation tuning')
    legend([hCurve hC1 hC2 hPO],'Location','best')

    % Put the dynamic model grating response beside the static FFT curve.
    % The FFT has 180-deg orientation symmetry; the grating response spans
    % 360 deg and can distinguish the preferred from null direction.
    nexttile
    response=D.response;
    gratingNormalized=response.f1/max(max(response.f1),eps);
    spikeDirection=info.orisDeg(D.spikeIndex);
    hGrating=plot(info.orisDeg,gratingNormalized,'k-o','LineWidth',1.5, ...
        'MarkerSize',4,'DisplayName','Model grating F1'); hold on
    hRFDirection=xline(patternDirection,'Color',[0 .55 .25],'LineWidth',1.7, ...
        'DisplayName','RF-resolved direction');
    hSpikeDirection=xline(spikeDirection,'r--','LineWidth',1.7, ...
        'DisplayName','Model grating PD');
    xlim([0 360]); xticks(0:60:360); ylim([0 1.05]);
    xlabel('Drift direction (deg)'); ylabel('F1 / peak'); title('Dynamic model grating tuning')
    legend([hGrating hRFDirection hSpikeDirection],'Location','best')

    relativePhases=[0 90 180 270]; sums=zeros(size(relativePhases));
    maxRadius=max([abs(G(1)) abs(G(2)) abs(G(1))+abs(G(2))]);
    for q=1:numel(relativePhases)
        nexttile; hold on; axis equal
        G2rot=G(2)*exp(1i*deg2rad(relativePhases(q)));
        total=G(1)+G2rot; sums(q)=abs(total);
        h1=quiver(0,0,real(G(1)),imag(G(1)),0,'Color',[.85 .15 .15],'LineWidth',1.5,'MaxHeadSize',.4,'DisplayName','G_1');
        h2=quiver(real(G(1)),imag(G(1)),real(G2rot),imag(G2rot),0,'Color',[.15 .35 .85],'LineWidth',1.5,'MaxHeadSize',.4,'DisplayName','rotated G_2');
        h3=quiver(0,0,real(total),imag(total),0,'Color','k','LineWidth',2.3,'MaxHeadSize',.4,'DisplayName','sum');
        xline(0,'Color',[.75 .75 .75],'HandleVisibility','off'); yline(0,'Color',[.75 .75 .75],'HandleVisibility','off');
        if maxRadius>0, xlim(1.15*[-maxRadius maxRadius]); ylim(1.15*[-maxRadius maxRadius]); end
        xlabel('Real'); ylabel('Imaginary'); title(sprintf('\Delta\phi=%d^\circ; |sum|=%.3f',relativePhases(q),abs(total)))
        legend([h1 h2 h3],'Location','best','FontSize',8)
    end

    nexttile([1 4]); hold on
    testDirections=0:2:178;
    for q=1:numel(relativePhases)
        predicted=zeros(size(testDirections));
        for d=1:numel(testDirections)
            dirs=mod(testDirections(d)+[-60 60],360);
            Gd=zeros(1,2);
            for c=1:2
                spatialPhase=2*pi*SF*(X*cosd(dirs(c))+Y*sind(dirs(c)));
                Gd(c)=sum(R.RF(:).*exp(-1i*spatialPhase(:)))/den;
            end
            predicted(d)=abs(Gd(1)+Gd(2)*exp(1i*deg2rad(relativePhases(q))));
        end
        plot(testDirections,predicted/max(predicted),'-','Color',colors(q,:),'LineWidth',1.5, ...
            'DisplayName',sprintf('\Delta\phi=%d^\circ',relativePhases(q)));
    end
    xline(mod(patternDirection,180),'r-','LineWidth',1.5,'DisplayName','RF PO');
    xlabel('Plaid pattern direction (deg)'); ylabel('Normalized linear F1'); title('Static-RF plaid prediction');
    legend('Location','southoutside','NumColumns',5)

    sgtitle(sprintf(['Example %dB: FFT and complex-vector plaid prediction; RF diameter %.0f%% \lambda\n' ...
        'Static spatial RF calculation: G_1=%.3f\angle%.0f^\circ, G_2=%.3f\angle%.0f^\circ'], ...
        page,100*sizeMetric(i),abs(G(1)),rad2deg(angle(G(1))),abs(G(2)),rad2deg(angle(G(2)))), ...
        'FontWeight','bold')
    exportgraphics(f,phasorPdf,'ContentType','vector','Append',page>1)
    exportgraphics(f,fullfile(out,sprintf('example_cell_%02d_B_fft_phasor.png',page)),'Resolution',250)
    close(f)
end
end

function make_rf_fit_examples(RFStore,responseStore,sizeMetric,out)
% Show that prediction changes are supported by plausible spatial fits.
[~,order]=sort(sizeMetric); fractions=[.05 .25 .50 .75 .95];
indices=order(max(1,min(numel(order),round(fractions*numel(order)))));
pdfFile=fullfile(out,'raw_gabor_dog_fit_examples.pdf');
for page=1:numel(indices)
    i=indices(page); R=RFStore{i}; D=responseStore{i}; info=D.info;
    f=figure('Color','w','Position',[40 80 1250 380]);
    subplot(1,4,1); signed_image(R.x,R.y,R.RF); colorbar; title('Raw signed RF')
    subplot(1,4,2); signed_image(R.x,R.y,R.gaborRF); colorbar
    title(sprintf('Gabor fit, R^2=%.2f',fit_r_squared(R.RF,R.gaborRF)))
    subplot(1,4,3); signed_image(R.x,R.y,R.dogRF); colorbar
    title(sprintf('Nonconcentric DoG, R^2=%.2f',fit_r_squared(R.RF,R.dogRF)))
    subplot(1,4,4); hold on
    plot(R.fourierOrientation,R.fourierEnergy/max(R.fourierEnergy),'k-o','LineWidth',1.4,'DisplayName','Raw RF')
    plot(R.fourierOrientation,R.gaborEnergy/max(R.gaborEnergy),'-','Color',[.75 .3 .2],'LineWidth',1.5,'DisplayName','Gabor')
    plot(R.fourierOrientation,R.dogEnergy/max(R.dogEnergy),'-','Color',[.25 .65 .4],'LineWidth',1.5,'DisplayName','DoG')
    xline(mod(info.orisDeg(D.spikeIndex),180),'b--','LineWidth',1.4,'DisplayName','Spiking PD mod 180')
    xlim([0 180]); ylim([0 1.08]); xlabel('Orientation (deg)'); ylabel('Normalized energy')
    title('PO estimate at stimulus SF'); legend('Location','southoutside'); box off
    sgtitle(sprintf('RF representation example %d; diameter %.0f%% of wavelength',page,100*sizeMetric(i)), ...
        'FontWeight','bold')
    exportgraphics(f,pdfFile,'ContentType','vector','Append',page>1)
    exportgraphics(f,fullfile(out,sprintf('rf_fit_example_%02d.png',page)),'Resolution',250)
    close(f)
end
end

function signed_image(x,y,z)
imagesc(x,y,z); axis image; set(gca,'YDir','normal');
m=max(abs(z(:))); if m>0, caxis([-m m]); end
colormap(gca,redblue_map(256)); xlabel('deg'); ylabel('deg')
end

function cmap=redblue_map(n)
half=floor(n/2);
blue=[linspace(0,1,half)' linspace(0,1,half)' ones(half,1)];
red=[ones(n-half,1) linspace(1,0,n-half)' linspace(1,0,n-half)'];
cmap=[blue;red];
end

function S=make_report_figure(dzAmp,dzBase,rfAmp,rfBase,spikeAmp,spikeBase,figureTitle)
f=figure('Color','w','Position',[80 80 930 760]);
if contains(lower(figureTitle),'gabor')
    poLabel='Gabor-fit PO';
elseif contains(lower(figureTitle),'dog')
    poLabel='Nonconcentric-DoG PO';
else
    poLabel='Raw-RF Fourier PO';
end
[r1,p1]=panel(dzAmp,rfAmp,'Zp-Zc peak-to-trough modulation',['Normalized plaid peak-to-trough (' poLabel ')'],1);
[r2,p2]=panel(spikeAmp,rfAmp,'Normalized plaid peak-to-trough (spiking PD)',['Normalized plaid peak-to-trough (' poLabel ')'],2);
[r3,p3]=panel(dzBase,rfBase,'Zp-Zc baseline',['Normalized plaid baseline (' poLabel ')'],3);
[r4,p4]=panel(spikeBase,rfBase,'Normalized plaid baseline (spiking PD)',['Normalized plaid baseline (' poLabel ')'],4);
sgtitle(f,figureTitle,'FontSize',16,'FontWeight','bold')
S=table(r1,p1,r2,p2,r3,p3,r4,p4,'VariableNames', ...
    {'DeltaZAmp_r','DeltaZAmp_p','SpikeVsRFAmp_r','SpikeVsRFAmp_p', ...
     'DeltaZBaseline_r','DeltaZBaseline_p','SpikeVsRFBaseline_r','SpikeVsRFBaseline_p'});
end

function [r,p]=panel(x,y,xlabelText,ylabelText,location)
subplot(2,2,location); good=isfinite(x)&isfinite(y); x=x(good); y=y(good);
scatter(x,y,34,[0 .45 .75],'filled'); hold on
[r,p]=corr(x,y); q=polyfit(x,y,1); xx=linspace(min(x),max(x),100);
plot(xx,polyval(q,xx),'k','LineWidth',1.5)
xlabel(xlabelText); ylabel(ylabelText); title(sprintf('r = %.2f, p = %.3g',r,p),'FontWeight','normal')
box off; set(gca,'FontSize',11)
end
