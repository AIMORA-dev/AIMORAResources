# Reliability and probabilistic power flow

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md)

**Question:** How often and how long are customers without supply?

## Run

```bash
julia --startup-file=no AIMORAResources/AIMORACases/examples/phasor/reliability_probabilistic/run.jl
```

Put `AIMORA.jl` on `JULIA_LOAD_PATH` first. The numerical result needs an activated AIMORA solver. Without one, the script says so and stops cleanly.

## Output

The script prints SAIFI, SAIDI, unserved energy, generation adequacy and the spread of a bus voltage over 256 samples. It does not save files.

## Limits

Failure rates and load uncertainty are example data.
