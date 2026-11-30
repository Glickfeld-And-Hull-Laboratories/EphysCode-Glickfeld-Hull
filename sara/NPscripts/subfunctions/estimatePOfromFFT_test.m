function [prefOri, OSI, prefSF, R, theta, Rc, thetaC, info] = estimatePOfromFFT_test(RF, xgrid, ygrid, SF, pad, doPlot, yIsScreenDown)
% estimatePOfromFFT_test  Test version of estimatePOfromFFT with a 6-panel
% diagnostic figure comparing several ways of getting orientation tuning
% and gOSI from the 2D FFT of an RF map.
%
%   [prefOri, OSI, prefSF, R, theta, Rc, thetaC, info] = ...
%       estimatePOfromFFT_test(RF, xgrid, ygrid, SF, pad, doPlot, yIsScreenDown)
%
% Inputs:
%   RF      : Ny x Nx receptive-field map.
%   xgrid   : 1 x Nx x positions (deg).
%   ygrid   : 1 x Ny y positions (deg).
%   SF      : [] (whole-spectrum mode) or spatial frequency in cycles/deg
%             (ring mode).
%   pad     : zero-padding factor (default 1). Use >= 4 for a smooth ring.
%   doPlot  : true -> 6-panel diagnostic figure (default false).
%   yIsScreenDown : true (default, matches the original function) if ygrid
%             is a screen-down coordinate (row 1 at the top, values
%             increasing downward). Set false if ygrid holds true elevation
%             values (up = positive), whatever their sort order.
%
% Main outputs (same definitions as the original function, magnitude-based,
% no baseline removal):
%   prefOri, OSI, prefSF, R, theta, Rc, thetaC
%
% Extra output:
%   info : struct with every variant shown in the plot
%     .prefSF_peak            SF of the largest non-DC FFT bin
%     .prefOri_peak           stripe orientation of that bin
%     .SFused                 input SF (or prefSF_peak if none given)
%     .Rpeak,  .gOSI_peak     ring @ peak SF, magnitude
%     .Rin,    .gOSI_in       ring @ input SF, magnitude
%     .Pin,    .gOSI_inPower  ring @ input SF, power, no baseline removal
%     .Pin0,   .gOSI_inPowerBase  ring @ input SF, power, baseline removed
%     .baseline, .baselineMode
%
% All tuning curves are in the STRIPE-orientation frame (wave-vector
% angle + 90 deg), 1 x 180, theta = 0:179.

if nargin < 4, SF = []; end
if nargin < 5 || isempty(pad), pad = 1; end
if nargin < 6 || isempty(doPlot), doPlot = false; end
if nargin < 7 || isempty(yIsScreenDown), yIsScreenDown = true; end

baselineMode = 'min';   % 'median' | 'min' | 'orth'

[Ny, Nx] = size(RF);
assert(numel(xgrid) == Nx && numel(ygrid) == Ny, ...
    'xgrid/ygrid length must match size(RF,2)/size(RF,1).');
dx = mean(diff(xgrid));   % deg/pixel (signed)
dy = mean(diff(ygrid));
Mx = Nx*pad;  My = Ny*pad;

% ---------------- FFT ----------------
F = fftshift(fft2(padCentered(RF, My, Mx)));
fxv = (-floor(Mx/2):ceil(Mx/2)-1) / (Mx*dx);     % cycles/deg, signed
fyv = (-floor(My/2):ceil(My/2)-1) / (My*dy);
if yIsScreenDown, fyv = -fyv; end                % -> elevation-up frequency

% interp2 needs ascending axes: sort the axes and reorder F to match
[fxs, ix] = sort(fxv);
[fys, iy] = sort(fyv);
F = F(iy, ix);
[FX, FY] = meshgrid(fxs, fys);

magn = abs(F);            % magnitude
powr = abs(F).^2;         % power
dc = (FX == 0 & FY == 0);
magn(dc) = 0;
powr(dc) = 0;

theta    = 0:179;
thetaRad = deg2rad(theta);
fNyq     = min(max(abs(fxs)), max(abs(fys)));
if ~isempty(SF) && SF > fNyq
    warning('SF (%.3g) exceeds the Nyquist limit (%.3g cyc/deg): ring is outside the FFT.', SF, fNyq);
end

% ring sampler: wave-vector ring at radius S -> stripe-orientation frame
ring = @(M, S) circshift(interp2(FX, FY, M, S*cosd(theta), S*sind(theta), 'linear', 0), 90);

% ---------------- peak bin (whole spectrum) ----------------
[~, idx]    = max(magn(:));
waveAngPk   = mod(atan2d(FY(idx), FX(idx)), 180);   % wave-vector angle
prefSF_peak = hypot(FX(idx), FY(idx));
prefOri_pk  = mod(waveAngPk + 90, 180);             % stripe orientation

if isempty(SF), SFused = prefSF_peak; else, SFused = SF; end

% ---------------- the tuning curves ----------------
Rpeak = ring(magn, prefSF_peak);            % (A) ring @ preferred SF, magnitude
Rin   = ring(magn, SFused);                 % (B) ring @ input SF, magnitude
Pin   = ring(powr, SFused);                 % (C) ring @ input SF, power
[Pin0, base] = removeBaseline(Pin, baselineMode);   %     + baseline removed

gOSI_peak      = gosiFun(Rpeak, thetaRad);
gOSI_in        = gosiFun(Rin,   thetaRad);
gOSI_inPower   = gosiFun(Pin,   thetaRad);
gOSI_inPowerB  = gosiFun(Pin0,  thetaRad);

% ---------------- standard outputs (same as original) ----------------
if isempty(SF)
    ang    = mod(atan2d(FY, FX), 180);
    binIdx = mod(round(ang), 180) + 1;
    R      = accumarray(binIdx(:), magn(:), [180, 1], @sum)';
    R      = circshift(R, 90);
    prefOri = prefOri_pk;
    prefSF  = prefSF_peak;
    Rring   = Rpeak;
else
    R       = Rin;
    [~, k]  = max(R);
    prefOri = theta(k);
    prefSF  = SF;
    Rring   = Rin;
end

R       = circshift(R, 90);
Rring   = circshift(Rring, 90);

R0  = R - min(R);                                        % min-subtracted copy
OSI = abs(sum(R0 .* exp(2i * thetaRad))) / sum(R0);      % was: usin
if sum(R0) == 0, OSI = 0; else, OSI = abs(sum(R0 .* exp(2i*thetaRad))) / sum(R0); end

thetaC = -90:89;
Rc     = circshift(Rring, 90 - mod(round(prefOri), 180));   % PO -> index 91

% ---------------- info struct ----------------
info = struct('prefSF_peak', prefSF_peak, 'prefOri_peak', prefOri_pk, ...
    'SFused', SFused, 'Rpeak', Rpeak, 'gOSI_peak', gOSI_peak, ...
    'Rin', Rin, 'gOSI_in', gOSI_in, 'Pin', Pin, 'gOSI_inPower', gOSI_inPower, ...
    'Pin0', Pin0, 'gOSI_inPowerBase', gOSI_inPowerB, ...
    'baseline', base, 'baselineMode', baselineMode);

% ---------------- plot ----------------
if doPlot
    plotTest(RF, xgrid, ygrid, dx, dy, yIsScreenDown, fxs, fys, magn, ...
        theta, info, isempty(SF), waveAngPk, fNyq);
end
end


% =====================================================================
function plotTest(RF, xgrid, ygrid, dx, dy, yIsScreenDown, fxs, fys, magn, ...
                  theta, S, noSF, waveAngPk, fNyq)

figure('Name', 'estimatePOfromFFT_test', 'Color', 'w', 'Position', [100 100 1300 750]);
tl = tiledlayout(2, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
if noSF
    sfLabel = sprintf('SF = %.3g cpd (peak; no SF given)', S.SFused);
else
    sfLabel = sprintf('input SF = %.3g cpd', S.SFused);
end
title(tl, sprintf('peak SF = %.3g cpd, peak stripe ori = %.1f deg', ...
    S.prefSF_peak, S.prefOri_peak));

% 1) input RF with its axes
nexttile;
imagesc(xgrid, ygrid, RF); colormap(gca, gray); colorbar; clim([-5 5])
axis image
if yIsScreenDown, axis ij; else, axis xy; end
xlabel('x (deg)'); ylabel('y (deg)');
title(sprintf('input RF (%d x %d)', size(RF,1), size(RF,2)));

% 2) Fourier transform magnitude with rings
nexttile;
imagesc(fxs, fys, magn); axis xy; axis square; colormap(gca, gray); hold on
t = linspace(0, 2*pi, 361);
plot(S.prefSF_peak*cos(t), S.prefSF_peak*sin(t), 'r--', 'LineWidth', 1);
leg = {sprintf('peak SF %.3g', S.prefSF_peak)};
if ~noSF
    plot(S.SFused*cos(t), S.SFused*sin(t), 'g--', 'LineWidth', 1);
    leg{end+1} = sprintf('input SF %.3g', S.SFused);
end
lim = min(2.5*max(S.prefSF_peak, S.SFused), fNyq);
plot(lim*cosd(waveAngPk)*[-1 1], lim*sind(waveAngPk)*[-1 1], 'c-', 'LineWidth', 1.2);
leg{end+1} = 'peak wave vector';
xlim([-lim lim]); ylim([-lim lim]);
legend(leg, 'Location', 'southoutside', 'Box', 'off');
xlabel('f_x (cyc/deg)'); ylabel('f_y (cyc/deg)');
title('FFT magnitude (DC removed)');

% 3) ring at preferred (peak) SF, magnitude
nexttile;
plotTuning(theta, S.Rpeak, [0 0 0]);
ylabel('FFT magnitude');
title({sprintf('ring @ peak SF = %.3g cpd (magnitude)', S.prefSF_peak), ...
       sprintf('gOSI = %.3f', S.gOSI_peak)});

% 4) ring at input SF, magnitude
nexttile;
plotTuning(theta, S.Rin, [0 0 0]);
ylabel('FFT magnitude');
title({sprintf('ring @ %s (magnitude)', sfLabel), ...
       sprintf('gOSI = %.3f', S.gOSI_in)});

% 5) ring at input SF, power, baseline removed
nexttile;
plot(theta, S.Pin, '-', 'Color', [0.65 0.65 0.65], 'LineWidth', 1.2); hold on
plotTuning(theta, S.Pin0, [0 0 0]);
yline(S.baseline, 'r--', 'LineWidth', 1);
legend({'power', 'baseline-removed'}, ...
    'Location', 'best', 'Box', 'off');
ylabel('FFT power');
title({sprintf('ring @ %s (power)', sfLabel), ...
       sprintf('gOSI = %.3f (no baseline removal: %.3f)', ...
               S.gOSI_inPowerBase, S.gOSI_inPower)});
movegui('center');
end


function plotTuning(theta, r, col)
% Plot a stripe-frame tuning curve with a marker at its peak orientation.
plot(theta, r, '-', 'Color', col, 'LineWidth', 1.4); hold on
[~, k] = max(r);
xline(theta(k), 'c-', 'LineWidth', 1.5);
xlim([0 180]); xticks(0:45:180); box off
xlabel(sprintf('stripe orientation (deg)  [peak = %d]', theta(k)));
end


function g = gosiFun(r, thetaRad)
% Vector-strength OSI on the doubled angle.
s = sum(r);
if ~isfinite(s) || s <= 0
    g = NaN;
else
    g = abs(sum(r .* exp(2i * thetaRad))) / s;
end
end


function [r0, base] = removeBaseline(r, mode)
% Subtract a baseline from a tuning curve and clip at zero.
switch mode
    case 'median'
        base = median(r);
    case 'min'
        base = min(r);
    case 'orth'     % mean over +/-15 deg around the orthogonal orientation
        [~, k] = max(r);
        base = mean(r(mod(k - 1 + 90 + (-15:15), 180) + 1));
    otherwise
        error('Unknown baselineMode: %s', mode);
end
r0 = max(r - base, 0);
end


function P = padCentered(RF, My, Mx)
% Embed RF in the middle of a My x Mx field of zeros.
[Ny, Nx] = size(RF);
r0 = floor((My - Ny)/2);
c0 = floor((Mx - Nx)/2);
P = zeros(My, Mx);
P(r0 + (1:Ny), c0 + (1:Nx)) = RF;
end