using AIMORA

const OPF = AIMORA.OPFSecurityHostingStudy

function main()
    buses = [
        OPF.OPFBusSpec("B1"; nominal_kv = 138.0, is_slack = true, pd_mw = 0.0, qd_mvar = 0.0, v_min_pu = 0.95, v_max_pu = 1.05),
        OPF.OPFBusSpec("B2"; nominal_kv = 138.0, pd_mw = 20.0, qd_mvar = 5.0, v_min_pu = 0.95, v_max_pu = 1.05),
        OPF.OPFBusSpec("B3"; nominal_kv = 138.0, pd_mw = 120.0, qd_mvar = 30.0, v_min_pu = 0.95, v_max_pu = 1.05),
    ]
    branches = [
        OPF.OPFBranchSpec("L12", "B1", "B2"; r_pu = 0.01, x_pu = 0.10, s_max_mva = 120.0),
        OPF.OPFBranchSpec("L13", "B1", "B3"; r_pu = 0.01, x_pu = 0.10, s_max_mva = 60.0),
        OPF.OPFBranchSpec("L23", "B2", "B3"; r_pu = 0.01, x_pu = 0.10, s_max_mva = 120.0),
    ]
    gens = [
        OPF.OPFGeneratorSpec("G1", "B1"; p_min_mw = 0.0, p_max_mw = 150.0, q_min_mvar = -80.0, q_max_mvar = 80.0, c2_per_mw2 = 0.02, c1_per_mw = 15.0),
        OPF.OPFGeneratorSpec("G2", "B2"; p_min_mw = 0.0, p_max_mw = 150.0, q_min_mvar = -80.0, q_max_mvar = 80.0, c2_per_mw2 = 0.05, c1_per_mw = 25.0),
    ]
    case = OPF.OPFNetworkCase(name = "congested_3bus_demo", base_mva = 100.0, buses = buses, branches = branches, generators = gens)

    r_dc = OPF.run_dc_opf(case)
    if r_dc isa AIMORA.SolverUnavailableResult
        println("Open-core mode: ", r_dc.message)
        return r_dc
    end
    r_ac = OPF.run_ac_opf(case)
    r_sec = OPF.run_contingency_security(case)
    r_hc = OPF.run_hosting_capacity(case; settings = OPF.HostingCapacitySettings(candidate_buses = ["B2", "B3"], p_search_max_mw = 120.0))

    println("DC-OPF cost=\$", round(r_dc.objective_value; digits = 2), "/h | LMPs=", round.([b.lmp_p_per_mwh for b in r_dc.bus_results]; digits = 2))
    println("AC-OPF cost=\$", round(r_ac.objective_value; digits = 2), "/h (losses=", round(r_ac.total_losses_mw; digits = 2), " MW) | LMPs=", round.([b.lmp_p_per_mwh for b in r_ac.bus_results]; digits = 2))
    println("N-1 Security: ", r_sec.n_secure, "/", r_sec.n_contingencies, " secure (worst=", r_sec.events[1].contingency_id, ", AC load=", round(r_sec.events[1].ac_max_loading_pct; digits = 1), "%)")
    println("DER Hosting Capacity: ", [(c.bus_id, round(c.max_der_mw; digits = 2), c.binding_constraint) for c in r_hc.bus_capacities])
    return (dc = r_dc, ac = r_ac, security = r_sec, hosting = r_hc)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
