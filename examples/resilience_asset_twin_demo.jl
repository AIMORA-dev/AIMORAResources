#!/usr/bin/env julia
# Example: Hurricane Resilience Hardening Comparison & Transformer Health Prognosis

using AIMORA
using AIMORA.ResilienceAssetTwinStudy

assets_base = [
    ResilienceAssetSpec("HOSP_FDR"; served_load_mw = 12.0, critical = true, fragility_median = 40.0, repair_hours = 8.0, backup_gen_mw = 4.0),
    ResilienceAssetSpec("RES_FDR";  served_load_mw = 25.0, critical = false, fragility_median = 38.0, repair_hours = 10.0),
]
assets_hard = [
    ResilienceAssetSpec("HOSP_FDR"; served_load_mw = 12.0, critical = true, fragility_median = 40.0, repair_hours = 8.0, backup_gen_mw = 12.0, hardened = true),
    ResilienceAssetSpec("RES_FDR";  served_load_mw = 25.0, critical = false, fragility_median = 38.0, repair_hours = 10.0, hardened = true),
]
wind = [15.0, 28.0, 45.0, 52.0, 40.0, 22.0, 12.0]

r_base = run_resilience_assessment(ResilienceEventCase(; name = "base_storm", hazard_intensity_profile = wind, assets = assets_base, n_scenarios = 400))
if r_base isa AIMORA.SolverUnavailableResult
    println("Resilience mode = ", r_base.mode)
else
    r_hard = run_resilience_assessment(ResilienceEventCase(; name = "hard_storm", hazard_intensity_profile = wind, assets = assets_hard, n_scenarios = 400))
    println("Base ENS=", round(r_base.mean_ens_mwh; digits=1), " MWh (CritSurv=", round(r_base.mean_critical_survival_pct; digits=1), "%) -> Hardened ENS=",
            round(r_hard.mean_ens_mwh; digits=1), " MWh (CritSurv=", round(r_hard.mean_critical_survival_pct; digits=1), "%)")
end
