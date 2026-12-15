function fig = JM_parameter_gui()
%JM_PARAMETER_GUI Interactive version of the supplied _JM numerical model.
% Run JM_parameter_gui in MATLAB. No external model files are required.
% Phase statistics use 0:2:358 degrees and the original 12 directions.
fig = figure('Name','JM model parameter explorer','NumberTitle','off', ...
    'Color','w','Position',[50 100 1500 670]);
names = {'Spatial offset','Stimulus wavelength','sigma_x','sigma_y', ...
    'OFF phase lag (deg)','Threshold'};
limits = [0 10; 2 60; .2 15; .2 15; 0 180; 0 .5];
defaults = [2 20 3 3.5 36 .12];
sliders = gobjects(1,6); edits = gobjects(1,6);
for j = 1:6
    y = .88-(j-1)*.105;
    uicontrol(fig,'Style','text','Units','normalized', ...
        'Position',[.025 y+.035 .25 .035],'String',names{j}, ...
        'BackgroundColor','w','HorizontalAlignment','left');
    sliders(j) = uicontrol(fig,'Style','slider','Units','normalized', ...
        'Position',[.025 y .23 .035],'Min',limits(j,1), ...
        'Max',limits(j,2),'Value',defaults(j),'Callback',@refresh);
    edits(j) = uicontrol(fig,'Style','edit','Units','normalized', ...
        'Position',[.265 y .075 .04],'String',num2str(defaults(j)), ...
        'Callback',@(src,evt) editValue(src,j));
end
uicontrol(fig,'Style','pushbutton','Units','normalized', ...
    'Position',[.025 .16 .15 .045],'String','sigma_y = 3.5', ...
    'Callback',@(~,~) preset(3.5));
uicontrol(fig,'Style','pushbutton','Units','normalized', ...
    'Position',[.19 .16 .15 .045],'String','sigma_y = 5', ...
    'Callback',@(~,~) preset(5));
status = uicontrol(fig,'Style','text','Units','normalized', ...
    'Position',[.025 .025 .32 .12],'BackgroundColor','w', ...
    'HorizontalAlignment','left','String','');
ax = axes('Parent',fig,'Position',[.40 .40 .27 .52]);
axTune = axes('Parent',fig,'Position',[.40 .09 .27 .21]);
axBaseline = axes('Parent',fig,'Position',[.75 .57 .23 .35]);
axAmplitude = axes('Parent',fig,'Position',[.75 .10 .23 .35]);
% Retain listeners so dragging updates continuously on supported releases.
listeners = cell(1,6);
for j = 1:6
    try
        listeners{j} = addlistener(sliders(j),'ContinuousValueChange',@refresh);
    catch
        % The normal slider callback still updates on release.
    end
end
setappdata(fig,'sliderListeners',listeners);
refresh();

    function editValue(src,index)
        value = str2double(get(src,'String'));
        if isfinite(value) && isreal(value)
            set(sliders(index),'Value',min(limits(index,2),max(limits(index,1),value)));
        end
        refresh();
    end

    function preset(sy)
        values = defaults; values(4) = sy;
        for index = 1:6, set(sliders(index),'Value',values(index)); end
        refresh();
    end

    function refresh(varargin)
        values = arrayfun(@(s) get(s,'Value'),sliders);
        for index = 1:6, set(edits(index),'String',sprintf('%.4g',values(index))); end
        [phase,zp,zc,dirs,grating] = compute(values);
        difference = zp-zc;
        valid = isfinite(difference) & imag(difference)==0;
        cla(ax); hold(ax,'on');
        plot(ax,phase,zp,'b--','LineWidth',1);
        plot(ax,phase,zc,'r--','LineWidth',1);
        plot(ax,phase,difference,'k-','LineWidth',2);
        if all(valid)
            baseline = mean(difference);
            amplitude = max(difference)-min(difference);
            plot(ax,[0 360],[baseline baseline],':','Color',[.3 .6 .3]);
            message = sprintf('Elongation = %.3f\nAverage Zp-Zc = %.4f\nRange Zp-Zc = %.4f', ...
                values(4)/values(3),baseline,amplitude);
        else
            message = sprintf('Elongation = %.3f\nZ statistics undefined: silent responses or degenerate correlations.',values(4)/values(3));
        end
        hold(ax,'off'); grid(ax,'on'); xlim(ax,[0 360]);
        xlabel(ax,'Plaid relative phase (deg)'); ylabel(ax,'Z score');
        title(ax,'Phase tuning and Zp - Zc');
        legend(ax,{'Zp','Zc','Zp - Zc'},'Location','best');
        plot(axTune,dirs,grating,'k-o','LineWidth',1.5);
        xlim(axTune,[0 360]); grid(axTune,'on');
        xlabel(axTune,'Grating direction (deg)'); ylabel(axTune,'Thresholded F1');
        set(status,'String',message);
        % Sweep sigma_y at fixed sigma_x and all other current parameters.
        % Include the selected ratio exactly, including ratios below one.
        selectedRatio = values(4)/values(3);
        ratios = unique([linspace(.5,3,41),selectedRatio]);
        means = nan(size(ratios)); ranges = means;
        for sweepIndex = 1:numel(ratios)
            sweepValues = values;
            sweepValues(4) = values(3)*ratios(sweepIndex);
            [~,sweepZp,sweepZc] = compute(sweepValues);
            d = sweepZp-sweepZc;
            if all(isfinite(d)) && isreal(d)
                means(sweepIndex) = mean(d);
                ranges(sweepIndex) = max(d)-min(d);
            end
        end
        plotSweep(axBaseline,ratios,means,selectedRatio, ...
            'Baseline: mean(Zp - Zc)','Mean Zp - Zc');
        plotSweep(axAmplitude,ratios,ranges,selectedRatio, ...
            'Amplitude: range(Zp - Zc)','max - min of Zp - Zc');
        setappdata(fig,'results',struct('parameters',values,'phase',phase, ...
            'Zp',zp,'Zc',zc,'Zp_minus_Zc',difference, ...
            'elongation',ratios,'baseline',means,'amplitude',ranges));
        drawnow limitrate;
    end
end

function plotSweep(ax,x,y,selected,titleText,yText)
plot(ax,x,y,'k-','LineWidth',1.6); hold(ax,'on');
index = find(x==selected,1);
plot(ax,x(index),y(index),'ro','MarkerFaceColor','r','MarkerSize',6);
xline(ax,selected,':','Color',[.7 .2 .2]); hold(ax,'off');
grid(ax,'on'); xlabel(ax,'Elongation (sigma_y / sigma_x)');
ylabel(ax,yText); title(ax,titleText);
end

function [phase,zp,zc,dirs,g] = compute(p)
dirs = 0:30:330; phase = 0:2:358; t = 2*pi*(0:359)/360;
k = 2*pi/p(2);
W = .5*exp(-.5*k^2*(p(3)^2*cosd(dirs).^2+p(4)^2*sind(dirs).^2)) ...
    .*(1-exp(1i*k*p(1)*cosd(dirs))*exp(-1i*deg2rad(p(5))));
g = f1(W,p(6),t); component = circshift(g,2)+circshift(g,-2);
zp = nan(size(phase)); zc = zp;
rt = correlation(g,component);
for j = 1:numel(phase)
    plaid = f1(W(mod((0:11)+2,12)+1)+ ...
        exp(1i*deg2rad(phase(j)))*W(mod((0:11)-2,12)+1),p(6),t);
    rp = correlation(plaid,g); rc = correlation(plaid,component);
    Rp = (rp-rc*rt)/sqrt((1-rc^2)*(1-rt^2));
    Rc = (rc-rp*rt)/sqrt((1-rp^2)*(1-rt^2));
    if isreal(Rp) && isfinite(Rp) && abs(Rp)<1, zp(j)=3*atanh(Rp); end
    if isreal(Rc) && isfinite(Rc) && abs(Rc)<1, zc(j)=3*atanh(Rc); end
end
end

function r = correlation(a,b)
a = a-mean(a); b = b-mean(b);
denominator = norm(a)*norm(b);
if denominator == 0, r = NaN; else, r = sum(a.*b)/denominator; end
end

function amplitude = f1(W,threshold,t)
s = max(0,real(W(:)*exp(1i*t))-threshold);
amplitude = reshape(abs((2/numel(t))*(s*exp(-1i*t)')),size(W));
end
