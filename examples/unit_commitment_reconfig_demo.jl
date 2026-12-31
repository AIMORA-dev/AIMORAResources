#!/usr/bin/env julia
# Example: Multi-period Unit Commitment with BESS & Baran-Wu 33-Bus Feeder Reconfiguration

using AIMORA
using AIMORA.UnitCommitmentReconfigStudy

u1 = ThermalUnitSpec("BaseCoal"; p_min_mw = 40.0, p_max_mw = 120.0, c0_fixed = 120.0, c1_per_mw = 22.0, c2_per_mw2 = 0.02, startup_cost = 250.0, min_up_hours = 3, min_down_hours = 2, emission_t_per_mwh = 0.85, initial_on = true, initial_hours_in_state = 4, initial_p_mw = 80.0)
u2 = ThermalUnitSpec("GasCCGT"; p_min_mw = 20.0, p_max_mw = 90.0, c0_fixed = 70.0, c1_per_mw = 34.0, c2_per_mw2 = 0.04, startup_cost = 120.0, min_up_hours = 2, min_down_hours = 1, emission_t_per_mwh = 0.38, initial_on = false, initial_hours_in_state = 2)
bess = StorageUnitSpec("GridBESS"; p_charge_max_mw = 25.0, p_discharge_max_mw = 25.0, e_min_mwh = 5.0, e_max_mwh = 50.0, e_init_mwh = 25.0, e_final_min_mwh = 25.0, eta_charge = 0.94, eta_discharge = 0.94)

uc_case = UnitCommitmentCase(;
    name = "demo_6h_uc",
    demand_mw = [85.0, 110.0, 155.0, 165.0, 120.0, 90.0],
    spinning_reserve_mw = [15.0, 15.0, 20.0, 20.0, 15.0, 15.0],
    carbon_price_per_t = 40.0,
    thermal_units = [u1, u2],
    storage_units = [bess],
)

res = run_unit_commitment(uc_case)
if res isa AIMORA.SolverUnavailableResult
    println("UC mode = ", res.mode, " (", res.message, ")")
elseif res.converged
    println("UC status = ", res.status,
            " | Total cost = \$", round(res.total_cost; digits = 2),
            " | Dual LB = \$", round(res.dual_lower_bound; digits = 2),
            " | Gap = ", round(res.optimality_gap_pct; digits = 3), "%")
end
