# Protection coordination

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md)

**Question:** Does the feeder relay trip before the incoming relay?

## Run

```bash
julia --startup-file=no AIMORAResources/AIMORACases/examples/phasor/protection_coordination/run.jl
```

Put `AIMORA.jl` on `JULIA_LOAD_PATH` first. The numerical result needs an activated AIMORA solver. Without one, the script says so and stops cleanly.

## Output

The script prints the smallest time margin between the two relays and the equipment damage check. It does not save files.

## Limits

The relays coordinate, but the example reports a damage-curve violation on purpose-built data. Read both results.
