function ax = fig3_plot_rf(fig,pos,cellData,s,showLegend,xyLim)
ax = axes(fig,'Units','inches','Position',pos); hold(ax,'on')
p = cellData.info.positionStruct;
scatter(ax,p.xs,p.ys,18,[0.35 0.35 0.35],'filled','MarkerEdgeColor','k');
scatter(ax,p.xsoff,p.ysoff,18,'w','filled','MarkerEdgeColor','k');
axis(ax,'equal'); xlim(ax,xyLim); ylim(ax,xyLim); box(ax,'on');
ax.PositionConstraint = 'innerposition'; fig3_format_axes(ax,s)
ax.XTick = []; ax.YTick = [];
if showLegend
    legend(ax,{'ON','OFF'},'Location','southoutside','Orientation','horizontal', ...
        'Box','off','FontSize',s.FontSize);
end
end
