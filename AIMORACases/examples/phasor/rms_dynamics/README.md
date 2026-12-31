# IEEE 9-Bus RMS Transient Stability Example

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md) · [Independent references](../../../../AIMORAReferenceModels/)

This example demonstrates `AIMORA.RMSDynamics` on the canonical 60 Hz IEEE 9-bus WSCC 3-machine test system:

1. Solves the balanced AC power flow (`AIMORA.BalancedPowerFlow`) to obtain a verified `BalancedOperatingPointResult`.
2. Initializes 4th-order two-axis synchronous machines with IEEE ST1A AVRs and TGOV1 governors (`initialize_rms_dynamics`) with zero artificial settling.
3. Simulates a three-phase bus fault at Bus 7 cleared by tripping line `L57`, computes Critical Clearing Time (`compute_critical_clearing_time`), and verifies checkpoint cold-restart parity.

## Running

Open-core mode:

```bash
JULIA_LOAD_PATH="AIMORA.jl:AIMORAResources/AIMORAReferenceModels:@:@stdlib" julia AIMORAResources/AIMORACases/examples/phasor/rms_dynamics/run_example.jl
```

Solver-active mode:

```bash
JULIA_LOAD_PATH="AIMORA.jl:AIMORASolvers.jl:AIMORAResources/AIMORAReferenceModels:@:@stdlib" julia AIMORAResources/AIMORACases/examples/phasor/rms_dynamics/run_example.jl
```
