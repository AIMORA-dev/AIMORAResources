# Classic Case 0009 — Capacitor-Switch Restrike

[All examples](../../README.md) · [Classic cases](../README.md) · [Source record](../SOURCE.md) · [Recorded outputs](outputs/)

> **Corrected input.** The upstream cards 42 and 45 named the nodes `CAP1 S` and `CAP2 8`. They now name phase B, so both delta banks are complete.

## Purpose

This variation of the back-to-back bank system opens phase A and then restrikes
at 11.1 ms. The deck also contains a second bank event at
0.9172 s, after the plotted window.

## Model and equations

Before restrike, charge can remain trapped on the isolated capacitor. At
restrike, the voltage difference across the gap is applied to the limiting
network:

\[
v_{\mathrm{gap}}=v_{\mathrm{bus}}-v_{\mathrm{bank}},\qquad
L\frac{di}{dt}+Ri=v_{\mathrm{gap}}.
\]

The abrupt topology change can create high \(di/dt\) and an oscillatory
exchange with the bank capacitance. AIMORA represents the switch as an
admittance mutation at its scheduled time while preserving branch history.

## Run and outputs

```bash
make run
```

The runner computes the first 40 ms of the 1.2 s accepted deck and records every
20 µs, so the 11.1 ms restrike is fully visible. The run starts from zero, so it
also shows the first energization.
Use the CSV—not only the downsampled SVG—when inspecting exact extrema and
event timing. `summary.md` states the plotted horizon and sample count.

The waveform should show a fast oscillatory change at restrike superimposed on
the power-frequency envelope. Provenance: [../SOURCE.md](../SOURCE.md).

The exact artifacts are `classic_case0009_capacitor_restrike_timeseries.csv`, `classic_case0009_capacitor_restrike_waveforms.svg`, and `summary.md`.
