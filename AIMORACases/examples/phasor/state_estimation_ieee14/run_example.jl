using AIMORA
using AIMORAReferenceModels

const PF = AIMORA.BalancedPowerFlow
const SE = AIMORA.StateEstimationStudy

function build_ieee14_se_case()
    d14 = ieee14_voltage_stability_benchmark_data()
    buses = [PF.BalancedBus(id = b.id, nominal_kv = b.kv, bus_type = b.type, v_init_pu = b.v0) for b in d14.buses]
    gens  = [PF.BalancedGenerator(id = g.id, bus = g.bus, p_mw = g.p_mw, v_setpoint_pu = g.v_sp, q_min_mvar = g.q_min, q_max_mvar = g.q_max, slack_weight = g.slack_w) for g in d14.generators]
    loads = [PF.BalancedLoad(id = l.id, bus = l.bus, p_mw = l.p_mw, q_mvar = l.q_mvar) for l in d14.loads]
    shunts = [PF.BalancedShunt(id = s.id, bus = s.bus, g_mw = s.g_mw, b_mvar = s.b_mvar) for s in d14.shunts]
    branches = [PF.BalancedBranch(id = br.id, from_bus = br.from, to_bus = br.to, r_pu = br.r, x_pu = br.x, b_ch_pu = br.b, tap_ratio = br.tap) for br in d14.branches]
    return PF.BalancedPowerFlowCase(revision = "ieee14-se", base_mva = d14.base_mva, buses = buses, generators = gens, loads = loads, shunts = shunts, branches = branches)
end

function main()
    pf14 = build_ieee14_se_case()
    if !AIMORA.solver_available()
        sc = SE.SECase(base_case = pf14, measurements = [SE.SEMeasurement(id = "V1", kind = :v_mag, target_id = "B1", value = 1.06, sigma = 0.002)])
        r = SE.run_state_estimation(sc)
        println("Open-core mode verified: run_state_estimation returned SolverUnavailableResult (required capability = :$(r.required_capability))")
        return 0
    end
    op = PF.run_balanced_power_flow(pf14)
    meas = SE.SEMeasurement[]
    for b in op.buses
        push!(meas, SE.SEMeasurement(id = "V_$(b.id)", kind = :v_mag, target_id = b.id, value = b.voltage_pu, sigma = 0.004))
        push!(meas, SE.SEMeasurement(id = "P_$(b.id)", kind = :p_inj, target_id = b.id, value = b.p_gen_mw - b.p_load_mw, sigma = 1.0))
        push!(meas, SE.SEMeasurement(id = "Q_$(b.id)", kind = :q_inj, target_id = b.id, value = b.q_gen_mvar - b.q_load_mvar, sigma = 1.0))
    end
    for br in op.branches
        push!(meas, SE.SEMeasurement(id = "PF_$(br.id)", kind = :p_flow_from, target_id = br.id, value = br.p_from_mw, sigma = 0.8))
        push!(meas, SE.SEMeasurement(id = "QF_$(br.id)", kind = :q_flow_from, target_id = br.id, value = br.q_from_mvar, sigma = 0.8))
    end
    # Add synchronized PMU at B1 and B9
    push!(meas, SE.SEMeasurement(id = "PMU_V1", kind = :pmu_v_mag, target_id = "B1", value = op.buses[1].voltage_pu, sigma = 0.0005))
    push!(meas, SE.SEMeasurement(id = "PMU_A1", kind = :pmu_v_ang_rad, target_id = "B1", value = op.buses[1].angle_rad, sigma = 0.0005))
    push!(meas, SE.SEMeasurement(id = "PMU_A9", kind = :pmu_v_ang_rad, target_id = "B9", value = op.buses[9].angle_rad, sigma = 0.0005))

    sc = SE.SECase(
        revision = "ieee14-se-v1", base_case = pf14, measurements = meas,
        parameter_uncertainties = [SE.SEParameterUncertainty(branch_id = "L1_2", sigma_x_pu = 0.003)],
    )
    res = SE.run_state_estimation(sc)
    max_dv = maximum(abs, res.voltage_pu .- [b.voltage_pu for b in op.buses])
    println("IEEE 14-Bus Hybrid SCADA+PMU SE: status=$(res.status), iters=$(res.iterations), max|dV|=$(max_dv) pu, chi2=$(round(res.chi2_stat; digits=4))")
    println("  Param uncertainty widens B2 angle sigma: $(round(res.angle_sigma_rad[2]; digits=6)) -> $(round(res.total_angle_sigma_rad[2]; digits=6)) rad")
    return 0
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
