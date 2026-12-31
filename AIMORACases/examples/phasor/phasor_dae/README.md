# Phasor DAE Kernel and Compositional Model Example

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md) · [Independent references](../../../../AIMORAReferenceModels/)

This example demonstrates `AIMORA.PhasorDAEModelAPI`:

1. Composing a classical single-machine-infinite-bus (`ClassicalSwingBusModel`) and an anti-windup limited lag (`LimitedLagModel`) into a `PhasorDAEProblem`.
2. Verifying problem validation and effective SHA-256 input signatures in both open-core and solver-active modes.
3. Executing a scheduled fault-and-clearing disturbance with directed limit-surface localization, descriptor linearization, and verified checkpoint cold restart when a production solver backend is active.

## Running

Open-core mode (validates problem and verifies clean `SolverUnavailableResult`):

```bash
julia --project=AIMORA.jl AIMORAResources/AIMORACases/examples/phasor/phasor_dae/run_example.jl
```

Solver-active mode (runs simulation, linearization, and checkpoint cold restart when a solver backend is on `JULIA_LOAD_PATH`):

```bash
JULIA_LOAD_PATH="AIMORA.jl:AIMORASolvers.jl:@:@stdlib" julia AIMORAResources/AIMORACases/examples/phasor/phasor_dae/run_example.jl
```
