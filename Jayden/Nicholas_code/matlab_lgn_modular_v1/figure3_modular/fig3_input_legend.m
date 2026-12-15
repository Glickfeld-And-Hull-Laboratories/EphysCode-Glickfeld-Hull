function fig3_input_legend(fig,s)
% Independent legend strip: never resizes a response axes.
ax = axes(fig,'Units','inches','Position',[0.34 2.16 3.45 0.16]); hold(ax,'on')
x = [0 0.36 1.20 1.56 2.38 2.74]; y = 0.5*ones(size(x));
plot(ax,x(1:2),y(1:2),'Color',[0.62 0.62 0.62],'LineWidth',s.SubthresholdLineWidth)
plot(ax,x(3:4),y(3:4),'Color',[0.12 0.12 0.12],'LineWidth',s.SubthresholdLineWidth)
plot(ax,x(5:6),y(5:6),'Color',s.PhaseColor(1,:),'LineWidth',s.SubthresholdLineWidth)
text(ax,0.43,0.5,'+60° input','VerticalAlignment','middle','FontSize',s.FontSize)
text(ax,1.63,0.5,'-60° input','VerticalAlignment','middle','FontSize',s.FontSize)
text(ax,2.81,0.5,'linear sum','VerticalAlignment','middle','FontSize',s.FontSize)
xlim(ax,[0 4.0]); ylim(ax,[0 1]); axis(ax,'off')
end
