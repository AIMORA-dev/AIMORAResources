using Printf
using AIMORA

const FD = AIMORA.FaultDuty
const UF = AIMORA.UnbalancedFaultStudy

"""
Runnable general phase/sequence unbalanced fault analysis example.

Demonstrates a mutually coupled asymmetric 13.8 kV feeder fed through a Dyn11
transformer under a 3-stage evolving fault scenario:
  Stage 1 (0.06 s): High-impedance arc SLG fault on phase A at FEEDER_END
  Stage 2 (0.08 s): Evolves into bolted simultaneous cross-country SLG (phase A
                    at FEEDER_END + phase B at MID_BUS)
  Stage 3 (0.10 s): Single-pole breaker opens phase A on LINE_2 while fault clears
"""
function build_unbalanced_evolving_case()
    z_untransposed = ComplexF64[
        0.32 + 1.08im  0.11 + 0.42im  0.10 + 0.35im;
        0.11 + 0.42im  0.34 + 1.12im  0.11 + 0.39im;
        0.10 + 0.35im  0.11 + 0.39im  0.33 + 1.10im
    ]
    case = UF.UnbalancedFaultCase(
        name = "coupled_feeder_evolving_fault",
        frequency_hz = 60.0,
        base_mva = 100.0,
        buses = [
            UF.PhaseBusSpec("HV_115", 115.0),
            UF.PhaseBusSpec("MV_SUB", 13.8),
            UF.PhaseBusSpec("MID_BUS", 13.8),
            UF.PhaseBusSpec("FEEDER_END", 13.8),
        ],
        sources = [
            UF.PhaseVoltageSourceSpec("GRID_115", "HV_115"; z1_ohm = 0.5 + 4.5im, z0_ohm = 0.8 + 6.0im),
        ],
        transformers = [
            UF.PhaseTransformerSpec("TX_DYN11", "HV_115", "MV_SUB"; sn_mva = 25.0, z_pu = 0.005 + 0.08im, vector_group = :Dyn11),
        ],
        branches = [
            UF.PhaseBranchSpec("LINE_1", "MV_SUB", "MID_BUS"; z_abc_ohm = z_untransposed),
            UF.PhaseBranchSpec("LINE_2", "MID_BUS", "FEEDER_END"; z_abc_ohm = z_untransposed),
        ],
        shunts = [
            UF.PhaseShuntSpec("LOAD_END", "FEEDER_END", ComplexF64[0.015 0 0; 0 0.014 0; 0 0 0.016]),
        ],
    )
    scenario = UF.UnbalancedFaultScenario(
        "hif_to_crosscountry_to_1pole_open",
        [
            UF.FaultStageSpec("stage1_hif_a", [UF.HighImpedanceFaultEvent("FEEDER_END", :a; r_base_ohm = 40.0, r_arc_ohm = 15.0, i_ref_ka = 0.02)]; duration_s = 0.06),
            UF.FaultStageSpec("stage2_crosscountry", [
                UF.ShuntFaultEvent("FEEDER_END", :slg; phases = [:a]),
                UF.ShuntFaultEvent("MID_BUS", :slg; phases = [:b]),
            ]; duration_s = 0.08),
            UF.FaultStageSpec("stage3_1open_a", [UF.OpenConductorFaultEvent("LINE_2"; open_phases = [:a])]; duration_s = 0.10),
        ],
    )
    return case, scenario
end

function main()
    case, scenario = build_unbalanced_evolving_case()
    res = UF.run_unbalanced_fault(case, scenario)
    if res isa AIMORA.SolverUnavailableResult
        println("Open-core mode: $(res.message)")
        return res
    end
    println("=== General Phase/Sequence Unbalanced Fault Study ($(scenario.scenario_id)) ===")
    for st in res.diagnostics["unbalanced_stages"]
        @printf("Stage %-20s (dt=%.2f s) | max KCL res=%.2e | faulted buses=%s\n",
            st.stage_id, st.duration_s, st.max_kcl_residual_pu, join(sort!(collect(keys(st.fault_currents_by_bus_ka))), ", "))
        for bid in sort!(collect(keys(st.fault_currents_by_bus_ka)))
            iabc = st.fault_currents_by_bus_ka[bid]
            @printf("   %-12s |Ia|=%.4f  |Ib|=%.4f  |Ic|=%.4f kA\n", bid, abs(iabc[1]), abs(iabc[2]), abs(iabc[3]))
        end
    end
    println("Cumulative I^2*t by bus (kA^2*s): ", res.diagnostics["cumulative_i2t_by_bus"])
    return res
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
