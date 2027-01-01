# IEC 60909 short circuit

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md)

**Question:** What are the largest and smallest fault currents in an industrial plant?

## Run

```bash
julia --startup-file=no AIMORAResources/AIMORACases/examples/phasor/short_circuit_iec/run.jl
```

Put `AIMORA.jl` on `JULIA_LOAD_PATH` first. The numerical result needs an activated AIMORA solver. Without one, the script says so and stops cleanly.

## Output

The script prints initial, peak, breaking and thermal currents at four buses, and equipment rating checks. It does not save files.

## Limits

Source and equipment ratings are example data.
