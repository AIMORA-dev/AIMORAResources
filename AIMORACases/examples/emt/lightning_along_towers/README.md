# Lightning Along the Towers

[Case gallery](../../../../GALLERY.md) · [Study guide](../../../../docs/src/study-reference.md) · [Catalog](../../catalog.toml)

Lightning strikes one tower of a 230 kV line. How much voltage reaches the insulation there, and how much is left at the next towers?

## Model, units, and assumptions

The line has five towers 0.2 mile apart. Each tower is a short vertical line with a footing resistance: 50 Ω at tower 1 and 25 Ω at the others. The ground wire and the outside phase conductor are coupled. The lightning current rises to its peak in 1 µs. The peak is 1 A, so the results are volts per ampere, which equals kV per kA. The model is linear and has no flashover, corona, soil ionization or power-frequency voltage.

The input comes from classic case 0012, which is distributed under the MIT License. That record leaves the bases of towers 2 to 4 unconnected because of a misspelled node. This case connects them to their footings.

## Run

```bash
make run
```

## Outputs

- `lightning_along_towers_timeseries.csv`: voltage between ground wire and phase conductor at each tower.
- `lightning_along_towers_waveforms.svg`: the five waveforms.
- `summary.md`: peak voltage at each tower.

## Interpretation

Tower 1 should show the highest voltage because its current has not yet divided. The wave reaches the next tower after about 1.07 µs, and each footing diverts part of the current. Compare the peaks in order, then multiply by your own lightning current in kA.
