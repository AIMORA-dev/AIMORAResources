# Type-18 Ideal Transformer

[Case gallery](../../../../GALLERY.md) · [Study guide](../../../../docs/src/study-reference.md) · [Catalog](../../catalog.toml)

This example demonstrates the fixed-card type-18 ideal-transformer source.
The source constrains primary and secondary voltages without adding leakage
impedance:

\[
v_p(t)=n\,v_s(t),\qquad
i_s(t)=-n\,i_p(t),\qquad
v_pi_p+v_si_s=0.
\]

Here the turns ratio is \(n=2\). A 100 V constant source in series with the primary drives a resistive network, so the resulting node waveforms visibly
show the imposed voltage relationship and the network loading. Resistances are
ohms, time is seconds, and the timestep is 50 µs.

> **Corrected result.** The source is in series with the primary, so the ratio applies to P1 plus the 100 V source. The recorded values are P1 = -45.45 V, S1 = -40.91 V and S2 = -13.64 V. Then P1 + 100 = 54.55 V, which is twice the 27.27 V across the secondary. The secondary polarity is reversed.

## Assumptions

The transformer is lossless and has no leakage impedance, magnetizing current, saturation, phase shift, or winding capacitance. Its current sign follows power entering each winding, which explains the minus sign in the current constraint. The imposed algebraic relation is solved together with the surrounding network rather than applied as an output rescaling.

## Run

```bash
make run
```

## Results

- `ideal_transformer_type18_timeseries.csv`: node and requested output
  channels.
- `ideal_transformer_type18_waveforms.svg`: selected transformer/network
  waveforms.
- `summary.md`: timing, node count, channels, and peak voltage.

The transformer is parsed, stamped, constrained, solved, and reported by
AIMORA's Julia runtime.

## Interpretation

Add the 100 V source to P1, divide by the voltage across S1 and S2, and confirm a magnitude of two. The instantaneous powers should cancel within solve tolerance. Any persistent ratio or power-balance error indicates a constraint/stamp problem; oscillation caused by omitted leakage or saturation is not expected from this deliberately ideal model.
