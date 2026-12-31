# IEEE 14-Bus Continuation Power Flow and Voltage Stability Example

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md) · [Independent references](../../../../AIMORAReferenceModels/)

Demonstrates `AIMORA.VoltageStabilityStudy` on the IEEE 14-bus benchmark:
1. Predictor-corrector Continuation Power Flow (PV nose curve, Q-limits, SNB/LIB classification).
2. Reduced-Jacobian V-Q modal analysis identifying the weakest bus (`B14`).
3. Q-V reactive margin curve at the weakest bus.
4. Combined `assess_voltage_stability` summary.

Run in open-core mode (returns typed `SolverUnavailableResult`) or with an active solver backend:

```bash
julia --project=AIMORA.jl AIMORAResources/AIMORACases/examples/phasor/voltage_stability_ieee14/run_example.jl
```
