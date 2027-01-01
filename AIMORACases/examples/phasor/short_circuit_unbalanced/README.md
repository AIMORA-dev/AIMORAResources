# Evolving unbalanced fault

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md)

**Question:** How do phase currents change as a fault spreads?

## Run

```bash
julia --startup-file=no AIMORAResources/AIMORACases/examples/phasor/short_circuit_unbalanced/run.jl
```

Put `AIMORA.jl` on `JULIA_LOAD_PATH` first. The numerical result needs an activated AIMORA solver. Without one, the script says so and stops cleanly.

## Output

The script prints phase currents in three stages: an arc on one phase, faults at two places, then one open pole. It does not save files.

## Limits

The current-balance residual should stay near zero in every stage.
