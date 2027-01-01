# Line Reclosing Overvoltage

[Case gallery](../../../../GALLERY.md) · [Study guide](../../../../docs/src/study-reference.md) · [Catalog](../../catalog.toml)

How high does the voltage rise at the open end of a line when its breaker recloses? This case compares an uncharged line, a line with trapped charge, and a closing resistor.

## Model, units, and assumptions

A 50 Hz source with a peak of 1 pu feeds a 60 km lossless line. The surge impedance is 300 Ω and the wave speed is 300,000 km/s, so a wave needs 200 µs to reach the far end. The far end is open.

The line is first energized through 300 Ω to avoid ringing. The breaker receives an opening command at 12 ms and interrupts at the next current zero, near the negative voltage peak. About −1 pu stays on the line. The reclosing path closes at 25 ms, when the source is at +1 pu. The model is single phase and has no losses, corona or surge arrester, so it gives an upper estimate.

## Run

```bash
make run
```

## Outputs

- `line_reclosing_overvoltage_timeseries.csv`: far-end voltage for the three closings.
- `line_reclosing_overvoltage_waveforms.svg`: the three waveforms.
- `summary.md`: peaks beside the values from wave theory.

## Interpretation

The closing step doubles at the open end. An uncharged line should reach 2 pu. With −1 pu trapped, the step is 2 pu and the far end should reach −1 + 2 × 2 = 3 pu. A 300 Ω closing resistor halves the step, so the far end should reach −1 + 2 × 1 = 1 pu. Compare these values with `summary.md`.
