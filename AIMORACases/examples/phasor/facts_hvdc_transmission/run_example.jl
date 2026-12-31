using AIMORA
using Printf

if !AIMORA.solver_available() && Base.find_package("AIMORASolvers") !== nothing
    @eval using AIMORASolvers
    @eval AIMORA.activate_solver!(AIMORASolvers.production_backend())
end

const PF  = AIMORA.BalancedPowerFlow
const RMS = AIMORA.RMSDynamics

function main()
    pf_case = PF.BalancedPowerFlowCase(
        revision = "example-facts-hvdc-3bus-v1",
        base_mva = 100.0,
        frequency_hz = 60.0,
        buses = [
            PF.BalancedBus(id = "B1", nominal_kv = 230.0, bus_type = :slack, v_init_pu = 1.02),
            PF.BalancedBus(id = "B2", nominal_kv = 230.0, bus_type = :pv, v_init_pu = 1.01),
            PF.BalancedBus(id = "B3", nominal_kv = 230.0, bus_type = :pq, v_init_pu = 0.99),
        ],
        generators = [
            PF.BalancedGenerator(id = "SG1", bus = "B1", p_mw = 120.0, v_setpoint_pu = 1.02, slack_weight = 1.0),
            PF.BalancedGenerator(id = "SG2", bus = "B2", p_mw = 80.0, v_setpoint_pu = 1.01),
        ],
        loads = [
            PF.BalancedLoad(id = "L3", bus = "B3", p_mw = 195.0, q_mvar = 40.0),
        ],
        branches = [
            PF.BalancedBranch(id = "L13", from_bus = "B1", to_bus = "B3", r_pu = 0.01, x_pu = 0.12, b_ch_pu = 0.02),
            PF.BalancedBranch(id = "L23", from_bus = "B2", to_bus = "B3", r_pu = 0.01, x_pu = 0.12, b_ch_pu = 0.02),
            PF.BalancedBranch(id = "L12", from_bus = "B1", to_bus = "B2", r_pu = 0.015, x_pu = 0.15, b_ch_pu = 0.02),
        ],
    )

    op = PF.run_balanced_power_flow(pf_case)
    if op isa AIMORA.SolverUnavailableResult
        println("Open-core mode: ", op.message)
        return
    end

    m1 = RMS.RMSSynchronousMachineSpec(id = "SG1", generator_id = "SG1", bus = "B1", model = :two_axis, mva_base = 200.0, h_s = 5.0, exciter = RMS.RMSExciterSpec(kind = :ieee_st1a, ka = 40.0), governor = RMS.RMSGovernorSpec(kind = :tgov1))
    m2 = RMS.RMSSynchronousMachineSpec(id = "SG2", generator_id = "SG2", bus = "B2", model = :two_axis, mva_base = 150.0, h_s = 4.0, exciter = RMS.RMSExciterSpec(kind = :ieee_st1a, ka = 40.0), governor = RMS.RMSGovernorSpec(kind = :tgov1))

    # 1. Compare SVC vs STATCOM voltage support during heavy reactive load step at B3
    ev_q = [RMS.RMSEventSpec(id = "q_step_b3", time_s = 0.10, kind = :load_step, target_id = "B3", delta_q_mvar = 80.0)]
    for (lbl, devs) in (
        ("No shunt FACTS", RMS.RMSFACTSHVDCSpec[]),
        ("SVC (100 MVA)",  [RMS.RMSFACTSHVDCSpec(id = "SVC1", family = :svc, bus_from = "B3", mva_base = 100.0, b_max_pu = 0.8)]),
        ("STATCOM (100 MVA)", [RMS.RMSFACTSHVDCSpec(id = "STAT1", family = :statcom, bus_from = "B3", mva_base = 100.0, i_max_pu = 0.8)]),
    )
        r = RMS.run_rms_dynamics(RMS.RMSDynamicsCase(revision = "ex-$(lbl)", power_flow_case = pf_case, machines = [m1, m2], facts_devices = devs, events = ev_q, t_stop_s = 1.0), op)
        q_end = isempty(devs) ? 0.0 : r.facts_q_from_mvar[1, end]
        @printf("%-18s V3_end=%.4f pu  Q_facts_end=%6.2f MVAr\n", lbl, r.bus_voltage_pu[3, end], q_end)
    end

    # 2. VSC-HVDC & MMC-HVDC power setpoint step (+25 MW) and blocking test
    for fam in (:vsc_hvdc, :mmc_hvdc)
        fc = RMS.RMSFACTSHVDCSpec(id = "HVDC1", family = fam, bus_from = "B1", bus_to = "B3", mva_base = 100.0, p_ref_mw = 50.0, q_ref_from_mvar = 5.0, q_ref_to_mvar = 10.0)
        evs = [
            RMS.RMSEventSpec(id = "p_step", time_s = 0.10, kind = :facts_setpoint_step, target_id = "HVDC1", delta_setpoint = 25.0),
            RMS.RMSEventSpec(id = "blk", time_s = 0.60, kind = :facts_block, target_id = "HVDC1"),
        ]
        r = RMS.run_rms_dynamics(RMS.RMSDynamicsCase(revision = "ex-$(fam)", power_flow_case = pf_case, machines = [m1, m2], facts_devices = [fc], events = evs, t_stop_s = 1.0), op)
        idx_pre_blk = findlast(t -> t < 0.59, r.time_s)
        @printf("%-10s P_from: %.1f -> %.1f -> %.1f MW  P_to(pre-blk)=%.2f MW  V_dc(pre-blk)=%.4f pu  blocked_end=%s\n",
                String(fam), r.facts_p_from_mw[1, 1], r.facts_p_from_mw[1, idx_pre_blk], r.facts_p_from_mw[1, end],
                r.facts_p_to_mw[1, idx_pre_blk], r.facts_v_dc_pu[1, idx_pre_blk], string(r.facts_blocked[1, end]))
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
