function fig3_panel_c(cells,outFile,s)
% Panel C: two fixed-width cell blocks, each RF + grating + plaid phase 0.
fig = fig3_new_figure(s.PanelWidth,s.PanelCHeight);
allPosition = [];
for i = 1:2
    p = cells(i).info.positionStruct;
    allPosition = [allPosition,p.xs,p.ys,p.xsoff,p.ysoff]; %#ok<AGROW>
end
rfRadius = 1.08*max(abs(allPosition));
xyLim = [-rfRadius rfRadius];
rmax = s.PanelCRLim;
for i = 1:2
    c = cells(i); x0 = 0.18+(i-1)*3.48;
    fig3_plot_rf(fig,[x0 0.30 0.82 0.82],c,s,true,xyLim);

    % Rotate response coordinates, not tick labels: measured preference -> 0 deg.
    prefDirection = c.info.oris(c.info.prefIdx);
    theta = mod(c.info.oris-prefDirection,360);
    [theta,order] = sort(theta);
    grating = c.info.f1(order);
    fig3_plot_polar(fig,[x0+1.05 0.20 s.PolarSize s.PolarSize],theta, ...
        grating,[0 0 0],rmax,s,'Gratings');
    curves = [grating; c.info.pf1(s.PhaseIdx(1),order)];
    fig3_plot_polar(fig,[x0+2.24 0.20 s.PolarSize s.PolarSize],theta, ...
        curves,[0 0 0; s.PhaseColor(1,:)],rmax,s,'Plaid, 0^\circ');
    annotation(fig,'textbox',[0.005+(i-1)*0.49 0.47 0.06 0.2], ...
        'String',sprintf('cell %d',i),'EdgeColor','none','FontName',s.FontName, ...
        'FontSize',s.FontSize,'FontWeight','bold');
end
fig3_export(fig,outFile,s)
end
