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
const NR  = AIMORA.NetworkReductionStudy

function main()
    dk = kundur_two_area_benchmark_data()
    pf = PF.BalancedPowerFlowCase(
        revision = "example-kundur-nr-v1",
        base_mva = dk.base_mva,
        frequency_hz = dk.frequency_hz,
        buses = [PF.BalancedBus(id = b.id, nominal_kv = b.kv, bus_type = b.type, v_init_pu = b.v0) for b in dk.buses],
        generators = [PF.BalancedGenerator(id = g.id, bus = g.bus, p_mw = g.p_mw, v_setpoint_pu = g.v_sp, slack_weight = g.slack_w) for g in dk.generators],
        loads = [PF.BalancedLoad(id = l.id, bus = l.bus, p_mw = l.p_mw, q_mvar = l.q_mvar, zip_z_p = 1.0, zip_p_p = 0.0, zip_z_q = 1.0, zip_p_q = 0.0) for l in dk.loads],
        shunts = [PF.BalancedShunt(id = s.id, bus = s.bus, b_mvar = s.b_mvar) for s in dk.shunts],
        branches = [PF.BalancedBranch(id = br.id, from_bus = br.from, to_bus = br.to, r_pu = br.r, x_pu = br.x, b_ch_pu = br.b, kind = br.kind) for br in dk.branches],
    )

    op = PF.run_balanced_power_flow(pf)
    if op isa AIMORA.SolverUnavailableResult
        println("Open-core mode: ", op.message)
        return
    end

    # Retain Area 1 + tie-line midpoint B8; reduce Area 2 (B3, B4, B9, B10, B11)
    retained = ["B1", "B2", "B5", "B6", "B7", "B8"]
    for m in (:ward, :extended_ward, :rei)
        res = NR.run_static_network_reduction(pf, op, retained; settings = NR.StaticReductionSettings(method = m))
        @printf("Static %-13s: %2d -> %2d buses, base |dV|=%.2e pu, passive=%s (min_eig=%.4f)\n",
                String(m), length(pf.buses), length(res.reduced_case.buses),
                res.validity.base_case_voltage_error_pu, string(res.validity.passive),
                res.validity.passivity_min_hermitian_eig)
    end

    # Dynamic slow-coherency reduction of Area 2 machines {G3, G4} -> 1 aggregated equivalent machine
    machines = [
        RMS.RMSSynchronousMachineSpec(
            id = g.id, generator_id = g.id, bus = g.bus, model = :two_axis,
            mva_base = g.mva, h_s = g.h_s, d_pu = 1.5,
            xd_pu = 1.8, xdp_pu = 0.30, xq_pu = 1.7, xqp_pu = 0.55,
            td0p_s = 8.0, tq0p_s = 0.4,
            exciter = RMS.RMSExciterSpec(kind = :ieee_st1a, ka = 50.0),
        ) for g in dk.generators
    ]
    rms_full = RMS.RMSDynamicsCase(revision = "ex-kundur-rms-full", power_flow_case = pf, machines = machines, t_stop_s = 2.0)
    dyn = NR.run_dynamic_coherency_reduction(
        rms_full, op, retained;
        settings = NR.DynamicReductionSettings(coherency_method = :slow_coherency, num_external_groups = 1),
    )
    op_red = PF.run_balanced_power_flow(dyn.reduced_pf_case)
    ss_full = SS.run_small_signal_analysis(rms_full, op)
    ss_red  = SS.run_small_signal_analysis(dyn.reduced_rms_case, op_red)
    ia_full = filter(m -> 0.35 <= m.frequency_hz <= 0.85, ss_full.modes)
    ia_red  = filter(m -> 0.35 <= m.frequency_hz <= 0.85, ss_red.modes)
    @printf("Dynamic Coherency   : %d -> %d machines, KE=%.1f -> %.1f MW*s (err=%.2e), base |dV|=%.2e pu\n",
            length(machines), length(dyn.reduced_rms_case.machines),
            dyn.full_total_kinetic_energy_mws, dyn.reduced_total_kinetic_energy_mws,
            dyn.kinetic_energy_error_mws, dyn.validity.base_case_voltage_error_pu)
    if !isempty(ia_full) && !isempty(ia_red)
        @printf("Inter-area mode     : full f=%.4f Hz (zeta=%.4f) vs reduced f=%.4f Hz (zeta=%.4f)\n",
                ia_full[1].frequency_hz, ia_full[1].damping_ratio,
                ia_red[1].frequency_hz, ia_red[1].damping_ratio)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
