# DC and Linearized Power Flow Examples (`REQ-PF-DC-001`)

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md) · [Independent references](../../../../AIMORAReferenceModels/)

This example demonstrates both strictly separated static formulations in `AIMORA.DCPowerFlowStudy`:

1. **IEEE 14-bus AC linearized ("DC") power flow** with off-nominal transformer taps, PTDF sensitivity computation, and cached sparse LU reuse across a generation re-dispatch.
2. **5-bus multi-voltage physical DC microgrid** with voltage-power droop converters, active power limit clamping, ZIP loads, an ideal zero-ohm DC breaker, and an 800 V / 400 V DC-DC converter with exact Joule loss conservation.

## Running

With `AIMORA.jl` and `AIMORASolvers.jl` on `JULIA_LOAD_PATH`:

```bash
julia --startup-file=no AIMORAResources/AIMORACases/examples/phasor/dc_power_flow/run_example.jl
```
