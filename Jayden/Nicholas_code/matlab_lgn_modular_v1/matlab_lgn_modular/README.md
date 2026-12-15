# Modular LGN ON/OFF model

`lgnaggregateONOFF.m` is the only public model entry point. Its outputs and
orientation-V3 computation are retained. Supporting calculations are split
into reusable files:

- `lgn_make_positions.m`: four-population spatial geometry.
- `lgn_make_stimulus.m`: grating/plaid phases, amplitudes, and registration.
- `lgn_compute_responses.m`: afferent summation, threshold, time courses, F1.
- `lgn_pattern_component.m`: Rp, Rc, Zp, Zc for output and Vm.
- `lgn_selectivity.m`: OSI, DSI, preferred/null/orthogonal responses, RF spread.

The model still requires the existing project helpers `sin2d`, `rect`,
`plcomptest`, `ztrans_right`, `composi`, and `compdsi`.

For reproducible calls, set the MATLAB random seed before calling the model
or pass a complete position structure:

```matlab
rng(1)
[os,osv,ds,Zp,Zc,Zpv,Zcv,ar,peakDSI,peakOSI,info] = ...
    lgnaggregateONOFF(1,1,20,0.1,[5 0],10,0.1,2,pi/6,[]);
```

The response-audit time courses are always available in `info`:

```matlab
info.vmGratingTime
info.outputGratingTime
info.vmPlaidTime
info.outputPlaidTime
```
