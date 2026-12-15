function ax = fig3_plot_zpzc(fig,pos,cellData,s)
ax = axes(fig,'Units','inches','Position',pos); hold(ax,'on')
T = 1.28;
if isfield(s,'ZThreshold'), T = s.ZThreshold; end
lo = s.ZLim(1); hi = s.ZLim(2);
% PDS: Zp>T and Zp-Zc>T.  CDS: Zc>T and Zc-Zp>T.
plot(ax,[lo 0],[T T],'k--','LineWidth',s.AxisLineWidth)
plot(ax,[0 hi-T],[T hi],'k--','LineWidth',s.AxisLineWidth)
plot(ax,[T T],[lo 0],'k--','LineWidth',s.AxisLineWidth)
plot(ax,[T hi],[0 hi-T],'k--','LineWidth',s.AxisLineWidth)
phaseIndex = s.PhaseIdx;
if numel(cellData.Zp)==numel(s.PhaseIdx), phaseIndex = 1:numel(s.PhaseIdx); end
for i = 1:numel(phaseIndex)
    k = phaseIndex(i);
    % Keep an out-of-range phase visible at the boundary instead of losing it.
    inset = 0.025*diff(s.ZLim);
    zc = min(max(cellData.Zc(k),s.ZLim(1)+inset),s.ZLim(2)-inset);
    zp = min(max(cellData.Zp(k),s.ZLim(1)+inset),s.ZLim(2)-inset);
    scatter(ax,zc,zp,30,s.PhaseColor(i,:), ...
        'filled','MarkerEdgeColor','w','LineWidth',0.5);
end
xlim(ax,s.ZLim); ylim(ax,s.ZLim); xticks(ax,s.ZTicks); yticks(ax,s.ZTicks)
xlabel(ax,'Z_c'); ylabel(ax,'Z_p'); axis(ax,'square'); grid(ax,'off');
fig3_format_axes(ax,s)
end
