# Capacitor Bank Inrush

[Case gallery](../../../../GALLERY.md) · [Study guide](../../../../docs/src/study-reference.md) · [Catalog](../../catalog.toml)

One capacitor bank is already in service when a second one closes beside it. How much inrush current flows, and how far does a larger reactor reduce it?

## Model, units, and assumptions

Two delta banks use 46 µF in each leg. A reactor in parallel with 10 Ω sits in series with each phase. The source is 60 Hz behind 0.24 mH. The first bank closes at 0.5 ms and the second at 17.2 ms. The source peak is 1 V, so currents are amperes for each volt of peak phase voltage. The network is linear, so multiply by your own voltage.

The input comes from classic case 0008, which is distributed under the MIT License. That record connects one leg of each bank to a misspelled node. This case corrects both names and changes only the reactor value between runs.

## Run

```bash
make run
```

## Outputs

- `capacitor_bank_inrush_sweep.csv`: peak inrush for each reactor.
- `capacitor_bank_inrush_timeseries.csv`: phase B current after the second bank closes.
- `capacitor_bank_inrush_waveforms.svg`: the four currents.
- `summary.md`: peak values.

## Interpretation

The first bank discharges into the second through two small reactors. A larger reactor should lower both the peak and the frequency of this current. Compare the peak with V√(C/L), where C is the two equivalent star capacitances in series and L is both reactors. The simulated value also contains current from the source, so the simple formula reads low for large reactors.
