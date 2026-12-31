# Public example: Distribution Reliability (IEEE 1366) & Correlated Probabilistic AC Power Flow

using AIMORA
using AIMORA.ReliabilityProbabilisticStudy

function main()
    # 1. Distribution feeder reliability with tie-switch restoration & HL-I generation COPT
    rel_case = ReliabilityCase(;
        name = "urban_feeder_reliability_example",
        source_buses = ["SUB_A", "SUB_B"],
        load_points = [
            ReliabilityLoadPointSpec("LP1", "B1"; customer_count = 150, avg_load_kw = 300.0, customer_class = :residential),
            ReliabilityLoadPointSpec("LP2", "B2"; customer_count = 250, avg_load_kw = 500.0, customer_class = :commercial),
        ],
        components = [
            ReliabilityComponentSpec("SEC1", "SUB_A", "B1"; failure_rate_per_yr = 0.20, repair_time_hr = 4.0, switching_time_hr = 0.5, has_isolating_switch = true),
            ReliabilityComponentSpec("SEC2", "B1", "B2"; failure_rate_per_yr = 0.30, repair_time_hr = 5.0, switching_time_hr = 0.5, has_isolating_switch = true),
            ReliabilityComponentSpec("TIE_B", "B2", "SUB_B"; failure_rate_per_yr = 0.0, repair_time_hr = 0.0, switching_time_hr = 0.5, is_normally_open_tie = true, transfer_capacity_kw = 1000.0),
        ],
        generators = [
            GenerationUnitReliabilitySpec("G1"; capacity_mw = 50.0, forced_outage_rate = 0.04),
            GenerationUnitReliabilitySpec("G2"; capacity_mw = 50.0, forced_outage_rate = 0.04),
            GenerationUnitReliabilitySpec("G3"; capacity_mw = 30.0, forced_outage_rate = 0.06),
        ],
        hourly_load_mw = [90.0],
        switching_enabled = true,
    )
    r_res = run_reliability_analysis(rel_case; settings = ReliabilitySettings(method = :analytical_radial))
    if r_res isa AIMORA.SolverUnavailableResult
        println("Open-core mode: $(r_res.message) (capability=$(r_res.required_capability))")
        return r_res
    end
    validate_reliability_result(r_res)
    println("Reliability (analytical_radial + COPT):")
    println("  SAIFI=$(round(r_res.saifi; digits=3)) int/yr, SAIDI=$(round(r_res.saidi_hr; digits=3)) hr/yr, ASAI=$(round(r_res.asai; digits=6)), ENS=$(round(r_res.ens_kwh_per_yr; digits=1)) kWh/yr")
    println("  HL-I LOLP=$(round(r_res.lolp; digits=5)), LOLE=$(round(r_res.lole_hr_per_yr; digits=2)) hr/yr, EENS=$(round(r_res.eens_mwh_per_yr; digits=1)) MWh/yr")

    # 2. Correlated Latin Hypercube Probabilistic AC Power Flow + Scenario Reduction
    ppf_case = ProbabilisticPFCase(;
        name = "correlated_der_feeder_ppf",
        base_mva = 100.0,
        buses = [
            ProbabilisticPFBusSpec("B1"; bus_type = :slack, v_set_pu = 1.02),
            ProbabilisticPFBusSpec("B2"; bus_type = :pq, p_load_mw = 40.0, q_load_mvar = 12.0),
            ProbabilisticPFBusSpec("B3"; bus_type = :pq, p_load_mw = 30.0, q_load_mvar = 10.0),
        ],
        branches = [
            ProbabilisticPFBranchSpec("L12", "B1", "B2"; r_pu = 0.02, x_pu = 0.06, rate_mva = 90.0),
            ProbabilisticPFBranchSpec("L23", "B2", "B3"; r_pu = 0.02, x_pu = 0.06, rate_mva = 60.0),
        ],
        uncertain_vars = [
            UncertainVariableSpec("LD2_P", :bus_load_p_mw, "B2"; dist_kind = :normal, param1 = 40.0, param2 = 6.0, lower_bound = 0.0),
            UncertainVariableSpec("LD3_P", :bus_load_p_mw, "B3"; dist_kind = :normal, param1 = 30.0, param2 = 5.0, lower_bound = 0.0),
        ],
        correlation_matrix = [1.0 0.80; 0.80 1.0],
        v_min_pu = 0.95,
        v_max_pu = 1.05,
    )
    p_res = run_probabilistic_power_flow(ppf_case; settings = ProbabilisticSettings(method = :latin_hypercube, n_samples = 256, n_reduced_scenarios = 6))
    validate_probabilistic_result(p_res)
    v3 = p_res.bus_voltage_summaries[3]
    println("Probabilistic AC PF (LHS, N=$(p_res.n_converged)/$(p_res.n_samples)):")
    println("  Bus B3 voltage: mean=$(round(v3.mean; digits=4)) pu, p05=$(round(v3.p05; digits=4)), p95=$(round(v3.p95; digits=4)), viol=$(round(100*v3.violation_prob; digits=2))%")
    println("  Reduced scenarios: $(length(p_res.reduced_scenarios)) (weight sum=$(sum(s.weight for s in p_res.reduced_scenarios)))")
    return (r_res, p_res)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
