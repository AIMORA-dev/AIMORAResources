# Load allocation

Distribute a measured feeder demand among individual loads. Record the measurement location and the assumptions used to allocate each share.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.LoadAllocationStudy` allocates measured substation, feeder, zone, per-phase, billing-energy (AMI), and state-estimation loads to individual buses and phases with exact posterior uncertainty quantification, physical bounds enforcement, bad-meter detection, coupled AC power-flow loss reconciliation, and reproducible SHA-256 input/output signatures.

## Capabilities

- **Heterogeneous evidence fusion (`LoadAllocationTarget`, `LoadAllocationMeasurement`):** Combines transformer/service connected kVA, customer counts, billing energy (`energy_kwh` over `window_hours`), class profile factors, nominal power factors, head-end substation meters (`:substation_p`, `:substation_q`), lateral/recloser zone meters (`:zone_p`, `:zone_q`), per-phase A/B/C meters (`:phase_p`, `:phase_q`), aggregated AMI energy meters (`:ami_energy_kwh`), and state-estimation bus injection posteriors (`:se_bus_p`, `:se_bus_q`).
- **Methods (`LoadAllocationSettings`):**
  - `:wls_bayesian`: Exact primal-dual active-set box-constrained Bayesian Weighted Least Squares minimizing prior deviation and inverse-variance weighted meter residuals, returning full posterior covariance matrices (`p_covariance_kw2`, `q_covariance_kvar2`), per-target posterior standard deviations, and 95% credible intervals.
  - `:proportional_kva`, `:proportional_customer`, `:proportional_energy`: Top-down proportional scaling with water-filling bound clamping and analytical meter uncertainty propagation.
- **Coupled AC loss reconciliation (`reconcile_ac_losses = true`):** When a `BalancedPowerFlowCase` is attached, iteratively runs AC power flow and subtracts exact network active/reactive losses from head-end meters (`includes_losses = true`) so that running AC power flow on the returned `calibrated_case` reproduces measured substation head power.
- **Bad-meter detection & Huber robustness:** Computes normalized residuals for every meter, flags bad meters exceeding `bad_data_z_threshold`, and supports Huber IRLS (`robust_huber = true`) so a gross error on a single lateral meter does not corrupt bus allocations.
- **Multi-timestamp profile calibration (`calibrate_load_profiles`):** Coupled sparse space-time Bayesian WLS simultaneously matching hourly/15-minute feeder/zone/phase measurements and total billing-window energy conservation across all timestamps.

## Validity Limits and Exclusions

- Coupled AC loss reconciliation uses balanced positive-sequence AC power flow (`BalancedPowerFlowCase`). Per-phase (`:a`, `:b`, `:c`) allocations without an unbalanced four-wire AC network model allocate phase meters directly against declared or zero phase losses.
- Posterior credible intervals assume Gaussian prior and measurement error distributions around the operating point.
- Without an active numerical solver backend, `allocate_loads` and `calibrate_load_profiles` return `SolverUnavailableResult` requiring capability `:load_allocation`.
