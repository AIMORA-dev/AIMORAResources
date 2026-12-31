# Synchronous Machine Fault-Swing Dynamic State Estimation (Multirate PMU + SCADA, UKF & EKF)

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md) · [Independent references](../../../../AIMORAReferenceModels/)

This example tracks a 4th-order flux-decay synchronous machine (`delta`, `omega`, `e'q`, and augmented `Pm`) through a fault-like terminal voltage dip and recovery using multirate 50 Hz PMU and 2 Hz SCADA measurements with missing-packet dropouts and an injected gross PMU outlier, comparing DAE-consistent EKF and UKF estimates against the independent high-resolution RK4 truth trajectory.

## Usage

```bash
julia --project=AIMORA.jl AIMORAResources/AIMORACases/examples/phasor/dynamic_state_estimation_smib/run_example.jl
```
