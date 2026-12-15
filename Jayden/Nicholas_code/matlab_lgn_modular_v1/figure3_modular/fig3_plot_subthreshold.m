function ax = fig3_plot_subthreshold(fig,pos,cellData,phaseIndex,directionIndex,color,s,showLegend)
[t,g1,g2,sumWave] = fig3_component_waves(cellData,phaseIndex,directionIndex);
ax = axes(fig,'Units','inches','Position',pos); hold(ax,'on')
plot(ax,t,g1,'Color',[0.62 0.62 0.62],'LineWidth',s.SubthresholdLineWidth);
plot(ax,t,g2,'Color',[0.12 0.12 0.12],'LineWidth',s.SubthresholdLineWidth);
plot(ax,t,sumWave,'Color',color,'LineWidth',s.SubthresholdLineWidth);
axis(ax,'tight'); axis(ax,'off')
if showLegend
    legend(ax,{'+60^\circ input','-60^\circ input','linear sum'}, ...
        'Location','northoutside','Orientation','horizontal','Box','off', ...
        'FontSize',s.FontSize);
end
end
