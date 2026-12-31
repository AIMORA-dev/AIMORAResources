# Kundur Two-Area Network Reduction Example

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md) · [Independent references](../../../../AIMORAReferenceModels/)

Demonstrates static (`:ward`, `:extended_ward`, `:rei`) and slow-coherency dynamic network reduction on the Kundur 2-area 11-bus 4-machine benchmark system (`AIMORA.NetworkReductionStudy`), retaining Area 1 (`B1`, `B2`, `B5`, `B6`, `B7`, `B8`) while reducing Area 2 (`B3`, `B4`, `B9`, `B10`, `B11`).

## Running

Open-core mode (reports structured `SolverUnavailableResult`):

```bash
julia --project=AIMORA.jl AIMORAResources/AIMORACases/examples/phasor/network_reduction_kundur/run_example.jl
```

With a compatible solver backend active, runs full Ward, Extended Ward, REI, and Slow-Coherency Dynamic Equivalent reductions and verifies base-case operating point parity, kinetic energy conservation, and preservation of the 0.58 Hz inter-area oscillation mode.
