# ANSI/IEEE breaker duty

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md)

**Question:** Are the breakers in a 60 Hz plant rated for the fault current?

## Run

```bash
julia --startup-file=no AIMORAResources/AIMORACases/examples/phasor/short_circuit_ansi/run.jl
```

Put `AIMORA.jl` on `JULIA_LOAD_PATH` first. The numerical result needs an activated AIMORA solver. Without one, the script says so and stops cleanly.

## Output

The script prints momentary and interrupting duty at 138 kV, 13.8 kV and 480 V, and the highest breaker use. It does not save files.

## Limits

Check the breaker data and the applicable standard edition before using the method on a real plant.
