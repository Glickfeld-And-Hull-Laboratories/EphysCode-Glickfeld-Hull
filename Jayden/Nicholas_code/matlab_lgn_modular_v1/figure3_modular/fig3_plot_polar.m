function pax = fig3_plot_polar(fig,pos,theta,curves,colors,rmax,s,titleText)
pax = polaraxes(fig,'Units','inches','Position',pos); hold(pax,'on')
theta = deg2rad(theta(:)); theta = [theta; theta(1)];
for i = 1:size(curves,1)
    y = curves(i,:); polarplot(pax,theta,[y(:); y(1)],'Color',colors(i,:), ...
        'LineWidth',s.DataLineWidth);
end
pax.RLim = [0 rmax];
rticks(pax,linspace(0,rmax,s.PolarRings+1));
rticklabels(pax,[repmat({''},1,s.PolarRings),{sprintf('%.1f Hz',rmax)}]);
thetaticks(pax,0:30:330);
thetaticklabels(pax,{'0°','','','90°','','','180°','','','270°','',''});
pax.FontName = s.FontName; pax.FontSize = s.FontSize;
pax.LineWidth = s.AxisLineWidth; pax.TickDir = 'out';
pax.RGrid = 'on'; pax.ThetaGrid = 'on'; pax.GridAlpha = 0.45;
pax.GridColor = [0.60 0.60 0.60]; pax.GridLineStyle = '-';
pax.RAxisLocation = 75; grid(pax,'on')
pax.PositionConstraint = 'innerposition';
title(pax,titleText,'FontSize',s.FontSize,'FontWeight','normal')
end
