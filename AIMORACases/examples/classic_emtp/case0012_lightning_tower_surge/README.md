# Classic Case 0012 — Lightning Tower Surge

[All examples](../../README.md) · [Classic cases](../README.md) · [Source record](../SOURCE.md) · [Recorded outputs](outputs/)

> **Current deck.** Towers 2–4 use the same `GRND` nodes as their footing resistances. Use the [current deck](case0012.deck) with its [matching outputs](outputs/).
>
> **Archived deck only.** In [revision 5c4c791](https://github.com/AIMORA-dev/AIMORAResources/tree/5c4c791/AIMORACases/examples/classic_emtp/case0012_lightning_tower_surge), the tower bases used `GRNO` while the resistances used `GRND`. Towers 2–4 were therefore open at their bases. Restrict interpretation of the archived tower 1 trace to the first 2.1 µs. A reflection from tower 2 can return at about 2.15 µs.
>
> For the separate [1 A excitation example](../../emt/lightning_along_towers/), the response is expressed in volts per ampere, equivalent to kV per kA. Preserve the units reported for each dataset.

## Purpose

A fast current source strikes the top of the first tower in a 230 kV line
model. Distributed tower/ground-wire/phase sections propagate the surge, and
the requested voltages show the stress across the outside-phase insulators.

## Governing model

The source is a fast exponential impulse beginning at \(t=0\). A common form
for this source family is

\[
i_s(t)=I_0\left(e^{-\alpha t}-e^{-\beta t}\right)u(t),
\]

with the exact amplitude/time parameters read from the type-13 source card.
Each distributed mode obeys

\[
\frac{\partial^2 v}{\partial x^2}=\gamma^2v,\qquad
v^+(t)=v^-(t-\tau),
\]

so reflections appear when the wave encounters tower grounding, line
junctions, and the insulator connection.

## Inputs and run

The timestep is 10.2 ns and the original horizon is 6 µs, giving 588 accepted
fixed steps. Run:

```bash
make run
```

The SVG should show arrival-time differences and reflected fast-front voltage
peaks along towers T1–T5. Use the CSV for exact peak time and polarity. Values
are simulation outputs; no illustrative sine wave is substituted for the
lightning waveform.

## Outputs and interpretation

- `classic_case0012_lightning_tower_surge_timeseries.csv` contains every sampled requested network channel.
- `classic_case0012_lightning_tower_surge_waveforms.svg` plots the selected tower/insulator surge voltages.
- `summary.md` records timestep, executed horizon, channel count, and peak magnitude.

The first arrival should appear at the nearest structure and later peaks should follow propagation/reflection delays rather than a 60 Hz phase relationship. Compare peak polarity, time, and attenuation across towers; a response before its travel delay indicates an incorrect distributed-history update.

Provenance and rights: [../SOURCE.md](../SOURCE.md).
