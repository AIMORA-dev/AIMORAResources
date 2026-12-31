module ResilienceAssetTwinReference

# Independent closed-form analytical references for extreme-event resilience and asset health:
# - REQ-RESILIENCE-001 (Exact 1-asset deterministic storm analytical ENS & fragility failure probability)
# - REQ-ASSET-HEALTH-001 (Exact conditional Weibull 1-year PoF and median RUL closed form)
# Shares no production solver code.

export independent_single_asset_resilience_exact,
       independent_weibull_conditional_rul

"""
    independent_single_asset_resilience_exact(load_mw, backup_mw, p_fail, repair_hours)

Exact expected Energy Not Supplied for a single asset subjected to an instantaneous
storm shock with exact failure probability `p_fail` and deterministic repair time `repair_hours`.
"""
function independent_single_asset_resilience_exact(load_mw::Float64, backup_mw::Float64, p_fail::Float64, repair_hours::Float64)
    unserved_mw = max(0.0, load_mw - backup_mw)
    return (expected_ens_mwh = p_fail * unserved_mw * repair_hours, unserved_if_failed_mwh = unserved_mw * repair_hours)
end

"""
    independent_weibull_conditional_rul(t_eff, beta, eta_eff)

Exact conditional Weibull 1-year probability of failure and p10/p50/p90 remaining useful life.
"""
function independent_weibull_conditional_rul(t_eff::Float64, beta::Float64, eta_eff::Float64)
    h0 = (t_eff / eta_eff)^beta
    pof = 1.0 - exp(-(((t_eff + 1.0) / eta_eff)^beta - h0))
    rul(q) = max(0.0, eta_eff * ((h0 - log(1.0 - q))^(1.0 / beta)) - t_eff)
    return (pof_1yr = pof, rul_p10 = rul(0.10), rul_p50 = rul(0.50), rul_p90 = rul(0.90))
end

end # module ResilienceAssetTwinReference
