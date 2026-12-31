using AIMORA
using AIMORAReferenceModels

const PF = AIMORA.BalancedPowerFlow
const QS = AIMORA.QSTSStudy

function build_ieee14_qsts_case()
    d14 = ieee14_voltage_stability_benchmark_data()
    buses = [PF.BalancedBus(id = b.id, nominal_kv = b.kv, bus_type = b.type, v_init_pu = b.v0) for b in d14.buses]
    gens  = [PF.BalancedGenerator(id = g.id, bus = g.bus, p_mw = g.p_mw, v_setpoint_pu = g.v_sp, q_min_mvar = g.q_min, q_max_mvar = g.q_max, slack_weight = g.slack_w) for g in d14.generators]
    loads = [PF.BalancedLoad(id = l.id, bus = l.bus, p_mw = l.p_mw, q_mvar = l.q_mvar) for l in d14.loads]
    shunts = [PF.BalancedShunt(id = s.id, bus = s.bus, g_mw = s.g_mw, b_mvar = s.b_mvar) for s in d14.shunts]
    branches = [PF.BalancedBranch(
        id = br.id, from_bus = br.from, to_bus = br.to,
        r_pu = br.r, x_pu = br.x, b_ch_pu = br.b,
        tap_ratio = br.tap,
    ) for br in d14.branches]
    pf_case = PF.BalancedPowerFlowCase(
        revision = "ieee14-qsts-24h-base", base_mva = d14.base_mva,
        buses = buses, generators = gens, loads = loads, shunts = shunts, branches = branches,
    )

    times_s = collect(0.0:900.0:(95.0 * 900.0))  # 96 x 15-minute intervals = 24 hours
    prof = diurnal_qsts_profiles(times_s)

    return QS.QSTSCase(
        revision = "ieee14-qsts-24h-v1",
        base_case = pf_case,
        times_s = times_s,
        profiles = [
            QS.QSTSProfile(id = "diurnal_load", target_kind = :load, target_id = "*", values_p = prof.load_p, values_q = prof.load_q),
            QS.QSTSProfile(id = "clear_sky_irr", target_kind = :irradiance_w_m2, values_p = prof.irradiance_w_m2),
            QS.QSTSProfile(id = "ambient_temp", target_kind = :temperature_c, values_p = prof.temperature_c),
            QS.QSTSProfile(id = "tou_tariff", target_kind = :tariff_per_mwh, values_p = prof.tariff_per_mwh),
        ],
        regulators = [
            QS.QSTSRegulatorSpec(id = "OLTC_4_9", branch_id = "T4_9", controlled_bus_id = "B9", v_target_pu = 1.03, deadband_pu = 0.015, initial_tap = 0.969, delay_s = 900.0),
        ],
        capacitors = [
            QS.QSTSCapacitorSpec(id = "CAP_14", bus_id = "B14", q_per_step_mvar = 5.0, max_steps = 2, v_on_pu = 1.00, v_off_pu = 1.05, delay_s = 900.0),
        ],
        storages = [
            QS.QSTSStorageSpec(
                id = "BESS_9", bus_id = "B9", p_max_mw = 15.0, e_max_mwh = 45.0,
                soc_init = 0.5, soc_min = 0.1, soc_max = 0.9, eta_charge = 0.94, eta_discharge = 0.95,
                control_mode = :tariff_arbitrage, tariff_charge_below = 40.0, tariff_discharge_above = 120.0,
            ),
        ],
        ders = [
            QS.QSTSDERSpec(
                id = "PV_14", bus_id = "B14", kind = :pv, p_rated_mw = 25.0, s_rated_mva = 27.5,
                irradiance_profile_id = "clear_sky_irr", temperature_profile_id = "ambient_temp",
                volt_var_enabled = true, volt_watt_enabled = true,
            ),
        ],
        tariff_profile_id = "tou_tariff",
    )
end

function main()
    qcase = build_ieee14_qsts_case()
    res = QS.run_qsts(qcase)
    if res isa AIMORA.SolverUnavailableResult
        println("Open-core mode verified: run_qsts returned SolverUnavailableResult (required capability = :$(res.required_capability))")
        return 0
    end
    println("IEEE 14-Bus 24h QSTS (96 steps): status=$(res.status), total_pf_iters=$(res.total_pf_iterations)")
    println("  Energy served: $(round(res.total_energy_served_mwh; digits=2)) MWh | Losses: $(round(res.total_losses_mwh; digits=2)) MWh | PV energy: $(round(res.total_der_energy_mwh; digits=2)) MWh")
    println("  Tariff cost: \$$(round(res.total_tariff_cost; digits=2)) | V range: [$(round(res.min_voltage_pu; digits=4)), $(round(res.max_voltage_pu; digits=4))] pu")
    println("  OLTC ops: $(res.regulator_total_ops[1]) | Cap ops: $(res.capacitor_total_ops[1]) | BESS balance err: $(res.storage_energy_balance_error_mwh[1]) MWh | Escalations: $(length(res.escalation_triggers))")

    # Mid-day checkpoint restart
    r_half = QS.run_qsts(qcase; stop_step = 48)
    r_tail = QS.run_qsts(qcase; checkpoint = r_half.final_checkpoint)
    max_ckpt_err = maximum(abs, r_tail.bus_voltage_pu .- res.bus_voltage_pu[:, 49:96])
    println("  Mid-day checkpoint/restart max |dV|: $(max_ckpt_err) pu")

    # 3-scenario uncertainty envelope
    env = QS.run_qsts_uncertainty_envelope(qcase, [
        QS.QSTSUncertaintyScenario(id = "low_load_high_pv",  load_multiplier = 0.85, der_multiplier = 1.15),
        QS.QSTSUncertaintyScenario(id = "nominal",           load_multiplier = 1.00, der_multiplier = 1.00),
        QS.QSTSUncertaintyScenario(id = "high_load_low_pv",  load_multiplier = 1.15, der_multiplier = 0.70),
    ])
    println("  Uncertainty losses p10/p50/p90: $(round(env.losses_mwh_p10; digits=2)) / $(round(env.losses_mwh_p50; digits=2)) / $(round(env.losses_mwh_p90; digits=2)) MWh")
    return 0
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
