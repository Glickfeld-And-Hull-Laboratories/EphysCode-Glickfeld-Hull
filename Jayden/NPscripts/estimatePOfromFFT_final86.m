function [prefOri, OSI, prefSF, R, theta, Rc, thetaC] = ...
    estimatePOfromFFT_final86(RF, xgrid, ygrid, SF, pad, doPlot)
% estimatePOfromFFT_final86
% Project-specific copy of estimatePOfromFFT used by the final-86-cell
% in-vivo SF analysis. It has a new name so the original lab function is
% never replaced or shadowed.
%
% prefOri is STRIPE orientation (degrees, modulo 180). The corresponding
% grating motion/wave-vector direction is mod(prefOri-90,180).

if nargin < 4, SF = []; end
if nargin < 5 || isempty(pad), pad = 1; end
if nargin < 6 || isempty(doPlot), doPlot = false; end

dx = mean(diff(xgrid));
dy = mean(diff(ygrid));
Nx = numel(xgrid); Ny = numel(ygrid);
Mx = Nx*pad; My = Ny*pad;

F = fftshift(fft2(padCenteredFinal86(RF, My, Mx)));
fx = (-floor(Mx/2):ceil(Mx/2)-1)/(Mx*dx);
fy = (-floor(My/2):ceil(My/2)-1)/(My*dy);
[FX,FY] = meshgrid(fx,fy);
FY = -FY;

mag = abs(F);
mag(FX==0 & FY==0) = 0;

theta = 0:179;
thetaRad = deg2rad(theta);

if isempty(SF)
    [~,idx] = max(mag(:));
    prefOri = mod(atan2d(FY(idx),FX(idx)),180);
    prefSF = hypot(FX(idx),FY(idx));

    ang = mod(atan2d(FY,FX),180);
    binIdx = mod(round(ang),180)+1;
    R = accumarray(binIdx(:),mag(:),[180,1],@sum)';
    ringSF = prefSF;
else
    R = interp2(FX,FY,mag,SF*cosd(theta),SF*sind(theta),'linear',0);
    [~,kmax] = max(R);
    prefOri = theta(kmax);
    prefSF = SF;
    ringSF = SF;
end

Rring = interp2(FX,FY,mag,ringSF*cosd(theta),ringSF*sind(theta),'linear',0);

% Convert wave-vector angle to stripe orientation.
prefOri = mod(prefOri+90,180);
R = circshift(R,90);
Rring = circshift(Rring,90);

denominator = sum(R);
if denominator > eps
    OSI = abs(sum(R.*exp(2i*thetaRad)))/denominator;
else
    OSI = NaN;
end

thetaC = -90:89;
Rc = circshift(Rring,90-mod(round(prefOri),180));

if doPlot
    localPlotDiagFinal86(RF,xgrid,ygrid,SF,pad,prefOri,prefSF);
end
end

function localPlotDiagFinal86(RF,xgrid,ygrid,SF,pad,prefOri,prefSF)
dx = mean(diff(xgrid)); dy = mean(diff(ygrid));
Nx = numel(xgrid); Ny = numel(ygrid);
theta = 0:179;
useRing = ~isempty(SF);
if useRing, rad = SF; else, rad = prefSF; end
waveAng = mod(prefOri-90,180);
pads = [1 pad];
labels = {'original',sprintf('padded %dx',pad)};

figure('Name','estimatePOfromFFT final-86 diagnostics','Color','w');
tl = tiledlayout(2,3,'TileSpacing','compact','Padding','compact');
if useRing
    modeText = sprintf('ring at stimulus SF = %.3g',SF);
else
    modeText = sprintf('whole spectrum, peak SF = %.3g',prefSF);
end
title(tl,sprintf('%s | final prefOri = %.1f deg',modeText,prefOri));

for viewIndex = 1:2
    Mx = Nx*pads(viewIndex); My = Ny*pads(viewIndex);
    P = padCenteredFinal86(RF,My,Mx);
    xp = mean(xgrid)+((0:Mx-1)-(Mx-1)/2)*dx;
    yp = mean(ygrid)+((0:My-1)-(My-1)/2)*dy;
    nexttile; imagesc(xp,yp,P); colormap(gca,gray); axis image
    xlabel('x (deg)'); ylabel('y (deg)'); title(['RF, ' labels{viewIndex}]);

    F = fftshift(fft2(P));
    fx = (-floor(Mx/2):ceil(Mx/2)-1)/(Mx*dx);
    fy = (-floor(My/2):ceil(My/2)-1)/(My*dy);
    fyAsc = fliplr(-fy);
    magFlip = flipud(abs(F));
    [FXg,FYg] = meshgrid(fx,fyAsc);
    magFlip(FXg==0 & FYg==0) = 0;

    nexttile; imagesc(fx,fyAsc,magFlip); axis xy; colormap(gca,gray); hold on
    t = linspace(0,2*pi,361);
    plot(rad*cos(t),rad*sin(t),'r--','LineWidth',1);
    lim = max(2.5*rad,eps);
    plot(lim*cosd(waveAng)*[-1 1],lim*sind(waveAng)*[-1 1], ...
        'c-','LineWidth',1.5);
    xlim([-lim lim]); ylim([-lim lim]); axis square
    xlabel('f_x (cyc/deg)'); ylabel('f_y (cyc/deg)');
    title(['FFT, ' labels{viewIndex}]);

    if useRing
        Rtune = interp2(fx,fyAsc,magFlip,rad*cosd(theta),rad*sind(theta),'linear',0);
    else
        ang = mod(atan2d(FYg,FXg),180);
        binIdx = mod(round(ang),180)+1;
        Rtune = accumarray(binIdx(:),magFlip(:),[180 1])';
    end
    Rtune = circshift(Rtune,90);
    nexttile; plot(theta,Rtune,'k','LineWidth',1.2); hold on
    xline(prefOri,'c-','LineWidth',1.5);
    xlim([0 180]); xticks(0:45:180); box off
    xlabel('stripe orientation (deg)'); ylabel('FFT magnitude');
    title(['tuning, ' labels{viewIndex}]);
end
end

function P = padCenteredFinal86(RF,My,Mx)
[Ny,Nx] = size(RF);
r0 = floor((My-Ny)/2);
c0 = floor((Mx-Nx)/2);
P = zeros(My,Mx);
P(r0+(1:Ny),c0+(1:Nx)) = RF;
end
