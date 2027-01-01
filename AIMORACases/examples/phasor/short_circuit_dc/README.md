# DC short circuit

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md)

**Question:** How large is a 750 V DC fault, and how fast is it cleared?

## Run

```bash
julia --startup-file=no AIMORAResources/AIMORACases/examples/phasor/short_circuit_dc/run.jl
```

Put `AIMORA.jl` on `JULIA_LOAD_PATH` first. The numerical result needs an activated AIMORA solver. Without one, the script says so and stops cleanly.

## Output

The script prints peak and steady fault current from the IEC 61660-1 formulas, beside a time-domain result with a DC breaker. It does not save files.

## Limits

The two peaks differ because the breaker starts to limit the time-domain current.
