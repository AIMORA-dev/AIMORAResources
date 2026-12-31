# IEEE 14-Bus Coupled AC Load Allocation and 24-Hour Profile Calibration Example

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md) · [Independent references](../../../../AIMORAReferenceModels/)

This example allocates substation head active/reactive power, lateral zone meters, and a state-estimation bus posterior across the 11 load buses of the IEEE 14-bus network with coupled AC power-flow loss reconciliation, verifies that running AC power flow on `result.calibrated_case` reproduces the measured substation head power, and demonstrates 24-hour coupled billing-energy profile calibration.

## Usage

```bash
julia --project=AIMORA.jl AIMORAResources/AIMORACases/examples/phasor/load_allocation_ieee14/run_example.jl
```
