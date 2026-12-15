function fig3_export(fig,file,s)
objects = findall(fig,'-property','FontSize');
for i = 1:numel(objects), objects(i).FontSize = max(objects(i).FontSize,s.MinFontSize); end
exportgraphics(fig,file,'ContentType','vector','BackgroundColor','white');
close(fig)
end
