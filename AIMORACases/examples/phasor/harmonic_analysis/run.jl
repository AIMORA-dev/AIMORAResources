using AIMORA

const HS = AIMORA.HarmonicStudy

function main()
    # Industrial 13.8 kV VFD plant: resonant capacitor bank -> IEEE 519 violation -> 5th-harmonic C-type filter mitigation
    buses = [HS.HarmonicBusSpec("PCC_13_8", 13.8), HS.HarmonicBusSpec("PLANT_13_8", 13.8)]
    srcs = [HS.HarmonicSourceSpec("GRID", "PCC_13_8"; r1_pu = 0.004, x1_pu = 0.04)]
    xfmrs = [HS.HarmonicTransformerSpec("T_MAIN", "PCC_13_8", "PLANT_13_8"; r1_pu = 0.006, x1_pu = 0.08, pec_r_pu = 0.15)]
    loads = [HS.HarmonicLoadSpec("LIN_LD", "PLANT_13_8"; p_pu = 0.30, q_pu = 0.10, model = :parallel_rl)]
    injs = [HS.HarmonicCurrentInjectorSpec("VFD_6P", "PLANT_13_8"; preset = :six_pulse_vfd, i1_mag_pu = 0.20)]

    # Base case with un-tuned 30 MVAr capacitor bank causing severe parallel resonance near h=5
    cap_base = [HS.HarmonicShuntCapacitorSpec("CAP_30", "PLANT_13_8"; q_pu = 0.30)]
    case_base = HS.HarmonicStudyCase(name = "plant_base", fundamental_hz = 60.0, base_mva = 100.0,
        buses = buses, sources = srcs, transformers = xfmrs, loads = loads, capacitors = cap_base, injectors = injs)

    res_base = HS.run_harmonic_analysis(case_base)
    if res_base isa AIMORA.SolverUnavailableResult
        println("Open-core mode: ", res_base.message)
        return res_base
    end

    # Replace plain capacitor with a 30 MVAr 5th-harmonic C-type damped filter (detuned 4% below h=5, zero fundamental loss)
    fdes = HS.design_passive_filter(
        id = "FILT_C5", bus_id = "PLANT_13_8", filter_type = :c_type,
        nominal_kv = 13.8, base_mva = 100.0, fundamental_hz = 60.0,
        q_mvar = 30.0, target_order = 5.0, detune_margin_frac = 0.04, quality_factor = 4.0,
    )
    case_filt = HS.HarmonicStudyCase(name = "plant_filtered", fundamental_hz = 60.0, base_mva = 100.0,
        buses = buses, sources = srcs, transformers = xfmrs, loads = loads, filters = [fdes.filter_spec], injectors = injs)
    res_filt = HS.run_harmonic_analysis(case_filt)

    println("Base (untuned cap): max THD_V=", round(res_base.max_thd_v_pct; digits = 2), "% (IEEE 519 compliant=", res_base.all_ieee519_compliant, ")")
    println("With 5th C-type filter: max THD_V=", round(res_filt.max_thd_v_pct; digits = 2), "% (IEEE 519 compliant=", res_filt.all_ieee519_compliant,
            ", fund_loss=", round(fdes.fundamental_loss_mw; digits = 6), " MW)")
    return (base = res_base, filtered = res_filt, design = fdes)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
