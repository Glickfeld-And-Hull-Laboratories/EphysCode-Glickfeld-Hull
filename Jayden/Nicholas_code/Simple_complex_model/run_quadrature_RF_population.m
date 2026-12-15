function results = run_quadrature_RF_population(nCells,lagDeg)
% Four-filter spatiotemporal quadrature population, phases 0/90/180/270.
% Usage: results = run_quadrature_RF_population(300);
% Each filter combines a direct spatial Gabor with a delayed Gabor 90 deg
% away: H_phi = (F_phi + exp(-i*lagDeg)*F_(phi+90))/sqrt(2).
% Delay is specified at the 1-Hz stimulus frequency. lagDeg=90 is 0.25 s.
% Cycle-mean response = 0.5*sum_j(mean_t(r_j(t)^2)); the outer 0.5
% compensates for duplicate opposite-polarity filters. No half-wave stage.
% Plaids have 120-degree component separation and equal temporal frequency.
% Each component has contrast 0.5 (grating contrast = 1).
% Baseline = phase mean(Zp-Zc); amplitude = phase max minus min.
% No threshold, normalization, noise, or additional pattern pooling.
if nargin<1, nCells=300; end
if nargin<2, lagDeg=90; end
validateattributes(nCells,{'numeric'},{'scalar','integer','positive'});
validateattributes(lagDeg,{'numeric'},{'scalar','real','finite','>=',0,'<=',180});
rng(17);
dirs=0:30:330; phase=0:2:358; k=2*pi/20;
sx=2+3*rand(nCells,1); elongation=1+3*rand(nCells,1);
sy=sx.*elongation; orientation=180*rand(nCells,1);
wavelength=14+12*rand(nCells,1);
centers=4*(rand(nCells,2)-.5);
zp=nan(nCells,numel(phase)); zc=zp;
grating=zeros(nCells,12); plaid=zeros(nCells,12,numel(phase));
filterPhases=[0 90 180 270]; temporalFrequencyHz=1;
weights=complex(zeros(nCells,4,12)); dsi=zeros(nCells,1);
for c=1:nCells
    % Fourier responses of Gaussian*cos(k0*u), Gaussian*sin(k0*u).
    % Gaussian integral is normalized to one; axes rotate with the RF.
    u=k*cosd(dirs-orientation(c)); v=k*sind(dirs-orientation(c));
    k0=2*pi/wavelength(c);
    plus=exp(-.5*(sx(c)^2*(u+k0).^2+sy(c)^2*v.^2));
    minus=exp(-.5*(sx(c)^2*(u-k0).^2+sy(c)^2*v.^2));
    shift=exp(1i*k*(centers(c,1)*cosd(dirs)+centers(c,2)*sind(dirs)));
    E=.5*(plus+minus).*shift;
    O=(plus-minus)/(2i).*shift;
    % Spatial phase convention: F_phi=G*cos(k0*u-phi), so F90=odd.
    % All FOUR outputs are constructed and explicitly pooled.
    spatial=[E;O;-E;-O];
    H=(spatial+exp(-1i*deg2rad(lagDeg))*spatial([2 3 4 1],:))/sqrt(2);
    weights(c,:,:)=reshape(H,[1 4 12]);
    g=.25*sum(abs(H).^2,1); grating(c,:)=g;
    [preferredResponse,prefIndex]=max(g);
    nullResponse=g(mod(prefIndex-1+6,12)+1);
    dsi(c)=(preferredResponse-nullResponse)/(preferredResponse+nullResponse+eps);
    component=circshift(g,2)+circshift(g,-2);
    ip=mod((0:11)+2,12)+1; im=mod((0:11)-2,12)+1;
    for p=1:numel(phase)
        plaidH=.5*(H(:,ip)+exp(1i*deg2rad(phase(p)))*H(:,im));
        response=.25*sum(abs(plaidH).^2,1);
        plaid(c,:,p)=response;
        [zp(c,p),zc(c,p)]=scores(g,component,response);
    end
end
d=zp-zc; valid=all(isfinite(d),2);
baseline=nan(nCells,1); amplitude=baseline;
baseline(valid)=mean(d(valid,:),2);
amplitude(valid)=max(d(valid,:),[],2)-min(d(valid,:),[],2);
parameters=table(sx,sy,elongation,orientation,wavelength,centers(:,1),centers(:,2), ...
    baseline,amplitude,valid,'VariableNames',{'sigma_x','sigma_y','elongation', ...
    'orientation_deg','RF_wavelength','center_x','center_y', ...
    'mean_Zp_minus_Zc','range_Zp_minus_Zc','valid'});
parameters.DSI=dsi;
results=struct('parameters',parameters,'phase_deg',phase,'directions_deg',dirs, ...
    'Zp',zp,'Zc',zc,'Zp_minus_Zc',d,'grating',grating,'plaid',plaid, ...
    'stimulus_wavelength',20,'component_separation_deg',120, ...
    'response_measure','cycle-mean four-filter spatiotemporal energy', ...
    'filter_phases_deg',filterPhases,'number_of_filters',4, ...
    'temporal_frequency_Hz',temporalFrequencyHz,'lag_deg',lagDeg, ...
    'delay_seconds',lagDeg/(360*temporalFrequencyHz),'filter_weights',weights, ...
    'filter_definition','H_phi=(F_phi+exp(-i*lag)*F_(phi+90))/sqrt(2)', ...
    'direction_convention','labels theta; exp(+i*k*x+i*omega*t) translates opposite theta');
fig=figure('Color','w','Position',[60 60 1250 760]);
subplot(2,3,1); imagesc(phase,1:nCells,d); colorbar;
xlabel('Relative plaid phase (deg)'); ylabel('Cell'); title('Population Zp - Zc');
subplot(2,3,2); scatter(elongation(valid),baseline(valid),18,'filled');
xlabel('sigma_y / sigma_x'); ylabel('Mean Zp - Zc'); title('Baseline'); grid on;
subplot(2,3,3); scatter(elongation(valid),amplitude(valid),18,'filled');
xlabel('sigma_y / sigma_x'); ylabel('Range of Zp - Zc'); title('Amplitude'); grid on;
subplot(2,3,4); scatter(baseline(valid),amplitude(valid),18,elongation(valid),'filled');
xlabel('Mean Zp - Zc'); ylabel('Range of Zp - Zc'); colorbar; title('Color = elongation'); grid on;
subplot(2,3,5); histogram(baseline(valid)); xlabel('Mean Zp - Zc'); ylabel('Cells');
subplot(2,3,6); histogram(amplitude(valid)); xlabel('Range of Zp - Zc'); ylabel('Cells');
out=fileparts(mfilename('fullpath'));
print(fig,fullfile(out,'quadrature_population.png'),'-dpng','-r180');
writetable(parameters,fullfile(out,'quadrature_population.csv'));
save(fullfile(out,'quadrature_population.mat'),'results');
% Each spatiotemporal filter has direct and delayed spatial components.
example=find(valid,1);
if isempty(example), example=1; end
if ~isempty(example)
    c=example; extent=4*max(sx(c),sy(c));
    [x,y]=meshgrid(linspace(-extent,extent,161));
    u=(x-centers(c,1))*cosd(orientation(c))+(y-centers(c,2))*sind(orientation(c));
    v=-(x-centers(c,1))*sind(orientation(c))+(y-centers(c,2))*cosd(orientation(c));
    envelope=exp(-.5*((u/sx(c)).^2+(v/sy(c)).^2));
    f=figure('Color','w','Position',[100 100 1200 650]);
    for j=1:4
        subplot(2,4,j);
        imagesc(envelope.*cos(2*pi*u/wavelength(c)-deg2rad(filterPhases(j))));
        axis image; caxis([-1 1]); title(sprintf('Direct: %d deg',filterPhases(j)));
        subplot(2,4,j+4);
        imagesc(envelope.*cos(2*pi*u/wavelength(c)-deg2rad(filterPhases(j)+90)));
        axis image; caxis([-1 1]); title(sprintf('Delayed: %d deg',mod(filterPhases(j)+90,360)));
    end
    sgtitle(sprintf('Cell %d: four filters; delayed components lag by %.1f deg',c,lagDeg));
    print(f,fullfile(out,'quadrature_four_filters.png'),'-dpng','-r180');
    f=figure('Color','w','Position',[100 100 900 340]);
    subplot(1,2,1); plot(dirs,grating(c,:),'k-o'); grid on;
    xlabel('Direction label (deg)'); ylabel('Energy'); title(sprintf('DSI %.3f',dsi(c)));
    subplot(1,2,2); plot(phase,d(c,:),'k','LineWidth',1.5); grid on;
    xlabel('Relative plaid phase (deg)'); ylabel('Zp - Zc'); title(sprintf('Example cell %d',c));
    print(f,fullfile(out,'quadrature_example.png'),'-dpng','-r180');
end
fprintf('%d/%d cells have finite Z scores at every phase.\n',sum(valid),nCells);
fprintf('Invalid cells retained as NaN and excluded from population summaries.\n');
end

function [zp,zc]=scores(pattern,component,response)
rp=cor(response,pattern); rc=cor(response,component); rt=cor(pattern,component);
Rp=(rp-rc*rt)/sqrt((1-rc^2)*(1-rt^2));
Rc=(rc-rp*rt)/sqrt((1-rp^2)*(1-rt^2));
zp=NaN; zc=NaN;
% Match _JM: Fisher transform of partial correlations, scaled by sqrt(N-3).
% Exclude singular values instead of clipping them into artificial peaks.
if isreal(Rp)&&isfinite(Rp)&&abs(Rp)<1, zp=3*atanh(Rp); end
if isreal(Rc)&&isfinite(Rc)&&abs(Rc)<1, zc=3*atanh(Rc); end
end

function r=cor(a,b)
a=a-mean(a); b=b-mean(b); denominator=norm(a)*norm(b);
if denominator<eps*max(norm(a),norm(b))
    r=NaN;
else
    r=sum(a.*b)/denominator;
end
end
