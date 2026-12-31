# Regional Inertia Estimation — Independent PMU Data Pilot Example

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md) · [Independent references](../../../../AIMORAReferenceModels/)

Demonstrates `AIMORA.InertiaEstimationStudy` on deterministic 20 ms synthetic PMU measurements (from `AIMORAReferenceModels.simulate_regional_frequency_truth`) across:

1. Disturbance integral-swing and quadratic frequency fitting.
2. Physical synchronous inertia (`:measured` and `:reconstructed` BESS attribution) versus apparent inertia (`:omitted` BESS attribution).
3. ARMAX identification on ambient stochastic load fluctuations and disturbance events.
4. Active multisine probing cross-spectral transfer function estimation with coherence gating.
5. Held-out disturbance event prediction validation.

## Running

With `AIMORA.jl`, `AIMORAReferenceModels`, and an optional solver backend on `JULIA_LOAD_PATH`:

```bash
julia --startup-file=no run_example.jl
```

In open-core mode (without a solver backend), the script validates the case, demonstrates COI aggregation and BESS reconstruction, and prints the typed `SolverUnavailableResult` boundary.
