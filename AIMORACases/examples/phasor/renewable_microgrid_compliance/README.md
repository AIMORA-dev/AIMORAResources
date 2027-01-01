# PV, battery and microgrid transition

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md)

**Question:** What happens to frequency when a microgrid separates from the grid?

## Run

```bash
julia --startup-file=no AIMORAResources/AIMORACases/examples/phasor/renewable_microgrid_compliance/run.jl
```

Put `AIMORA.jl` on `JULIA_LOAD_PATH` first. The numerical result needs an activated AIMORA solver. Without one, the script says so and stops cleanly.

## Output

The script prints the PV operating point with shading, battery charge and temperature, and the lowest frequency during the transition. It does not save files.

## Limits

This is not a grid-code compliance certificate.
