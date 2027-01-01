# Cable and transformer sizing

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md)

**Question:** Which cable and transformer are large enough, and which cost least over their life?

## Run

```bash
julia --startup-file=no AIMORAResources/AIMORACases/examples/phasor/equipment_sizing_thermal/run.jl
```

Put `AIMORA.jl` on `JULIA_LOAD_PATH` first. The numerical result needs an activated AIMORA solver. Without one, the script says so and stops cleanly.

## Output

The script prints the smallest feasible cable, the cable with the lowest lifetime cost, and the selected transformer with its hot-spot temperature. It does not save files.

## Limits

Prices and load profile are example data. Replace them before comparing real options.
