using Printf
using AIMORA

const FD = AIMORA.FaultDuty
const ANSI = AIMORA.ANSIShortCircuitStudy

"""
Runnable ANSI/IEEE C37.010 / C37.5 / C37.13 industrial breaker-duty example.

Demonstrates a 60 Hz 138 kV / 13.8 kV / 0.48 kV facility with utility supply,
local turbine co-generator, large/medium/small induction motors, and mixed
HV/MV C37.010 (5-cycle symmetrical), legacy C37.5 (8-cycle total-current), and
480 V C37.13 (LV test X/R = 6.6) circuit breaker duty checks.
"""
function build_industrial_ansi_c37_case()
    return ANSI.ANSIShortCircuitCase(
        name = "industrial_138_13p8_0p48kv_ansi_c37",
        frequency_hz = 60.0,
        base_mva = 100.0,
        buses = [
            ANSI.ANSIBusSpec("HV_138kV", 138.0),
            ANSI.ANSIBusSpec("MV_MAIN_13p8kV", 13.8),
            ANSI.ANSIBusSpec("LV_MCC_480V", 0.48),
        ],
        utilities = [
            ANSI.ANSIUtilitySpec("UTIL_138kV", "HV_138kV"; mva_3ph = 3500.0, x_over_r = 22.0, x0_over_x1 = 1.1),
        ],
        transformers = [
            ANSI.ANSITransformerSpec("T_MAIN_40MVA", "HV_138kV", "MV_MAIN_13p8kV"; mva = 40.0, z_pct = 8.5, x_over_r = 25.0, vector_group = :Dyn),
            ANSI.ANSITransformerSpec("T_LV_2MVA", "MV_MAIN_13p8kV", "LV_MCC_480V"; mva = 2.0, z_pct = 5.75, x_over_r = 8.0, vector_group = :Dyn),
        ],
        generators = [
            ANSI.ANSIGeneratorSpec("COGEN_15MVA", "MV_MAIN_13p8kV"; mva = 15.0, kv = 13.8, xd_pp_pu = 0.14, xd_p_pu = 0.22, x_over_r = 40.0),
        ],
        motors = [
            ANSI.ANSIMotorSpec("M_COMP_6MVA", "MV_MAIN_13p8kV"; mva = 6.0, kv = 13.8, x_pp_pu = 0.167, x_over_r = 20.0, motor_class = :induction_large),
            ANSI.ANSIMotorSpec("M_PUMP_2MVA", "MV_MAIN_13p8kV"; mva = 2.0, kv = 13.8, x_pp_pu = 0.167, x_over_r = 12.0, motor_class = :induction_medium),
            ANSI.ANSIMotorSpec("M_LV_GRP", "LV_MCC_480V"; mva = 0.8, kv = 0.48, x_pp_pu = 0.167, x_over_r = 6.0, motor_class = :induction_small),
        ],
        breaker_ratings = [
            ANSI.ANSIBreakerRatingSpec("CB_HV_138", "HV_138kV"; rating_basis = :c37_010_sym, breaker_cycles = 3, interrupting_rated_ka = 40.0, closing_latching_peak_rated_ka = 104.0),
            ANSI.ANSIBreakerRatingSpec("CB_MV_SYM", "MV_MAIN_13p8kV"; rating_basis = :c37_010_sym, breaker_cycles = 5, interrupting_rated_ka = 40.0, momentary_asym_rms_rated_ka = 64.0, closing_latching_peak_rated_ka = 104.0),
            ANSI.ANSIBreakerRatingSpec("CB_MV_TOT", "MV_MAIN_13p8kV"; rating_basis = :c37_5_total, breaker_cycles = 8, interrupting_rated_ka = 45.0),
            ANSI.ANSIBreakerRatingSpec("CB_LV_480", "LV_MCC_480V"; rating_basis = :c37_13_lv, lv_test_xr = 6.6, interrupting_rated_ka = 65.0),
        ],
    )
end

function main()
    case = build_industrial_ansi_c37_case()
    settings = ANSI.ANSIShortCircuitSettings(
        impedance_method = :e_over_x,
        rating_basis = :c37_010_sym,
        breaker_cycles = 5,
        fault_types = [:three_phase, :slg],
    )
    res = ANSI.run_ansi_short_circuit(case, settings)
    if res isa AIMORA.SolverUnavailableResult
        println("Open-core mode: $(res.message)")
        return res
    end
    println("=== ANSI/IEEE C37 Short-Circuit & Breaker Duty ($(res.standard.standard_id)) ===")
    println("Status: $(res.status) | All ratings passed: $(res.all_ratings_passed) | Worst util: $(round(res.worst_utilization_pct; digits=1))%")
    for bus in case.buses
        d = ANSI.ansi_bus_duty_detail(res, bus.id; fault_type = :three_phase)
        @printf(
            "%-16s | X/R(ANSI)=%5.1f (cplx=%5.1f) | NACD=%.2f | MF=%.3f | MomSym=%6.2f MomAsym=%6.2f Peak=%6.2f | IntAdj=%6.2f kA\n",
            bus.id, d.x_over_r_ansi, d.x_over_r_complex, d.nacd, d.mf_effective,
            d.i_mom_sym_ka, d.i_mom_asym_rms_ka, d.i_closing_latching_peak_ka, d.i_int_adj_ka,
        )
    end
    return res
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
