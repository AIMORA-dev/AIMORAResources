# Dynamic state estimation

Estimate how system states evolve between measurements. Specify the dynamic model, sampling times and uncertainty in the observations.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.DynamicStateEstimationStudy` provides DAE-consistent nonlinear dynamic state estimation using Extended Kalman Filtering (`:ekf` with Joseph-form stabilized covariance updates), scaled Unscented Kalman Filtering (`:ukf`), and deterministic Ensemble Kalman Filtering (`:enkf`), supporting multirate PMU and SCADA measurement streams, missing packet dropouts, Mahalanobis/Huber outlier handling, discrete topology/fault events, and synchronous machine, dynamic load, inverter-based resource (IBR), and custom DAE equipment models.

## Capabilities

- **DAE-consistent prediction (`DSEModelSpec`):** Every differential integration substep enforces the exact algebraic constraints `0 = g(x, y, u, t)` via `solve_algebraic`, ensuring both differential states (`x_est`) and algebraic terminal variables (`y_est`) remain physically consistent across disturbances.
- **Three qualified estimators (`DSESettings`):**
  - `:ekf`: RK4 state propagation with central-difference linearized state transition, Joseph-form covariance update `(I - KH) P (I - KH)' + K R K'`, and normalized innovation squared (NIS) tracking.
  - `:ukf`: Scaled unscented sigma-point transform capturing higher-order nonlinearities in both dynamics and measurement functions without explicit Jacobian linearization.
  - `:enkf`: Deterministic SplitMix64/Box-Muller perturbed-observation Ensemble Kalman Filter with configurable multiplicative covariance inflation.
- **Multirate PMU + SCADA, dropouts, outliers & discrete events:** Fuses high-rate PMU (e.g. 50 Hz / 20 ms) and slower SCADA (e.g. 1–2 Hz) streams on a common calendar; skips `NaN` missing channels transparently (growing uncertainty during dropouts and re-converging upon recovery); rejects gross spikes via normalized-innovation gating (`outlier_mode = :reject`) or Huber `R`-inflation (`:huber`); and adapts to discrete fault/switching `DSEEvent` transitions with optional covariance inflation.
- **Built-in physical equipment models:** `synchronous_machine_dse_model` (4th-order flux-decay + augmented mechanical power), `dynamic_load_dse_model` (Karlsson–Hill exponential recovery), `ibr_dse_model` (virtual-synchronous / grid-forming inverter), plus arbitrary user-supplied `DSEModelSpec` DAE callbacks.

## Validity Limits and Exclusions

- Dynamic state estimation tracks electromechanical and reduced-order converter/load phasor dynamics; it does not estimate sub-cycle electromagnetic switching waveforms.
- Without an active numerical solver backend, `run_dynamic_state_estimation` returns `SolverUnavailableResult` requiring capability `:dynamic_state_estimation`.
