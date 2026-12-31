# State and topology estimation

Use bus and branch measurements to estimate the operating point. Each measurement needs a location, unit and uncertainty.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.StateEstimationStudy` provides nonlinear AC Weighted Least Squares (WLS) static state and topology estimation fusing SCADA and synchronized PMU measurements, numerical observability analysis with observable-island decomposition, Chi-square and Largest Normalized Residual (LNR) bad-data detection and cleansing, suspect-breaker topology error processing, branch parameter uncertainty propagation, and mutually coupled three-phase unbalanced state estimation.

## Capabilities

- **SCADA and PMU measurement fusion (`SEMeasurement`):** Supports SCADA voltage magnitudes (`:v_mag`), active/reactive bus injections (`:p_inj`, `:q_inj`), active/reactive branch flows (`:p_flow_from/to`, `:q_flow_from/to`), branch current magnitudes (`:i_mag_from/to`), and GPS-synchronized PMU voltage/current phasors (`:pmu_v_mag`, `:pmu_v_ang_rad`, `:pmu_i_re_from/to`, `:pmu_i_im_from/to`). When any `:pmu_v_ang_rad` measurement is present, absolute bus angles are estimated across all `2n` states; otherwise the slack/reference bus angle is fixed (`2n - 1` states).
- **Numerical observability & critical measurements (`analyze_observability`):** Computes exact SVD rank of the weighted measurement Jacobian, detects unobservable networks explicitly (`:unobservable`), decomposes unobservable systems into observable angle islands, and identifies zero-redundancy critical measurements.
- **Bad-data detection & cleansing (`SEResidualReport`):** Performs global Chi-square testing (Acklam inverse normal + Wilson-Hilferty quantile) and exact Abur–Exposito Largest Normalized Residual (`r_i^N = |r_i| / sqrt(R_ii - (H G^-1 H')_ii)`) detection and iterative single-worst removal (`remove_bad_data = true`) while guarding observability.
- **Topology error processing (`SETopologyErrorReport`):** Hypothesis-tests suspect branch breaker status flips (closed ↔ open) when Chi-square or LNR indicates an anomaly, identifying mis-telemetered breaker statuses and optionally re-estimating on the corrected topology (`correct_topology_errors = true`).
- **Parameter uncertainty propagation (`SEParameterUncertainty`):** Propagates branch `R`, `X`, `B_ch`, and `tap` uncertainties through the sensitivity sandwich `Σ_total = G^-1 + K (H_p Σ_p H_p') K'`, returning both measurement-only and parameter-augmented state covariances.
- **Unbalanced three-phase state estimation (`UnbalancedSECase`, `run_unbalanced_state_estimation`):** Solves mutually coupled `3×3` phase-domain AC WLS over `(V_a, V_b, V_c, θ_a, θ_b, θ_c)` with per-phase SCADA/PMU measurements, observability checks, and LNR bad-data cleansing.

## Validity Limits and Exclusions

- Static state estimation assumes a quasi-steady-state snapshot over the measurement scan window; for electromechanical transient tracking with multirate PMU/SCADA streams, use dynamic state estimation.
- Without an active numerical solver backend, `analyze_observability`, `run_state_estimation`, and `run_unbalanced_state_estimation` return `SolverUnavailableResult` requiring capability `:state_estimation`.
