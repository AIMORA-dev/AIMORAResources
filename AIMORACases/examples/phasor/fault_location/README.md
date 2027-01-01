# Fault location

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md)

**Question:** Where is the fault on a mixed overhead and cable line?

## Run

```bash
julia --startup-file=no AIMORAResources/AIMORACases/examples/phasor/fault_location/run.jl
```

Put `AIMORA.jl` on `JULIA_LOAD_PATH` first. The numerical result needs an activated AIMORA solver. Without one, the script says so and stops cleanly.

## Output

The script prints the estimated distance with its 95% interval, and the chosen lateral of a distribution feeder. It does not save files.

## Limits

The travelling-wave fault is placed at 44 km, so the estimate should return 44 km.
