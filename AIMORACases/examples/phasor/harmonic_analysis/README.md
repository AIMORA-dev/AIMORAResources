# Harmonic load flow

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md)

**Question:** Does a 5th-harmonic filter bring voltage distortion within the limit?

## Run

```bash
julia --startup-file=no AIMORAResources/AIMORACases/examples/phasor/harmonic_analysis/run.jl
```

Put `AIMORA.jl` on `JULIA_LOAD_PATH` first. The numerical result needs an activated AIMORA solver. Without one, the script says so and stops cleanly.

## Output

The script prints the highest voltage distortion before and after adding a C-type filter, and the limit check. It does not save files.

## Limits

The network and the harmonic sources are example data.
