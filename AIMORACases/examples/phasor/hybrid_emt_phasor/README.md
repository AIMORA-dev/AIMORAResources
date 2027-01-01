# EMT and phasor co-simulation

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md)

**Question:** Can a detailed EMT area run together with a phasor network?

## Run

```bash
julia --startup-file=no AIMORAResources/AIMORACases/examples/phasor/hybrid_emt_phasor/run.jl
```

Put `AIMORA.jl` on `JULIA_LOAD_PATH` first. The numerical result needs an activated AIMORA solver. Without one, the script says so and stops cleanly.

## Output

The script prints the number of steps, generator speed, iterations and the largest power mismatch at the interface. It does not save files.

## Limits

The phasor area assumes steady sine waves, but the EMT area also carries the fast decaying current after a fault. The two sides therefore disagree for a short time. In this run the interface power mismatch is about 0.00001 pu before the fault, reaches 1.6 pu during the fault and 7.5 pu in the single step when the fault clears, and returns to about 0.0001 pu. Use the interface power before the fault and after it settles, not in between.
