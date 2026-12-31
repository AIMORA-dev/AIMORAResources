# Balanced AC Power Flow Examples (`REQ-PF-BALANCED-001`)

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md) · [Independent references](../../../../AIMORAReferenceModels/)

This example demonstrates `AIMORA.BalancedPowerFlow` on:

1. **IEEE 14-bus transmission system** solved with both full sparse polar Newton-Raphson (`:newton_raphson`) and Stott-Alsac Fast Decoupled Load Flow (`:fast_decoupled_xb`), including off-nominal taps, shunts, and generator reactive power limits.
2. **11 kV / 0.4 kV SI radial feeder** constructed via `transformer_branch_from_si`, `cable_branch_from_si`, and an ideal zero-ohm closed breaker.

Run with `AIMORA.jl` on `JULIA_LOAD_PATH` (works in both solver-free open-core mode and with an activated production backend):

```bash
julia --startup-file=no AIMORAResources/AIMORACases/examples/phasor/balanced_power_flow/run_example.jl
```
