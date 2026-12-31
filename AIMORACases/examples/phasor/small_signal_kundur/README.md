# Kundur 2-Area 4-Machine Small-Signal and Modal Analysis Example

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md) · [Independent references](../../../../AIMORAReferenceModels/)

This example demonstrates `AIMORA.SmallSignalStudy` on the canonical Kundur 2-area 4-machine 11-bus benchmark:

1. Linearizes the accepted `RMSDynamicsCase` equilibrium without PSS and extracts the weakly damped ~0.58 Hz inter-area mode and its opposing Area 1 `{G1, G2}` vs Area 2 `{G3, G4}` mode shape.
2. Enables `PSS1A` stabilizers and reports the stabilized damping ratio and `:pss` controller participation.
3. Compares the linearized matrix-exponential trajectory against full nonlinear `run_rms_dynamics` for a small load perturbation.

Run in open-core or solver-active mode from the workspace root:

```bash
julia AIMORAResources/AIMORACases/examples/phasor/small_signal_kundur/run_example.jl
```
