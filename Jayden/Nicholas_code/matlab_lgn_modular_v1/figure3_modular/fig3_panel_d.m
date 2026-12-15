function fig3_panel_d(cells,outFile,s)
% Panel D: separated components and their raw sum on one global scale.
fig = fig3_new_figure(s.PanelWidth,s.PanelDHeight);
waves = cell(2,2); allY = [];
for i = 1:2
    directions = [cells(i).info.prefIdx cells(i).info.orthIdx(1)];
    for j = 1:2
        [~,g1,g2,sumWave] = fig3_component_waves(cells(i),s.PhaseIdx(j),directions(j));
        waves{i,j} = struct('g1',g1,'g2',g2,'sum',sumWave);
        allY = [allY,g1,g2,sumWave]; %#ok<AGROW>
    end
end
yMax = 1.08*max(abs(allY)); yLim = [-yMax yMax];
for i = 1:2
    x0 = 0.30+(i-1)*3.48;
    fig3_plot_component_chain(fig,[x0 0.70 3.05 0.52],waves{i,1},yLim, ...
        s.PhaseColor(1,:),s,i==1,true);
    fig3_plot_component_chain(fig,[x0 0.10 3.05 0.52],waves{i,2},yLim, ...
        s.PhaseColor(2,:),s,false,false);
    annotation(fig,'textbox',[0.005+(i-1)*0.49 0.47 0.06 0.2], ...
        'String',sprintf('cell %d',i),'EdgeColor','none','FontName',s.FontName, ...
        'FontSize',s.FontSize,'FontWeight','bold');
end
fig3_export(fig,outFile,s)
end
