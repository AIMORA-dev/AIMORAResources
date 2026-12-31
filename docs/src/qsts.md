# Quasi-static time series

Use time-stamped load and generation profiles to study how operating conditions change over a day. Align the profiles and controller schedules before selecting a time interval.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.QSTSStudy` provides calendar-driven quasi-static time-series simulation over balanced AC networks with persistent discrete and continuous equipment states, weather and tariff profiles, warm-started sparse AC power flow, deterministic checkpoint/cold restart, uncertainty envelopes, and selective escalation into dynamic DAE/RMS or EMT domains.

## Capabilities

- **Exact calendar and event chronology (`QSTSCase`, `QSTSProfile`, `QSTSEvent`):** Strictly increasing calendar timestamps (`times_s`) supporting 15-minute diurnal studies through 8,760-hour annual studies, wildcard (`"*"`) or ID-specific active/reactive load and generator profiles, weather profiles (`:irradiance_w_m2`, `:temperature_c`, `:wind_m_s`), time-of-use tariffs (`:tariff_per_mwh`), and discrete switching/control events (`:open_branch`, `:close_branch`, `:trip_der`, `:restore_der`, `:set_tap`, `:set_cap_step`).
- **Persistent equipment controllers:**
  - **OLTC voltage regulators (`QSTSRegulatorSpec`):** Bandwidth deadband (`±deadband_pu/2`), signed delay timer across steps, tap limits, per-interval step budget, and cumulative tap operation counting.
  - **Switched capacitor banks (`QSTSCapacitorSpec`):** Voltage hysteresis (`v_on_pu < v_off_pu`), delay timers, discrete multi-step shunt switching, and operation counters.
  - **Battery Energy Storage Systems (`QSTSStorageSpec`):** `:schedule`, `:tariff_arbitrage`, and `:peak_shaving` dispatch modes with asymmetric charge/discharge efficiencies (`eta_charge`, `eta_discharge`), SoC bounds clamping, and exact energy conservation tracking (`E(T) - E(0) = E_charged - E_discharged - E_loss`).
  - **Weather-driven DER & IEEE 1547 smart inverters (`QSTSDERSpec`):** PV NOCT cell-temperature derating, cubic wind power curves, watt-priority Volt-VAR (`vv_v1..vv_v4`) and Volt-Watt (`vw_v_start..vw_v_stop`) curves solved to a self-consistent AC fixed point.
  - **Protection state machines (`QSTSProtectionSpec`):** Thermal overload, bus overvoltage, and bus undervoltage relays with pickup delay timers, auto-reclose timers, and lockout logic.
- **Warm starts & bit-for-bit checkpoint restart (`QSTSCheckpoint`):** Reusing converged `(V, θ)` solutions reduces Newton iterations while matching cold flat-start AC power flow to solver tolerance. Any run can stop at `stop_step` and resume from `checkpoint` with identical states, voltages, and control chronologies.
- **Uncertainty envelopes (`run_qsts_uncertainty_envelope`):** Deterministic scenario ensembles returning `p10/p50/p90` minimum-voltage trajectories, energy losses, tariff cost envelopes, and escalation counts.
- **Selective domain escalation (`QSTSEscalationPolicy`, `QSTSEscalationTrigger`):** Automatically flags voltage limit violations, large step-to-step voltage jumps, thermal overloads, AC power-flow nonconvergence (`:dae_rms`), and protection trips (`:emt`).

## Validity Limits and Exclusions

- QSTS models quasi-steady-state equilibrium sequences and slow discrete control timers; it does not integrate sub-second electromechanical swing dynamics (`AIMORA.RMSDynamics`) or microsecond electromagnetic switching transients (`AIMORA.EMTStudy`). Use emitted `QSTSEscalationTrigger` records to escalate flagged timestamps into DAE/RMS or EMT studies.
- The current public QSTS contract runs balanced positive-sequence AC power flow (`BalancedPowerFlowCase`). Unbalanced four-wire phase-domain QSTS will extend the same calendar and persistent controller architecture once unbalanced phase-domain power flow is integrated on `main`.
- Without an active numerical solver backend, `run_qsts` and `run_qsts_uncertainty_envelope` return `SolverUnavailableResult` requiring capability `:qsts`.
