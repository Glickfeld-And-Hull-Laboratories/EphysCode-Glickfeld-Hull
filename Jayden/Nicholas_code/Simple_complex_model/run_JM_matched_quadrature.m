function results = run_JM_matched_quadrature(parameters)
% Matched simple/complex comparison using the original _JM filter.
% Usage: results=run_JM_matched_quadrature([2 20 3 3.5 36 .12]);
% Spatial quadrature is the Hilbert transform along x: H90=-i*sign(kx)*H0.
% This retains the original ON/OFF filter EXACTLY as the 0-degree input.
% Hilbert transformation is applied to BOTH ON and OFF spatial profiles;
% the OFF temporal delay is identical in every branch. The 180/270 inputs
% are sign reversals. This is not the previous random Gabor model.
% As in _JM, theta labels use exp(+i*k*x+i*t), not physical motion direction.
if nargin<1, parameters=[2 20 3 3.5 36 .12]; end
validateattributes(parameters,{'numeric'},{'vector','numel',6,'finite','real'});
assert(all(parameters(2:4)>0)&&parameters(6)>=0,'Invalid wavelength, sigmas or threshold.');
ratio=unique([linspace(1,3,51),parameters(4)/parameters(3)]);
dirs=0:30:330; phase=0:6:354; t=2*pi*(0:359)/360;
Z=nan(numel(ratio),numel(phase),2);
grating=zeros(numel(ratio),12,2);
for c=1:numel(ratio)
    p=parameters; p(4)=p(3)*ratio(c); k=2*pi/p(2);
    W=.5*exp(-.5*k^2*(p(3)^2*cosd(dirs).^2+p(4)^2*sind(dirs).^2)) ...
        .*(1-exp(1i*k*p(1)*cosd(dirs))*exp(-1i*deg2rad(p(5))));
    q=sign(cosd(dirs)); q(abs(cosd(dirs))<1e-12)=0;
    H=[W;-1i*q.*W;-W;1i*q.*W];
    [gSimple,gComplex]=measure(H,p(6),t);
    grating(c,:,1)=gSimple; grating(c,:,2)=gComplex;
    ip=mod((0:11)+2,12)+1; im=mod((0:11)-2,12)+1;
    for ph=1:numel(phase)
        plaidH=H(:,ip)+exp(1i*deg2rad(phase(ph)))*H(:,im);
        [ps,pc]=measure(plaidH,p(6),t);
        Z(c,ph,1)=score(gSimple,ps);
        Z(c,ph,2)=score(gComplex,pc);
    end
end
baseline=nan(numel(ratio),2); amplitude=baseline;
for version=1:2
    d=Z(:,:,version); ok=all(isfinite(d),2);
    baseline(ok,version)=mean(d(ok,:),2);
    amplitude(ok,version)=max(d(ok,:),[],2)-min(d(ok,:),[],2);
end
results=struct('parameters',parameters,'elongation',ratio(:),'phase_deg',phase, ...
    'Zp_minus_Zc',Z,'baseline',baseline,'amplitude',amplitude,'grating',grating, ...
    'labels',{{'JM simple: thresholded F1','JM quadrature: pooled mean energy'}}, ...
    'quadrature_definition','spatial Hilbert transform along x', ...
    'energy_definition','cycle mean of sum of four squared thresholded outputs / 2');
fig=figure('Color','w','Position',[60 60 1100 700]);
subplot(2,2,1); plot(ratio,baseline,'LineWidth',1.5); grid on;
xlabel('sigma_y / sigma_x'); ylabel('Mean Zp - Zc'); legend('JM simple','JM quadrature');
subplot(2,2,2); plot(ratio,amplitude,'LineWidth',1.5); grid on;
xlabel('sigma_y / sigma_x'); ylabel('Range of Zp - Zc'); legend('JM simple','JM quadrature');
[~,index]=min(abs(ratio-parameters(4)/parameters(3)));
subplot(2,2,3); plot(phase,squeeze(Z(index,:,:)),'LineWidth',1.5); grid on;
xlabel('Plaid relative phase (deg)'); ylabel('Zp - Zc'); legend('JM simple','JM quadrature');
subplot(2,2,4); plot(dirs,squeeze(grating(index,:,:)),'-o'); grid on;
xlabel('Direction label (deg)'); ylabel('Response (different units)'); legend('Simple F1','Quadrature energy');
% Show spatial profiles before temporal delay, separately for ON and OFF.
extent=4*max(parameters(3:4))+abs(parameters(1));
N=512; x=(-N/2:N/2-1)*(2*extent/N); [xx,yy]=meshgrid(x);
on=exp(-.5*((xx/parameters(3)).^2+(yy/parameters(4)).^2));
off=exp(-.5*(((xx-parameters(1))/parameters(3)).^2+(yy/parameters(4)).^2));
freq=[0:N/2-1 -N/2:-1]; multiplier=-1i*sign(freq); multiplier(N/2+1)=0;
onQ=real(ifft(bsxfun(@times,fft(on,[],2),multiplier),[],2));
offQ=real(ifft(bsxfun(@times,fft(off,[],2),multiplier),[],2));
rfFig=figure('Color','w','Position',[80 80 1250 600]);
onFilters=cat(3,on,onQ,-on,-onQ); offFilters=cat(3,off,offQ,-off,-offQ);
for j=1:4
    subplot(2,4,j); imagesc(x,x,onFilters(:,:,j)); axis image xy; caxis([-1 1]);
    title(sprintf('ON: phase %d deg',90*(j-1))); xlabel('deg'); ylabel('deg');
    subplot(2,4,j+4); imagesc(x,x,offFilters(:,:,j)); axis image xy; caxis([-1 1]);
    title(sprintf('OFF: lag %.0f deg',parameters(5))); xlabel('deg'); ylabel('deg');
end
sgtitle('Columns: four filters. ON minus delayed OFF; quadrature profiles shown separately.');
results.RF=struct('x_deg',x,'ON',onFilters,'OFF',offFilters, ...
    'note','Finite periodic FFT approximation for visualization; responses use analytic Hilbert multiplier.');
out=fileparts(mfilename('fullpath'));
save(fullfile(out,'JM_matched_quadrature.mat'),'results');
exportgraphics(fig,fullfile(out,'JM_matched_quadrature.png'),'Resolution',180);
exportgraphics(rfFig,fullfile(out,'JM_matched_quadrature_RF.png'),'Resolution',180);
writetable(table(ratio(:),baseline(:,1),baseline(:,2),amplitude(:,1),amplitude(:,2), ...
    'VariableNames',{'elongation','simple_mean','quadrature_mean','simple_range','quadrature_range'}), ...
    fullfile(out,'JM_matched_quadrature.csv'));
end

function [simple,complexResponse]=measure(H,threshold,t)
nDirs=size(H,2); pooled=zeros(nDirs,numel(t)); simple=zeros(1,nDirs);
for j=1:4
    s=max(0,real(H(j,:).'*exp(1i*t))-threshold);
    pooled=pooled+s.^2;
    if j==1, simple=((2/numel(t))*abs(s*exp(-1i*t).')).'; end
end
complexResponse=mean(pooled,2).'/2;
end

function d=score(g,p)
c=circshift(g,2)+circshift(g,-2);
rp=cor(g,p); rc=cor(c,p); rt=cor(g,c);
Rp=(rp-rc*rt)/sqrt((1-rc^2)*(1-rt^2));
Rc=(rc-rp*rt)/sqrt((1-rp^2)*(1-rt^2)); d=NaN;
if isreal(Rp)&&isreal(Rc)&&isfinite(Rp)&&isfinite(Rc)&&abs(Rp)<1&&abs(Rc)<1
    d=3*(atanh(Rp)-atanh(Rc));
end
end

function r=cor(a,b)
a=a-mean(a); b=b-mean(b); den=norm(a)*norm(b);
if den==0, r=NaN; else, r=sum(a.*b)/den; end
end
