# Standalone Grid-Following Inverter

[Case gallery](../../../../GALLERY.md) · [Study guide](../../../../docs/src/study-reference.md) · [Catalog](../../catalog.toml)

Use this case to measure how quickly an inverter responds to a change in active power demand. The average-value model runs independently of the network solver. Compare the [recorded samples](outputs/inverter_timeseries.csv) with the [analytical response](https://github.com/AIMORA-dev/AIMORA.jl/blob/main/VERIFICATION.md).

## Model, units, and assumptions

The Julia model is an average-value grid-following inverter with stateful current control and reported terminal active/reactive power. Time is seconds, the fixed step is 20 µs, the run lasts 150 ms, and electrical channels are per unit on the model base. It assumes a prescribed grid terminal, balanced fundamental-frequency behavior, and ideal averaged conversion; semiconductor switching, PWM harmonics, dead time, thermal behavior, and a detailed DC link are outside this introductory example.

## Run

```bash
make run
```

## Outputs

- `inverter_timeseries.csv`: time, current components, active and reactive power, and their references.
- `inverter_power.svg`: active and reactive power waveform.
- `inverter_current.svg`: current waveform.
- `summary.json`: final values and runtime.

The active-power reference changes during the run. The current controller and
reported P/Q should transition smoothly rather than jump instantaneously.

## Interpretation

Use the current plot to see the controller state respond to the reference transition and the power plot to check the direction and settling of P and Q. A finite transition is expected because the current command is dynamic. The 0.85 pu command produces a sampled peak of 0.865314 pu at 51.30 ms. The result applies to this average-value model only.
