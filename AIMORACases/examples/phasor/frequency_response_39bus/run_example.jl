using AIMORA
using AIMORAReferenceModels
using Printf

if !AIMORA.solver_available() && Base.find_package("AIMORASolvers") !== nothing
    @eval using AIMORASolvers
    @eval AIMORA.activate_solver!(AIMORASolvers.production_backend())
end

const PF = AIMORA.BalancedPowerFlow
const RMS = AIMORA.RMSDynamics
const FR = AIMORA.FrequencyResponseStudy

function main()
    d = ieee39_new_england_benchmark_data()
    pf_case = PF.BalancedPowerFlowCase(
        revision = "example-ieee39-bess-pf-v1",
        base_mva = d.base_mva,
        frequency_hz = d.frequency_hz,
        buses = [PF.BalancedBus(id = b.id, nominal_kv = b.kv, bus_type = b.type, v_init_pu = b.v0) for b in d.buses],
        generators = [PF.BalancedGenerator(id = g.id, bus = g.bus, p_mw = g.p_mw, v_setpoint_pu = g.v_sp, slack_weight = g.slack_w) for g in d.generators],
        loads = [PF.BalancedLoad(id = l.id, bus = l.bus, p_mw = l.p_mw, q_mvar = l.q_mvar, zip_z_p = 0.3, zip_i_p = 0.3, zip_p_p = 0.4) for l in d.loads],
        branches = [PF.BalancedBranch(id = br.id, from_bus = br.from, to_bus = br.to, r_pu = br.r, x_pu = br.x, b_ch_pu = br.b, tap_ratio = br.tap, kind = br.kind) for br in d.branches],
    )

    op = PF.run_balanced_power_flow(pf_case)
    if op isa AIMORA.SolverUnavailableResult
        println("Open-core mode: ", op.message)
        return
    end

    mach39 = [
        RMS.RMSSynchronousMachineSpec(
            id = g.id, generator_id = g.id, bus = g.bus, model = :two_axis,
            mva_base = g.mva, h_s = g.h_s, d_pu = 1.5,
            xd_pu = g.xd, xdp_pu = g.xdp, xq_pu = g.xq, xqp_pu = g.xqp, td0p_s = g.td0p, tq0p_s = g.tq0p,
            exciter = RMS.RMSExciterSpec(kind = :ieee_st1a, ka = 30.0, efd_min_pu = -5.0, efd_max_pu = 8.0),
            governor = RMS.RMSGovernorSpec(kind = :tgov1, droop_r = 0.05, p_max_pu = 12.0),
        ) for g in d.generators
    ]
    sites = FR.ieee39_bess_303mw_sites()
    ev = [RMS.RMSEventSpec(id = "trip_g5", time_s = 0.2, kind = :generator_trip, target_id = "G5")]

    res_ind = nothing
    ibr_ind = nothing
    for treatment in (:no_ffr, :aggregate_fleet, :individual_sites)
        ibrs = FR.build_bess_ibr_specs(sites; treatment = treatment, ffr_mode = :combined, fleet_droop_mw_per_hz = 600.0, fleet_derivative_mws_per_hz = 200.0, fleet_step_mw = 90.0)
        rc = RMS.RMSDynamicsCase(revision = "ex39-$(treatment)", power_flow_case = pf_case, machines = mach39, ibrs = ibrs, events = ev, t_stop_s = 4.0)
        res = RMS.run_rms_dynamics(rc, op)
        m = FR.analyze_frequency_response(res; event_time_s = 0.2, rocof_window_s = 0.5)
        @printf(
            "%-17s nadir=%.4f Hz (t=%.2f s)  peak_RoCoF=%.4f Hz/s  BESS_peak=%.1f MW  E_bess=%.4f MWh  KE=%.0f->%.0f MW*s\n",
            String(treatment), m.f_nadir_hz, m.t_nadir_s, m.peak_rocof_hz_per_s, m.peak_bess_delivered_mw, m.bess_energy_mwh, m.ke_pre_mws, m.ke_post_mws,
        )
        if treatment === :individual_sites
            res_ind = res; ibr_ind = ibrs
        end
    end

    pmu_rec = FR.extract_pmu_streams_20ms(res_ind; event_time_s = 0.2, disturbance_delta_p_mw = -508.0)
    bess_models = FR.build_bess_attribution_models(ibr_ind)
    attr = FR.run_bess_attribution_on_pmu_record(pmu_rec, bess_models; estimation_window_s = 1.0)
    @printf(
        "20 ms PMU Attribution (90/600/200, win=1.0 s, true H_post=%.1f s): measured=%.2f s (%s) | reconstructed=%.2f s (%s) | omitted=%.2f s (%s) | actual_RMSE=%.2f MW (lookahead=%.3f s) | causal_RMSE=%.2f MW\n",
        attr.true_h_post_s,
        attr.measured.h_est_s, String(attr.measured.inertia_kind),
        attr.reconstructed.h_est_s, String(attr.reconstructed.inertia_kind),
        attr.omitted.h_est_s, String(attr.omitted.inertia_kind),
        attr.reconstruction_rmse_mw,
        attr.estimator_lookahead_latency_s,
        attr.causal_reconstruction_rmse_mw,
    )
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
