# IEEE 9-Bus Dynamic Parameter Calibration Example

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md) · [Independent references](../../../../AIMORAReferenceModels/)

Demonstrates full coupled-network synchronous machine parameter calibration `(H, D)` directly through `AIMORA.RMSDynamics` and `AIMORA.ParameterIdentificationStudy` on the WSCC IEEE 9-bus benchmark system, with multi-event training, leave-one-event-out cross-validation, Fisher-information 95% uncertainty intervals, and frozen held-out fault validation.

## Running

Open-core mode (reports structured `SolverUnavailableResult`):

```bash
julia --project=AIMORA.jl AIMORAResources/AIMORACases/examples/phasor/parameter_identification_ieee9/run_example.jl
```

With a compatible solver backend active, synthesizes noisy PMU trajectories across three distinct disturbances, calibrates `G2` inertia `H` and damping `D`, reports 95% confidence intervals and identifiability rank, and validates on the held-out third fault event.
