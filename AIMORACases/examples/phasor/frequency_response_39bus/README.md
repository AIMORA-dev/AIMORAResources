# 60 Hz IEEE 39-Bus 7-Site 303 MW BESS Fast Frequency Response Example

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md) · [Independent references](../../../../AIMORAReferenceModels/)

This example runs the documented open 60 Hz IEEE 39-bus New England 7-site 303 MW BESS Fast Frequency Response study:

1. Compares matched-capacity `:no_ffr`, `:aggregate_fleet` (`:shared_coi`), and `:individual_sites` (`:local_pll`) BESS FFR treatments for a 508 MW generator trip (`G5`).
2. Reports frequency nadir, timing, signed 0.5 s RoCoF, pre/post-event synchronous kinetic energy, and delivered BESS MW/MWh.
3. Extracts a uniform 20 ms simulated PMU record and runs `:measured`, `:reconstructed`, and `:omitted` BESS inertia attribution through `AIMORA.InertiaEstimationStudy`.

## Running

Open-core mode:

```bash
JULIA_LOAD_PATH="AIMORA.jl:AIMORAResources/AIMORAReferenceModels:@:@stdlib" julia AIMORAResources/AIMORACases/examples/phasor/frequency_response_39bus/run_example.jl
```

Solver-active mode:

```bash
JULIA_LOAD_PATH="AIMORA.jl:AIMORASolvers.jl:AIMORAResources/AIMORAReferenceModels:@:@stdlib" julia AIMORAResources/AIMORACases/examples/phasor/frequency_response_39bus/run_example.jl
```
