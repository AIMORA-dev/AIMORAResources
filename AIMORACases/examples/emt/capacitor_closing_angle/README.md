# Capacitor Closing Angle

[Case gallery](../../../../GALLERY.md) · [Study guide](../../../../docs/src/study-reference.md) · [Catalog](../../catalog.toml)

When should a breaker close to energize a capacitor with the least overvoltage? This case repeats one energization at 21 closing angles.

## Model, units, and assumptions

A 50 Hz source with a peak of 1 pu feeds an uncharged 50 µF capacitor through 0.5 Ω and 5 mH. The natural frequency is about 318 Hz. The closing angle is measured from a source voltage zero. Steps of 9 degrees equal 0.5 ms. The switch is ideal: it has no prestrike and no scatter in its closing time. The circuit is single phase.

## Run

```bash
make run
```

The script edits the switch card, runs the network and reads the peak for each angle. Use the same pattern for other parameter studies.

## Outputs

- `capacitor_closing_angle_sweep.csv`: peak capacitor voltage for each angle.
- `capacitor_closing_angle_waveforms.csv`: waveforms for closing at 0 and 90 degrees.
- `capacitor_closing_angle_sweep.svg`: peak voltage against angle.
- `summary.md`: the lowest and highest peaks.

## Interpretation

Closing near a voltage zero should give the smallest transient because the capacitor starts close to the source voltage. Closing near a voltage peak should bring the capacitor close to twice the source voltage. Expect the worst angle slightly before 90 degrees, because the source is then near its peak when the capacitor reaches its first crest. Compare the curve with the closed-form solution of a series RLC circuit driven by a sine wave.
