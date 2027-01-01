# Arc-flash screening

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md)

**Question:** How much incident energy could a worker face at three buses?

## Run

```bash
julia --startup-file=no AIMORAResources/AIMORACases/examples/phasor/arc_flash_screening/run.jl
```

Put `AIMORA.jl` on `JULIA_LOAD_PATH` first. The numerical result needs an activated AIMORA solver. Without one, the script says so and stops cleanly.

## Output

The script prints incident energy in cal/cm², the arc-flash boundary and the governing current for a 20 kV, a 0.4 kV and an 800 V DC bus. It does not save files.

## Limits

This is engineering screening only. It is not a PPE assignment, a safety certificate or an approved arc-flash label.
