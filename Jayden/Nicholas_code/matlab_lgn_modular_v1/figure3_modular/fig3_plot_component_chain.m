function ax = fig3_plot_component_chain(fig,pos,waves,yLim,color,s,showLabels,showScale)
% Three spatially separated traces on one raw, shared response scale.
ax = axes(fig,'Units','inches','Position',pos); hold(ax,'on')
u = linspace(0,1,numel(waves.g1)); x0 = [0 1.38 2.98];
plot(ax,x0(1)+u,waves.g1,'Color',[0.12 0.12 0.12], ...
    'LineWidth',s.SubthresholdLineWidth)
plot(ax,x0(2)+u,waves.g2,'Color',[0.62 0.62 0.62], ...
    'LineWidth',s.SubthresholdLineWidth)
plot(ax,x0(3)+u,waves.sum,'Color',color, ...
    'LineWidth',s.SubthresholdLineWidth)
text(ax,1.19,0,'+','HorizontalAlignment','center','FontSize',s.FontSize+2)
text(ax,2.69,0,'\rightarrow','HorizontalAlignment','center', ...
    'FontSize',s.FontSize+3,'Interpreter','tex')
xlim(ax,[-0.30 4.08]); ylim(ax,yLim); axis(ax,'off')
if showLabels
    y = yLim(2)*0.91;
    text(ax,0.50,y,'component 1','HorizontalAlignment','center','FontSize',s.FontSize)
    text(ax,1.88,y,'component 2','HorizontalAlignment','center','FontSize',s.FontSize)
    text(ax,3.48,y,'linear sum','HorizontalAlignment','center','FontSize',s.FontSize)
end
if showScale
    scale = nice_scale(0.45*diff(yLim)); x = -0.18; y0 = yLim(1)*0.55;
    plot(ax,[x x],[y0 y0+scale],'k','LineWidth',s.AxisLineWidth)
    text(ax,x-0.05,y0+scale/2,sprintf('%.2g Hz',scale),'Rotation',90, ...
        'HorizontalAlignment','center','VerticalAlignment','bottom','FontSize',s.FontSize)
end
end

function value = nice_scale(target)
p = 10^floor(log10(target)); q = target/p;
if q<1.5, q=1; elseif q<3.5, q=2; elseif q<7.5, q=5; else, q=10; end
value = q*p;
end
