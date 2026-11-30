% Plots Zc vs Zp for a ZpZcStruct that contains a single phase (e.g. from
% getZpZcStruct(..., avgPhase = true)).
% Input argument resp_ind is the index of cells that you want plotted
% sz: marker size
% example_cell (optional): cell index to highlight as a square
% plot_type (optional): 'default' or 'example'

function plotZpZc1Phase(ZpZcStruct, resp_ind, sz, example_cell, plot_type)

    Zp      = ZpZcStruct.Zp;
    Zc      = ZpZcStruct.Zc;
    PDSind  = ZpZcStruct.PDSind_byphase{1};
    CDSind  = ZpZcStruct.CDSind_byphase{1};

    if size(Zp,1) ~= 1
        error('plotZpZc1Phase: ZpZcStruct must contain a single phase (Zp is %d x %d).', size(Zp,1), size(Zp,2));
    end

    colors = [
    160, 160, 160;   %light grey
    150, 40, 90;     %pink
    0, 120, 120;     %teal
    0, 0, 0;         %black
    ] / 255;

    if nargin < 4, example_cell = []; end
    if nargin < 5 || isempty(plot_type), plot_type = 'default'; end

    if strcmp(plot_type, 'default')
        figure
        movegui('center')

        pds = intersect(PDSind, resp_ind);
        cds = intersect(CDSind, resp_ind);

        subplot 441
        scatter(Zc(resp_ind), Zp(resp_ind), sz, colors(1,:), "filled", 'MarkerEdgeColor',[1 1 1], 'linewidth', 0.25)
        hold on
        scatter(Zc(cds), Zp(cds), sz, colors(3,:), "filled", 'MarkerEdgeColor',[1 1 1], 'linewidth', 0.25);
        scatter(Zc(pds), Zp(pds), sz, colors(2,:), "filled", 'MarkerEdgeColor',[1 1 1], 'linewidth', 0.25);
        xlabel('Zc')
        ylabel('Zp')
        ylim([-4 8])
        xlim([-4 8])
        axis square
        title('Pattern cells');
        plotZcZpBorders
        set(gca,'TickDir','out')

    elseif strcmp(plot_type, 'example')
        figure
        movegui('center')

        new_resp = setdiff(resp_ind, example_cell);
        new_PDS  = setdiff(PDSind, example_cell);
        new_CDS  = setdiff(CDSind, example_cell);

        scatter(Zc(new_resp), Zp(new_resp), sz, colors(1,:), "filled", 'MarkerEdgeColor',[1 1 1], 'linewidth', 1.5)
        hold on
        scatter(Zc(new_PDS), Zp(new_PDS), sz, colors(2,:), "filled", 'MarkerEdgeColor',[1 1 1], 'linewidth', 1.5)
        scatter(Zc(new_CDS), Zp(new_CDS), sz, colors(3,:), "filled", 'MarkerEdgeColor',[1 1 1], 'linewidth', 1.5)
        scatter(Zc(example_cell), Zp(example_cell), sz, colors(2,:), 'filled', 's', 'MarkerEdgeColor',[1 1 1], 'linewidth', 1.5)
        xlabel('Zc')
        ylabel('Zp')
        ylim([-4 8])
        xlim([-4 8])
        title('Pattern cells')
        plotZcZpBorders
        set(gca,'TickDir','out')
    end

end