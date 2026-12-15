function s = fig3_style
%FIG3_STYLE  Shared physical dimensions and typography for Figure 3 C-E.
s.FontName = 'Arial'; s.FontSize = 7; s.MinFontSize = 6;
s.AxisLineWidth = 0.6; s.DataLineWidth = 1.25; s.MarkerSize = 4;
s.SubthresholdLineWidth = 2.2;
s.PanelWidth = 7.05; s.PolarSize = 1.08; s.ZSize = 1.08;
s.PanelCHeight = 1.42; s.PanelDHeight = 1.40; s.PanelEHeight = 2.42;
s.ZLim = [-4 8]; s.ZTicks = -4:2:8;
s.PanelCRLim = 0.3; s.PolarRings = 4;
s.PhaseIdx = [1 3 5 7]; s.PhaseDeg = [0 90 180 270];
s.PhaseColor = [0.86 0.12 0.18; 0.10 0.55 0.82; 0.95 0.58 0.05; 0.48 0.20 0.62];
end
