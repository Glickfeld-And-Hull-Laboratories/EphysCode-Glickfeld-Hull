function fig3_panel_e_cell(cellData,cellNumber,outFile,s)
% One independently exported row of E. Polar and Z axes share size/baseline.
fig = fig3_new_figure(s.PanelWidth,s.PanelEHeight);
fig3_input_legend(fig,s)
polarY = 0.24; waveY = 1.58; waveH = 0.34; x = [0.18 1.47 2.76 4.05];
rmax = s.PanelCRLim;
prefDirection = cellData.info.oris(cellData.info.prefIdx);
theta = mod(cellData.info.oris-prefDirection,360);
[theta,order] = sort(theta);
grating = cellData.info.f1(order);
for i = 1:4
    k = s.PhaseIdx(i); color = s.PhaseColor(i,:);
    fig3_plot_subthreshold(fig,[x(i)+0.10 waveY 0.86 waveH],cellData,k, ...
        cellData.info.prefIdx,color,s,false);
    curves = [grating; cellData.info.pf1(k,order)];
    fig3_plot_polar(fig,[x(i) polarY s.PolarSize s.PolarSize],theta, ...
        curves,[0 0 0; color],rmax,s,sprintf('%d^\circ',s.PhaseDeg(i)));
end
fig3_plot_zpzc(fig,[5.70 polarY s.ZSize s.ZSize],cellData,s);
annotation(fig,'textbox',[0.005 0.40 0.07 0.15],'String',sprintf('cell %d',cellNumber), ...
    'EdgeColor','none','FontName',s.FontName,'FontSize',s.FontSize,'FontWeight','bold');
fig3_export(fig,outFile,s)
end
