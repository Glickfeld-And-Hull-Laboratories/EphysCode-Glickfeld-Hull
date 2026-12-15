# Modular Figure 3 C-E workflow

1. Run `run_figure3_simulation.m` once. It searches the population and saves
   the complete deterministic responses for one PDS and one CDS example.
2. Run `export_figure3_panels.m` as often as needed. It reads the saved MAT
   file and creates separate vector PDFs for C, D, E-cell-1, and E-cell-2.

The plotting files never call the LGN model. Plot dimensions are fixed in
inches to match the proportions of `Figure3-feedforward_v5.pdf`. Polar and
Zp/Zc axes have the same physical size and bottom coordinate in panel E.

All editable visual constants are in `fig3_style.m`. In particular:

- every Zp/Zc tick is explicitly set with `ZTicks = -4:2:8`;
- all axes use outward ticks;
- all component input and summed-input traces use the same line width;
- every trace is identified by a legend;
- all text is forced to at least 6 pt at export;
- all PDFs use painters/vector output.

The panel functions are reusable with any saved `cellData` structure that
contains the standard modular `lgnaggregateONOFF` outputs and `info` fields.
