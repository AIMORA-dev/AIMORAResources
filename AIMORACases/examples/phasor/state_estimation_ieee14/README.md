# IEEE 14-Bus Hybrid SCADA + PMU State Estimation, Bad-Data Cleansing, and Topology Error Detection

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md) · [Independent references](../../../../AIMORAReferenceModels/)

This example builds a hybrid SCADA + PMU measurement set on the IEEE 14-bus benchmark network, verifies numerical observability, runs AC WLS state estimation with branch impedance parameter uncertainty propagation, injects a 25 MW gross SCADA error and cleanses it via iterative Largest Normalized Residual (LNR) identification, and demonstrates suspect-breaker topology error detection.

## Usage

```bash
julia --project=AIMORA.jl AIMORAResources/AIMORACases/examples/phasor/state_estimation_ieee14/run_example.jl
```
