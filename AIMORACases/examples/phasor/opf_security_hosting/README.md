# Optimal power flow and hosting capacity

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md)

**Question:** What is the cheapest dispatch, and is it secure after losing one line?

## Run

```bash
julia --startup-file=no AIMORAResources/AIMORACases/examples/phasor/opf_security_hosting/run.jl
```

Put `AIMORA.jl` on `JULIA_LOAD_PATH` first. The numerical result needs an activated AIMORA solver. Without one, the script says so and stops cleanly.

## Output

The script prints DC and AC dispatch costs, prices at each bus, N-1 results and the hosting capacity. It does not save files.

## Limits

None of the three N-1 cases is secure in this example. The hosting results stop at the search limit of 120, so they are lower bounds.
