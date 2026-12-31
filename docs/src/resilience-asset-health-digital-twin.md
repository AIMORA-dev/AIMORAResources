# Resilience and asset health

Distinguish the observed equipment condition from a simulated outage scenario. Record the observation date and the assumptions behind the restoration sequence.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.ResilienceAssetTwinStudy` provides three distinct operational-risk and lifecycle capabilities:

- **Extreme-Event Resilience (`run_resilience_assessment`):** Evaluates time-varying hurricane, ice, wildfire, or seismic hazard trajectories with lognormal asset fragility curves, priority-weighted crew dispatch after safe hazard thresholds, local backup generation, and deterministic portable Xoshiro256++ Monte Carlo CVaR tail-risk (`mean_ens_mwh`, `p95_ens_mwh`, `cvar95_ens_mwh`, critical-load survival, and recovery trapezoid). Explicitly separated from ordinary reliability indices (`SAIDI`/`SAIFI`).
- **Asset Health & Remaining-Life Prognosis (`run_asset_health_prognosis`):** Combines IEC 60599 / Duval Triangle 1 Dissolved Gas Analysis (DGA) fault classification, cellulose degradation alerts ($CO_2/CO$ and 2-FAL furans), cumulative thermal loss-of-life, and conditional Weibull aging to emit a composite Health Index, annualized failure probability, bounded remaining useful life (`rul_p10_yr`, `rul_p50_yr`, `rul_p90_yr`), and maintenance action tier.
- **Online Security Monitoring & Calibrated Digital Twin (`run_digital_twin_step`):** Evaluates quality-gated telemetry against canonical engineering state using normalized residuals, one-sided CUSUM drift detection, security alarm tiers (`:normal`, `:alert`, `:emergency`), and forgetting-factor RLS bias tracking with 95% confidence bounds. Live telemetry never overwrites canonical engineering truth (`canonical_overwritten === false`, explicit human approval required).
