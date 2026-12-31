using AIMORA

const IEC = AIMORA.IECShortCircuitStudy
const PC = AIMORA.ProtectionCoordinationStudy

function main()
    # Coupled 20/0.4 kV industrial substation: IEC 60909 FaultDutyResult -> Static Protection Coordination
    buses = [
        IEC.IECBusSpec("HV_20", 20.0),
        IEC.IECBusSpec("MV_FDR", 20.0),
        IEC.IECBusSpec("LV_04", 0.4),
    ]
    grids = [IEC.IECExternalGridSpec("GRID", "HV_20"; sk_max_mva = 350.0, sk_min_mva = 180.0, r_over_x = 0.1)]
    lines = [IEC.IECLineSpec("CBL_20", "HV_20", "MV_FDR"; r1_ohm = 0.32, x1_ohm = 0.28, r0_ohm = 0.96, x0_ohm = 0.84)]
    xfmrs = [IEC.IECTransformer2WSpec("T_1MVA", "MV_FDR", "LV_04"; sn_mva = 1.0, uhv_kv = 20.0, ulv_kv = 0.4, ukr_pct = 6.0, urr_pct = 1.1, vector_group = :Dyn)]
    sc_case = IEC.IECShortCircuitCase(name = "industrial_20_04kv", frequency_hz = 50.0, buses = buses, external_grids = grids, lines = lines, transformers_2w = xfmrs)

    res_max = IEC.run_iec_short_circuit(sc_case, IEC.IECShortCircuitSettings(regime = :max_fault, fault_types = [:three_phase]))
    if res_max isa AIMORA.SolverUnavailableResult
        println("Open-core mode: ", res_max.message)
        return res_max
    end
    res_min = IEC.run_iec_short_circuit(sc_case, IEC.IECShortCircuitSettings(regime = :min_fault, fault_types = [:three_phase]))
    envelopes, fd_hash = PC.extract_fault_envelopes(res_max, res_min; fault_type = :three_phase)

    r_fdr = PC.OvercurrentRelaySpec(id = "R_FDR", bus_id = "MV_FDR", curve_family = :iec_very_inverse, pickup_ka = 0.15, tms = 0.10, breaker_time_s = 0.05)
    r_inc = PC.OvercurrentRelaySpec(id = "R_INC", bus_id = "HV_20", curve_family = :iec_very_inverse, pickup_ka = 0.25, tms = 0.95, breaker_time_s = 0.06)
    mccb_lv = PC.MCCBSpec(id = "CB_LV", bus_id = "LV_04", frame_ka = 1.6, long_time_pickup_ka = 1.4, long_time_delay_6x_s = 8.0, short_time_pickup_ka = 6.0, short_time_delay_s = 0.08, inst_pickup_ka = 14.0)

    pc_case = PC.ProtectionCoordinationCase(
        name = "industrial_20_04kv_tcc",
        devices = [r_fdr, r_inc, mccb_lv],
        fault_envelopes = envelopes,
        pairs = [PC.CoordinationPairSpec(primary_id = "R_FDR", backup_id = "R_INC", fault_bus_id = "MV_FDR", cti_s = 0.25)],
        damage_specs = [
            PC.CableDamageSpec(id = "CBL_20", bus_id = "MV_FDR", protecting_device_id = "R_FDR", area_mm2 = 150.0, material = :copper_xlpe),
            PC.TransformerDamageSpec(id = "T_1MVA", bus_id = "MV_FDR", protecting_device_id = "R_FDR", rated_mva = 1.0, rated_kv_ll = 20.0, z_pu = 0.06, category = 2, delta_wye_slg_factor = 1.0 / sqrt(3.0)),
        ],
        source_fault_duty_hash = fd_hash,
    )

    pc_res = PC.run_protection_coordination(pc_case)
    pchk = pc_res.pair_checks[1]
    println("Protection coordination status=", pc_res.status,
            " pair R_FDR->R_INC min_margin=", round(pchk.min_margin_s; digits = 4), " s",
            " (required CTI=", pchk.required_cti_s, " s, coordinated=", pchk.coordinated, ")",
            " all_damage_protected=", pc_res.all_damage_protected)
    return pc_res
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
