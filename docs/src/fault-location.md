# Fault location

Estimate distance to a fault from terminal measurements and line parameters. Record the reference end so the reported distance has an unambiguous origin.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.FaultLocationStudy` implements all four canonical fault-location method families with first-order measurement, timing, and line-parameter uncertainty propagation (`sigma_km`, 95% confidence intervals) and explicit topology/sensor disambiguation:

1. **Single-Ended Impedance (`run_single_ended_fault_location`):**
   - `:simple_reactance`, `:takagi` (superimposed current removes fault-resistance error in homogeneous grids), and `:modified_takagi` (remote-infeed phase-angle compensation $e^{-j T}$).
2. **Double-Ended Synchronized & Unsynchronized PMU Impedance (`run_double_ended_fault_location`):**
   - Synchronized lumped-line and exact hyperbolic distributed-parameter long-line (`use_distributed_line = true`) estimators with zero fault-resistance error and GPS timestamp jitter propagation ($\sigma_\delta = 2\pi f \sigma_{t,\text{sync}}$).
   - Unsynchronized closed-form magnitude-squared quadratic (`synchronized = false`) eliminating unknown inter-terminal clock angle offset $\delta$ and recovering $\hat{\delta}$ directly.
3. **Traveling-Wave Arrival-Time Localization (`run_traveling_wave_fault_location`):**
   - Supports both `:double_ended` and `:single_ended` reflection modes across uniform OR heterogeneous multi-section overhead+cable lines via exact cumulative travel-time inversion $\tau(d)$, channel-bias removal, and timing + velocity uncertainty propagation.
4. **Multi-Lateral Distribution-Feeder Localization (`run_distribution_fault_location`):**
   - Live switch topology traversal (`FeederSectionSpec.in_service`), tapped-load current compensation, enumeration of all equidistant lateral candidates with explicit `ambiguous::Bool` flagging, and candidate disambiguation via Fault-Passage Indicators (`:fpi`) and smart-meter voltage-sag WLS sensors (`:voltage_sag`).

See `AIMORAResources/AIMORACases/examples/phasor/fault_location/run.jl` for a runnable example.
