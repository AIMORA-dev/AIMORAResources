using AIMORA
using AIMORAReferenceModels
using Printf

if !AIMORA.solver_available() && Base.find_package("AIMORASolvers") !== nothing
    @eval using AIMORASolvers
    @eval AIMORA.activate_solver!(AIMORASolvers.production_backend())
end

const PF  = AIMORA.BalancedPowerFlow
const RMS = AIMORA.RMSDynamics
const SS  = AIMORA.SmallSignalStudy

function build_kundur(with_pss::Bool)
    dk = kundur_two_area_benchmark_data()
    pf = PF.BalancedPowerFlowCase(
        revision = "ex-kundur-ss-pf",
        base_mva = dk.base_mva,
        frequency_hz = dk.frequency_hz,
        buses = [PF.BalancedBus(id = b.id, nominal_kv = b.kv, bus_type = b.type, v_init_pu = b.v0) for b in dk.buses],
        generators = [PF.BalancedGenerator(id = g.id, bus = g.bus, p_mw = g.p_mw, v_setpoint_pu = g.v_sp, slack_weight = g.slack_w) for g in dk.generators],
        loads = [PF.BalancedLoad(id = l.id, bus = l.bus, p_mw = l.p_mw, q_mvar = l.q_mvar, zip_z_p = 1.0, zip_p_p = 0.0, zip_z_q = 1.0, zip_p_q = 0.0) for l in dk.loads],
        shunts = [PF.BalancedShunt(id = s.id, bus = s.bus, b_mvar = s.b_mvar) for s in dk.shunts],
        branches = [PF.BalancedBranch(id = br.id, from_bus = br.from, to_bus = br.to, r_pu = br.r, x_pu = br.x, b_ch_pu = br.b, kind = br.kind) for br in dk.branches],
    )
    pss = with_pss ? RMS.RMSPSSSpec(kind = :pss1a, ks = 20.0, tw_s = 10.0, t1_s = 0.05, t2_s = 0.02, t3_s = 3.0, t4_s = 5.4, vs_min_pu = -0.15, vs_max_pu = 0.15) : RMS.RMSPSSSpec(kind = :none)
    machs = [
        RMS.RMSSynchronousMachineSpec(
            id = g.id, generator_id = g.id, bus = g.bus, model = :two_axis,
            mva_base = g.mva, h_s = g.h_s, d_pu = 0.0, ra_pu = 0.0025,
            xd_pu = 1.8, xdp_pu = 0.30, xq_pu = 1.7, xqp_pu = 0.55, td0p_s = 8.0, tq0p_s = 0.4,
            exciter = RMS.RMSExciterSpec(kind = :ieee_st1a, ka = 200.0, ta_s = 0.02, tr_s = 0.01, efd_min_pu = -6.0, efd_max_pu = 6.0),
            pss = pss,
        ) for g in dk.generators
    ]
    return pf, RMS.RMSDynamicsCase(revision = with_pss ? "ex-kundur-pss" : "ex-kundur-nopss", power_flow_case = pf, machines = machs)
end

function main()
    pf, rc_no = build_kundur(false)
    op = PF.run_balanced_power_flow(pf)
    if op isa AIMORA.SolverUnavailableResult
        println("Open-core mode: ", op.message)
        return
    end
    _, rc_pss = build_kundur(true)

    ss_no  = SS.run_small_signal_analysis(rc_no, op)
    ss_pss = SS.run_small_signal_analysis(rc_pss, op)

    ia_no  = filter(m -> m.omega_rad_s > 0.0 && 0.3 <= m.frequency_hz <= 0.9, ss_no.modes)[1]
    ia_pss = filter(m -> m.omega_rad_s > 0.0 && 0.3 <= m.frequency_hz <= 0.9, ss_pss.modes)[1]
    @printf("No PSS  inter-area mode: f=%.4f Hz  zeta=%.4f  dom=%s\n", ia_no.frequency_hz, ia_no.damping_ratio, ia_no.dominant_state)
    @printf("With PSS inter-area mode: f=%.4f Hz  zeta=%.4f  subsystems=%s\n", ia_pss.frequency_hz, ia_pss.damping_ratio, string(ia_pss.subsystem_participations[1:min(3, end)]))

    sh = SS.extract_electromechanical_mode_shape(ss_no, ia_no.index)
    println("Inter-area speed mode shape:")
    for ms in sh.machine_speed_shapes
        @printf("  %-4s mag=%.3f  angle=%+7.2f deg\n", ms.machine_id, ms.magnitude, ms.phase_deg)
    end

    cmp = SS.compare_linear_vs_nonlinear_small_perturbation(rc_pss, op; load_step_bus = "B7", delta_p_mw = 1.0, t_stop_s = 1.5)
    @printf("Linear vs Nonlinear (+1 MW at B7, 1.5 s): max_rel_err=%.4f%%  max_dv=%.2e pu\n", 100 * cmp.max_rel_state_error, cmp.max_abs_voltage_error)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
