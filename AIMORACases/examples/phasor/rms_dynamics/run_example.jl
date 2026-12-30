using AIMORA
using AIMORAReferenceModels
using Printf

if !AIMORA.solver_available() && Base.find_package("AIMORASolvers") !== nothing
    @eval using AIMORASolvers
    @eval AIMORA.activate_solver!(AIMORASolvers.production_backend())
end

const PF = AIMORA.BalancedPowerFlow
const RMS = AIMORA.RMSDynamics

function main()
    d = ieee9_wscc_benchmark_data()
    pf_case = PF.BalancedPowerFlowCase(
        revision = "example-ieee9-pf-v1",
        base_mva = d.base_mva,
        frequency_hz = d.frequency_hz,
        buses = [PF.BalancedBus(id = b.id, nominal_kv = b.kv, bus_type = b.type, v_init_pu = b.v0) for b in d.buses],
        generators = [PF.BalancedGenerator(id = g.id, bus = g.bus, p_mw = g.p_mw, v_setpoint_pu = g.v_sp, slack_weight = g.slack_w) for g in d.generators],
        loads = [PF.BalancedLoad(id = l.id, bus = l.bus, p_mw = l.p_mw, q_mvar = l.q_mvar, zip_z_p = 1.0, zip_p_p = 0.0, zip_z_q = 1.0, zip_p_q = 0.0) for l in d.loads],
        branches = [PF.BalancedBranch(id = br.id, from_bus = br.from, to_bus = br.to, r_pu = br.r, x_pu = br.x, b_ch_pu = br.b, kind = br.kind) for br in d.branches],
    )

    op = PF.run_balanced_power_flow(pf_case)
    if op isa AIMORA.SolverUnavailableResult
        println("Open-core mode: ", op.message)
        return
    end

    machines = [
        RMS.RMSSynchronousMachineSpec(
            id = g.id,
            generator_id = g.id,
            bus = g.bus,
            model = :two_axis,
            mva_base = g.mva,
            h_s = g.h_s,
            d_pu = g.d_pu,
            xd_pu = g.xd,
            xdp_pu = g.xdp,
            xq_pu = g.xq,
            xqp_pu = g.xqp,
            td0p_s = g.td0p,
            tq0p_s = g.tq0p,
            exciter = RMS.RMSExciterSpec(kind = :ieee_st1a, ka = 50.0, ta_s = 0.05, tr_s = 0.015),
            governor = RMS.RMSGovernorSpec(kind = :tgov1, droop_r = 0.05, p_max_pu = 2.5),
        ) for g in d.generators
    ]

    rms_case = RMS.RMSDynamicsCase(
        revision = "example-ieee9-fault-v1",
        power_flow_case = pf_case,
        machines = machines,
        events = [
            RMS.RMSEventSpec(id = "fault_b7", time_s = 0.10, kind = :bus_fault, target_id = "B7", r_fault_pu = 1.0e-4),
            RMS.RMSEventSpec(id = "clear_b7", time_s = 0.18, kind = :clear_fault, target_id = "B7"),
            RMS.RMSEventSpec(id = "trip_l57", time_s = 0.18, kind = :branch_trip, target_id = "L57", priority = 2),
        ],
        t_start_s = 0.0,
        t_stop_s = 2.0,
    )

    init = RMS.initialize_rms_dynamics(rms_case, op)
    @printf(
        "IEEE 9-bus initialized: valid=%s max_fx=%.2e max_fy=%.2e E_kin=%.1f MW*s\n",
        string(init.valid),
        init.max_initial_differential_residual,
        init.max_initial_algebraic_residual,
        init.initial_kinetic_energy_mws,
    )

    res = RMS.run_rms_dynamics(rms_case, op)
    @printf(
        "Fault simulation %s (stable=%s): max angle spread=%.2f deg, min V=%.3f pu, COI f=[%.3f, %.3f] Hz\n",
        String(res.status),
        string(res.stable),
        res.max_angle_spread_deg,
        res.min_bus_voltage_pu,
        res.min_coi_frequency_hz,
        res.max_coi_frequency_hz,
    )

    cct = RMS.compute_critical_clearing_time(rms_case, op; fault_bus = "B7", trip_branch_id = "L57", dt_min_s = 0.05, dt_max_s = 0.45, tolerance_s = 0.01)
    @printf("CCT at B7 (clearing L57): %.3f s (bracket=[%.3f, %.3f] s, %d evals)\n", cct.cct_estimate_s, cct.cct_low_s, cct.cct_high_s, cct.evaluations)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
