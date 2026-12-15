function fig = rfSingleCycleStaticFigure4PhasePolarThreshold_JM(offset, wv, sx, sy, lag, thresh)
% rfSingleCycleStaticFigure4PhasePolarThreshold  Same as
% rfSingleCycleStaticFigure4PhaseCartesianThreshold.m (spike-threshold LN
% model; see that file for the full threshold explanation), but the
% right-hand tuning-curve column is plotted on polar axes instead of
% ordinary Cartesian axes.
%
% Linear-nonlinear (LN) model used here: for a given stimulus direction
% (and, for the plaid, relative phase), the linear filter gives a complex
% weight W so the generator potential over one stimulus cycle is
%   r(t) = Re[ W * exp(i t) ]                      (can go negative)
% The "spike output" is the threshold-linear rectification
%   s(t) = max(0, r(t) - thresh)                    (never negative)
% and the response amplitude used everywhere in this figure (the
% amplitude-vs-direction curve, the per-phase polar tuning curves, PO,
% DSI, Zc/Zp) is the F1 (first-harmonic) Fourier amplitude of s(t), not
% of r(t). Because rectification is nonlinear, the F1 response to a plaid
% is no longer simply the vector sum of the two grating responses the way
% it is in the purely linear model -- this is the standard textbook
% mechanism by which genuine component-like selectivity can emerge from a
% cell that is linear up to its spike threshold.
%
% thresh (optional, default 0): the spike threshold, in the same
% (arbitrary) units as the linear filter weight W. thresh=0 still
% half-wave-rectifies (no negative firing rates) but does not additionally
% raise the cutoff. The component-response panel and the single-cycle
% panel (column 1, bottom) show both the raw linear generator potential
% (thin gray) and the thresholded output (bold, colored/black), with a
% dashed line marking the threshold itself.
%
% lag (optional, deg, default 90): temporal phase delay applied to the
% OFF subfield relative to the ON subfield, in units of the stimulus
% cycle. A purely spatial (unlagged) two-subfield filter is Hermitian in
% theta -- |W(theta)| == |W(theta+180)| always -- so it can never be
% direction selective, only orientation selective. Giving one subfield a
% temporal lag makes the space-time filter inseparable and breaks that
% symmetry, producing genuine direction selectivity. lag=0 recovers the
% non-DS behavior.
%
% Usage:
%   fig = rfSingleCycleStaticFigure4PhasePolarThreshold(2, 20, 3, 8);           % lag=90, thresh=0
%   fig = rfSingleCycleStaticFigure4PhasePolarThreshold(2, 20, 3, 8, 90, 0.08); % with a real threshold

if nargin < 5 || isempty(lag), lag = 90; end
if nargin < 6 || isempty(thresh), thresh = 0; end

FW = 1740; FH = 1300;
fig = figure('Color','w','Position',[30 30 FW FH],'Units','pixels');
% All axes/annotation below are laid out in these same FW x FH pixel
% units but placed with 'Units','normalized' (position divided by
% FW/FH), so the whole panel grid scales proportionally when the figure
% window is resized instead of staying pinned at a fixed pixel size.
px2norm = @(p) [p(1)/FW, p(2)/FH, p(3)/FW, p(4)/FH];

k = 2*pi/wv;
wGauss = @(x0_,y0_,sx_,sy_,theta) exp(1i*k*(x0_*cosd(theta)+y0_*sind(theta)) ...
    - 0.5*k^2*(sx_^2*cosd(theta).^2 + sy_^2*sind(theta).^2));
Wat = @(theta) 0.5*(wGauss(0,0,sx,sy,theta) - wGauss(offset,0,sx,sy,theta)*exp(-1i*deg2rad(lag)));

% ---- fixed one-cycle time grids ----
% tdeg/tRadPlot: used for drawing the actual waveforms (closed interval,
% 0 and 360 both included so traces visibly close the loop).
% tRadF: used only for extracting the F1 Fourier amplitude of a
% thresholded waveform (half-open interval -- no duplicated endpoint, so
% the discrete Fourier sum isn't biased toward phase 0).
nT = 200; tdeg = linspace(0,360,nT);
NF = 360; tRadF = 2*pi*(0:NF-1)/NF;

oris12 = 0:30:330; Ng = numel(oris12);
phh = 0:pi/2:(3*pi/2); Nph = numel(phh);
shiftP = mod((0:Ng-1)+2, Ng) + 1; shiftM = mod((0:Ng-1)-2, Ng) + 1;

f1v12 = f1ampThresh(arrayfun(Wat, oris12), thresh, tRadF);
[~,PO] = composi(oris12,f1v12); PO = mod(PO,360);
POp60 = mod(PO+60,360); POm60 = mod(PO-60,360);

ampPref = f1ampThresh(Wat(PO), thresh, tRadF);
ampNull = f1ampThresh(Wat(mod(PO+180,360)), thresh, tRadF);
if ampNull > ampPref
    prefDir = mod(PO+180,360); ampPref0 = ampNull; ampNull = ampPref; ampPref = ampPref0;
else
    prefDir = PO;
end
DSI = (ampPref-ampNull)/(ampPref+ampNull+eps);

annotation(fig,'textbox','Units','normalized','Position',px2norm([15 1260 1710 30]), ...
    'String',sprintf(['offset=%.2f deg   wv=%.2f deg   sigma_x=%.2f   sigma_y=%.2f   OFF lag=%.0f deg   thresh=%.3f      ' ...
    'PO = %.1f deg   preferred direction = %.1f deg   DSI = %.2f      ' ...
    'plaid components at PO-60 = %.1f deg and PO+60 = %.1f deg'], ...
    offset, wv, sx, sy, lag, thresh, PO, prefDir, DSI, POm60, POp60), ...
    'FontSize',14,'FontWeight','bold','HorizontalAlignment','left', ...
    'EdgeColor','none','BackgroundColor','w','Interpreter','none');

%% --- column 1: RF real space + magnitude/phase vs theta ---
%% (classic axes draw the title ABOVE the specified box, unlike uiaxes,
%% so these need a bigger vertical gap than the uifigure version did)
axRF  = axes(fig,'Units','normalized','Position',px2norm([10 630 460 260]));
axMag = axes(fig,'Units','normalized','Position',px2norm([10 350 460 220]));
axCyc2 = axes(fig,'Units','normalized','Position',px2norm([10  70 460 220]));

%% --- column 2: 4 rows (one per phase) ---
nPhases = 4;
rowH = 185; rowGap = 20;
colC_x = 490; colC_w = 560;
colD_x = 1070; colD_w = 660;
axComp = gobjects(1,nPhases);
axTune = gobjects(1,nPhases);
for i = 1:nPhases
    yPos = 890 - i*(rowH+rowGap) + rowGap;
    axComp(i) = axes(fig,'Units','normalized','Position',px2norm([colC_x yPos colC_w rowH]));
end
% column 3 (polar tuning curves) gets its own, taller row geometry: a
% polaraxes reserves a fixed amount of space outside its Position box for
% angle tick labels and the per-row title, so it needs a bigger pitch
% than the cartesian column-2 rows to avoid stacking into its neighbors.
rowHD = 254; rowGapD = 50; topD = 1230;
for i = 1:nPhases
    yPosD = topD - i*(rowHD+rowGapD) + rowGapD;
    axTune(i) = polaraxes(fig,'Units','normalized','Position',px2norm([colD_x yPosD colD_w rowHD]));
end

% ---------- column 1a: real-space RF ----------
extent = min(abs(offset)/2 + 4*max(sx,sy) + 2, 80);
gx = linspace(-extent,extent,140); gy = gx;
[XX,YY] = meshgrid(gx,gy);
RFon  = exp(-(XX.^2/(2*sx^2) + YY.^2/(2*sy^2)));
RFoff = exp(-((XX-offset).^2/(2*sx^2) + YY.^2/(2*sy^2)));
RFsigned = RFon - RFoff;
clim = max(abs(RFsigned(:)))+eps;
imagesc(axRF, gx, gy, RFsigned, [-clim clim]); axis(axRF,'image'); set(axRF,'YDir','normal');
colormap(axRF, divergingColormap(256)); hold(axRF,'on');
quiver(axRF, 0,0, 0.4*extent*cosd(prefDir), 0.4*extent*sind(prefDir), 0, 'k','LineWidth',2.5,'MaxHeadSize',2);
plot(axRF, [-0.4*extent*cosd(PO+90) 0.4*extent*cosd(PO+90)], [-0.4*extent*sind(PO+90) 0.4*extent*sind(PO+90)], 'k--','LineWidth',1.5);
hold(axRF,'off');
title(axRF,'RF: red=ON, blue=OFF (arrow=preferred direction, dashed=orientation)');
xlabel(axRF,'deg'); ylabel(axRF,'deg');

% ---------- column 1b: magnitude(theta) ----------
thetaFine = 0:0.5:360;
Wfine = arrayfun(Wat, thetaFine);
magFineLin = abs(Wfine);                           % pure linear prediction (reference only)
magFineThr = f1ampThresh(Wfine, thresh, tRadF);     % actual thresholded F1 response

% one color per probed direction, shared by the amplitude-vs-direction
% dots below and the single-cycle traces in axCyc2, so a trace's color
% always identifies which direction it belongs to.
colsAll = parula(numel(oris12));

plot(axMag, thetaFine, magFineLin, '-', 'Color',[0.75 0.75 0.75],'LineWidth',1); hold(axMag,'on');
plot(axMag, thetaFine, magFineThr, 'k-','LineWidth',1.5);
scatter(axMag, oris12, f1v12, 60, colsAll, 'filled');
hold(axMag,'off');
xlim(axMag,[0 360]); xticks(axMag,0:60:360);
xlabel(axMag,'\theta (deg)'); ylabel(axMag,'F1 response amplitude');
title(axMag,'amplitude vs direction (gray=linear, black=thresholded)');

% ---------- column 1, bottom panel: single-cycle responses, 120-240 deg, ----------
% ---------- horizontally offset so they don't overlap ----------
% The 5 directions bracketing PO-60/PO+60, each given its own horizontal
% segment of the x-axis. Thin line = raw linear generator potential, bold
% colored line = thresholded output max(0, r(t)-thresh), dashed line =
% the threshold itself. Colors match colsAll, i.e. the colored dots in
% the amplitude-vs-direction panel directly above.
thetas2 = 120:30:240; nOri2 = numel(thetas2);
idx2 = thetas2/30 + 1;
colsSamp2 = colsAll(idx2,:);
Wsamp2 = arrayfun(Wat, thetas2);
R2 = real(Wsamp2(:) * exp(1i*deg2rad(tdeg)));
R2thr = max(0, R2 - thresh);
maxAmp2b = max(abs(R2(:))) + eps;

segW = 360; segGap = 70;
hold(axCyc2,'on');
for i = 1:nOri2
    xStart = (i-1)*(segW+segGap);
    plot(axCyc2, [xStart xStart+segW], [0 0], 'Color',[0.8 0.8 0.8],'LineWidth',0.75,'HandleVisibility','off');
    plot(axCyc2, [xStart xStart+segW], [thresh thresh], 'k--','LineWidth',0.75,'HandleVisibility','off');
    plot(axCyc2, xStart+tdeg, R2(i,:), '-', 'Color',[0.75 0.75 0.75], 'LineWidth',1);
    plot(axCyc2, xStart+tdeg, R2thr(i,:), '-', 'Color',colsSamp2(i,:), 'LineWidth',2.2);
    text(axCyc2, xStart+segW/2, maxAmp2b*1.25, sprintf('%d^\\circ',thetas2(i)), ...
        'HorizontalAlignment','center','FontWeight','bold','FontSize',9,'Interpreter','tex');
    if i > 1
        xline(axCyc2, xStart-segGap/2, 'Color',[0.85 0.85 0.85],'LineWidth',0.75);
    end
end
hold(axCyc2,'off');
xlim(axCyc2,[-segGap/2, nOri2*segW+(nOri2-1)*segGap+segGap/2]);
ylim(axCyc2,[-maxAmp2b*1.15, maxAmp2b*1.5]);
set(axCyc2,'XTick',[]);
xlabel(axCyc2,'stimulus phase within one cycle (deg), one segment per direction'); ylabel(axCyc2,'response (a.u.)');
title(axCyc2,'single-cycle responses, 120 to 240 deg (gray=linear, colored=thresholded)');

% ---------- columns 2 & 3: per-phase component responses and tuning curves ----------
WPOm60 = Wat(POm60);
WPOp60 = Wat(POp60);

pat_pred = f1v12;
comp_pred = circshift(f1v12,2) + circshift(f1v12,-2);

pf1v_all = zeros(Nph,Ng); Zc = zeros(1,Nph); Zp = zeros(1,Nph);
for ph = 1:Nph
    Wvec = arrayfun(Wat, oris12);
    Zvec = Wvec(shiftP) + exp(1i*phh(ph))*Wvec(shiftM);
    pf1v_all(ph,:) = f1ampThresh(Zvec, thresh, tRadF);
    [Rpv,Rcv] = plcomptest(f1v12, pf1v_all(ph,:), 120);
    Zp(ph) = ztrans_right([Rpv Rcv],12);
    Zc(ph) = ztrans_right([Rcv Rpv],12);
end

compA = real(WPOm60*exp(1i*phh(:)) * exp(1i*deg2rad(tdeg)));
compB = real(WPOp60 * exp(1i*deg2rad(tdeg)));
compB = repmat(compB, Nph, 1);
sumTrace = compA + compB;                 % raw linear generator potential for the plaid
sumTraceThr = max(0, sumTrace - thresh);  % thresholded output actually shown as the response
maxAmp3 = max(abs(sumTrace(:))) + eps;

for ph = 1:Nph
    axc = axComp(ph);
    hold(axc,'on');
    yline(axc,0,'Color',[0.8 0.8 0.8],'LineWidth',0.75);
    yline(axc,thresh,'k--','LineWidth',0.75);
    plot(axc, tdeg, compA(ph,:), '--', 'Color',[0.85 0.4 0.1], 'LineWidth',1.3);
    plot(axc, tdeg, compB(ph,:), '--', 'Color',[0.4 0.1 0.7], 'LineWidth',1.3);
    plot(axc, tdeg, sumTrace(ph,:), '-', 'Color',[0.75 0.75 0.75], 'LineWidth',1);
    plot(axc, tdeg, sumTraceThr(ph,:), 'k-', 'LineWidth',2.2);
    hold(axc,'off');
    xlim(axc,[0 360]); ylim(axc,[-1.15*maxAmp3 1.15*maxAmp3]); xticks(axc,0:90:360);
    ylabel(axc, sprintf('\\phi=%.0f^\\circ',phh(ph)*180/pi), 'Interpreter','tex','FontWeight','bold');
    if ph == 1
        title(axc, {sprintf('components at %.0f^\\circ (dashed orange, phase-shifted) and %.0f^\\circ (dashed purple, reference)', POm60, POp60), ...
            'gray = raw linear sum;  black = thresholded output (spike proxy)'}, 'Interpreter','tex','FontSize',9);
    end
    if ph == Nph
        xlabel(axc,'stimulus phase within one cycle (deg)');
    else
        set(axc,'XTickLabel',[]);
    end
end

% ---------- tuning-curve column: polar axes ----------
% amplitude vs probe direction (0-330 deg, closed to 360 for display).
% Response (black), pattern-prediction template (blue dashed) and
% component-prediction template (red dashed) are all F1 amplitudes of the
% thresholded output, so Zc/Zp reflect the nonlinear (thresholded) model,
% not the linear one.
oriClosed = [oris12 360];
thClosed = deg2rad(oriClosed);
for ph = 1:Nph
    axt = axTune(ph);
    plaidcurve = pf1v_all(ph,:);
    scalePat  = max(plaidcurve)/max(pat_pred+eps);
    scaleComp = max(plaidcurve)/max(comp_pred+eps);
    plaidClosed = [plaidcurve plaidcurve(1)];
    patClosed   = [pat_pred*scalePat pat_pred(1)*scalePat];
    compClosed  = [comp_pred*scaleComp comp_pred(1)*scaleComp];
    hold(axt,'on');
    polarplot(axt, thClosed, plaidClosed, 'k-o','LineWidth',2,'MarkerFaceColor','k','MarkerSize',3.5);
    polarplot(axt, thClosed, patClosed, 'b--','LineWidth',1.3);
    polarplot(axt, thClosed, compClosed, 'r--','LineWidth',1.3);
    hold(axt,'off');
    thetaticks(axt,0:60:300);
    rticklabels(axt,{});
    title(axt, sprintf('\\phi=%.0f^\\circ   Zc=%.2f  Zp=%.2f',phh(ph)*180/pi, Zc(ph), Zp(ph)), 'Interpreter','tex','FontSize',9);
end

% ---------- make text scale with the window too ----------
% Normalized axes Position already makes every panel resize with the
% figure. But text objects (titles/labels/legends/tick labels) keep a
% fixed point size regardless of axes size, so shrinking the window would
% otherwise make all the titles collide again even though the panels
% themselves are laid out correctly. Record each text-bearing object's
% design-size font size now, then rescale all of them together (relative
% to this FWxFH design size) every time the figure is resized.
textObjs = findall(fig, '-property','FontSize');
for ii = 1:numel(textObjs)
    setappdata(textObjs(ii), 'baseFontSize', textObjs(ii).FontSize);
end
set(fig, 'SizeChangedFcn', @(src,~) rescaleFontsCB(src, FW, FH));

end

function rescaleFontsCB(fig, FW, FH)
pos = get(fig,'Position');
scale = min(pos(3)/FW, pos(4)/FH);
scale = max(scale, 0.25);
objs = findall(fig, '-property','FontSize');
for ii = 1:numel(objs)
    b = getappdata(objs(ii), 'baseFontSize');
    if ~isempty(b)
        objs(ii).FontSize = max(b*scale, 5);
    end
end
end

function amp = f1ampThresh(Wc, thresh, tRad)
% f1ampThresh  F1 (first-harmonic) Fourier amplitude of the threshold-
% linear, half-wave-rectified response to a linear filter with complex
% weight(s) Wc, evaluated over one full stimulus cycle.
%   r(t) = Re[ Wc * exp(i*tRad) ]      generator potential
%   s(t) = max(0, r(t) - thresh)       thresholded "spike" output
%   amp  = |F1 Fourier coefficient of s(t)|
% Wc can be scalar or an array of any shape; tRad must be a row vector of
% uniformly spaced time samples (radians) spanning one period on a
% half-open interval (no duplicated endpoint), e.g. 2*pi*(0:N-1)/N.
sz = size(Wc);
r = real(Wc(:) * exp(1i*tRad));
s = max(0, r - thresh);
N = numel(tRad);
F1 = (2/N) * (s * exp(-1i*tRad)');
amp = reshape(abs(F1), sz);
end

function cmap = divergingColormap(n)
half = floor(n/2);
top = [linspace(0,1,half)' linspace(0,1,half)' ones(half,1)];
bot = [ones(n-half,1) linspace(1,0,n-half)' linspace(1,0,n-half)'];
cmap = [top; bot];
end

% ===== inlined dependencies (originally composi.m, plcomptest.m, =====
% ===== ztrans_right.m) so this file is fully self-contained =====

function [osi,ang] = composi(angs,amps)
osi = sqrt( sum(sin(2*angs*pi/180).*amps).^2 + sum(cos(2*angs*pi/180).*amps).^2)/sum(amps);
xm = (sum(amps.*cos(deg2rad(2*angs)))/sum(amps));
ym = (sum(amps.*sin(deg2rad(2*angs)))/sum(amps));
ang = (rad2deg(atan(ym/xm)));
if xm<0
  ang = 180+ang;
elseif ym<0
  ang = 360+ang;
end
ang= ang/2;
end

function [Rp,Rc] = plcomptest(gratedirs,plaiddirs,theta)
if ~(exist('theta','var'))
  theta = 135;
end
ndirs = length(gratedirs);
nrots = (theta * ndirs/360)/2;
comp_pred = circshift(gratedirs,nrots) + circshift(gratedirs,-nrots);
pat_pred = gratedirs;
c = corrcoef(plaiddirs,pat_pred);
corrp = c(1,2);
c = corrcoef(plaiddirs,comp_pred);
corrc = c(1,2);
c = corrcoef(comp_pred,pat_pred);
corrpred = c(1,2);
Rp = (corrp - corrc*corrpred) / (sqrt((1-corrc^2)*(1-corrpred^2)));
Rc = (corrc - corrp*corrpred) / (sqrt((1-corrp^2)*(1-corrpred^2)));
end

function vals = ztrans_right(invals,ndir)
vals = 0.5*log( (1+invals(:,1))./ (1-invals(:,1)))/sqrt(1/(ndir-3));
end
