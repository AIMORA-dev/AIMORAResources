using AIMORA

const IEC = AIMORA.IECShortCircuitStudy
const PC = AIMORA.ProtectionCoordinationStudy
const AF = AIMORA.ArcFlashScreeningStudy

function main()
    # End-to-end 20/0.4 kV industrial plant: IEC 60909 -> Protection Coordination -> AC & DC Arc-Flash Screening
    sc_case = IEC.IECShortCircuitCase(
        name = "industrial_arc_flash_plant",
        frequency_hz = 50.0,
        buses = [IEC.IECBusSpec("MV_20", 20.0), IEC.IECBusSpec("LV_04", 0.4)],
        external_grids = [IEC.IECExternalGridSpec("GRID", "MV_20"; sk_max_mva = 300.0, sk_min_mva = 180.0, r_over_x = 0.1)],
        transformers_2w = [IEC.IECTransformer2WSpec("T1", "MV_20", "LV_04"; sn_mva = 1.25, uhv_kv = 20.0, ulv_kv = 0.4, ukr_pct = 6.0, urr_pct = 1.0, vector_group = :Dyn)],
    )
    fd_max = IEC.run_iec_short_circuit(sc_case, IEC.IECShortCircuitSettings(regime = :max_fault, fault_types = [:three_phase]))
    if fd_max isa AIMORA.SolverUnavailableResult
        println("Open-core mode: ", fd_max.message)
        return fd_max
    end
    fd_min = IEC.run_iec_short_circuit(sc_case, IEC.IECShortCircuitSettings(regime = :min_fault, fault_types = [:three_phase]))
    envs, fd_hash = PC.extract_fault_envelopes(fd_max, fd_min; fault_type = :three_phase)

    r_mv = PC.OvercurrentRelaySpec(id = "R_MV", bus_id = "MV_20", curve_family = :iec_very_inverse, pickup_ka = 0.3, tms = 0.15, breaker_time_s = 0.06)
    cb_lv = PC.MCCBSpec(id = "CB_LV", bus_id = "LV_04", frame_ka = 2.0, long_time_pickup_ka = 1.6, long_time_delay_6x_s = 8.0, short_time_pickup_ka = 8.0, short_time_delay_s = 0.12, inst_pickup_ka = 22.0)
    pc_res = PC.run_protection_coordination(PC.ProtectionCoordinationCase(
        name = "plant_prot", devices = [r_mv, cb_lv], fault_envelopes = envs, source_fault_duty_hash = fd_hash,
    ))

    ac_specs, fhash, phash = AF.build_ac_arc_flash_buses(
        fd_max, pc_res;
        device_lookup = Dict{String, PC.AbstractProtectionDeviceSpec}("R_MV" => r_mv, "CB_LV" => cb_lv),
    )
    dc_bess = AF.DCArcFlashBusSpec(
        bus_id = "BESS_800V_DC", nominal_v_dc = 800.0, bolted_fault_ka = 20.0,
        conductor_gap_mm = 25.0, working_distance_mm = 455.0, clearing_time_s = 0.04,
        method = :dc_stokes_oppenlander,
    )
    af_res = AF.run_arc_flash_screening(AF.ArcFlashScreeningCase(
        name = "plant_arc_flash", ac_buses = ac_specs, dc_buses = [dc_bess],
        source_fault_duty_hash = fhash, source_protection_hash = phash,
    ))
    for b in af_res.bus_results
        println("Bus ", b.bus_id, " [", b.method_used, "]: E=", round(b.incident_energy_cal_cm2; digits = 2),
                " cal/cm^2, AFB=", round(b.arc_flash_boundary_m; digits = 2), " m, gov=", b.governing_scenario,
                " (", b.advisory_energy_band, ")")
    end
    println("Notice: ", af_res.non_certification_notice)
    return af_res
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
