# Public example: IEC 60287 / IEC 60949 Cable Sizing & IEEE C57.91 Transformer Thermal Aging

using AIMORA
using AIMORA.EquipmentSizingThermalStudy

function main()
    # 1. Multi-constraint 11 kV cable sizing (ampacity, voltage drop, short-circuit withstand, lifecycle TCO)
    catalogue = [
        CableCandidateSpec("Cu_95_XLPE"; area_mm2 = 95.0, material = :copper, insulation = :xlpe, r_dc_20_ohm_per_km = 0.193, x_ohm_per_km = 0.085, cost_per_km = 45000.0),
        CableCandidateSpec("Cu_185_XLPE"; area_mm2 = 185.0, material = :copper, insulation = :xlpe, r_dc_20_ohm_per_km = 0.0991, x_ohm_per_km = 0.080, cost_per_km = 78000.0),
        CableCandidateSpec("Cu_300_XLPE"; area_mm2 = 300.0, material = :copper, insulation = :xlpe, r_dc_20_ohm_per_km = 0.0601, x_ohm_per_km = 0.075, cost_per_km = 120000.0),
    ]
    c_case = CableSizingCase(;
        name = "industrial_11kv_feeder_sizing",
        voltage_ll_kv = 11.0,
        load_current_a = 300.0,
        power_factor = 0.90,
        length_km = 0.80,
        ambient_temp_c = 25.0,
        grouping_derating_factor = 0.85,
        max_voltage_drop_pct = 2.0,
        fault_current_ka = 16.0,
        fault_clearing_time_s = 0.50,
        max_parallel_runs = 2,
        catalogue = catalogue,
    )
    c_res = run_cable_sizing(c_case)
    if c_res isa AIMORA.SolverUnavailableResult
        println("Open-core mode: $(c_res.message) (capability=$(c_res.required_capability))")
        return c_res
    end
    validate_cable_sizing_result(c_res)
    println("Cable sizing status: $(c_res.status)")
    if c_res.selected_min_area !== nothing
        s = c_res.selected_min_area
        println("  Min-area feasible: $(s.parallel_runs)x $(s.candidate_id) (amp=$(round(s.derated_total_ampacity_a; digits=1)) A, dV=$(round(s.voltage_drop_pct; digits=2))%, SC=$(round(s.sc_withstand_ka; digits=2)) kA)")
    end
    if c_res.selected_min_lifecycle_cost !== nothing
        s = c_res.selected_min_lifecycle_cost
        println("  Min-TCO feasible:  $(s.parallel_runs)x $(s.candidate_id) (TCO=\$$(round(s.lifecycle_cost; digits=0)), loss=$(round(s.annual_loss_mwh; digits=1)) MWh/yr)")
    end

    # 2. IEEE C57.91 diurnal transformer sizing under 24-hour load & ambient cycle with harmonics
    load_24h = [14.0, 13.0, 12.5, 12.0, 12.5, 14.0, 17.0, 21.0, 24.0, 26.0, 27.5, 28.5,
                29.0, 29.5, 30.0, 29.0, 28.0, 27.0, 25.0, 22.0, 19.0, 17.0, 15.5, 14.5]
    amb_24h  = [22.0, 21.0, 20.5, 20.0, 20.0, 21.0, 23.0, 26.0, 29.0, 32.0, 34.0, 36.0,
                37.0, 38.0, 38.0, 37.0, 35.0, 33.0, 30.0, 28.0, 26.0, 25.0, 24.0, 23.0]
    s_case = TransformerSizingCase(;
        name = "substation_transformer_sizing",
        dt_hr = 1.0,
        load_mva_profile = load_24h,
        ambient_temp_c_profile = amb_24h,
        harmonic_k_factor = 4.0,
        max_equivalent_aging_factor = 1.0,
        candidates = [
            TransformerThermalSpec("TX_25MVA_ONAN"; rated_mva = 25.0, cooling_mode = :onan, capital_cost = 450000.0),
            TransformerThermalSpec("TX_31_5MVA_ONAF"; rated_mva = 31.5, cooling_mode = :onaf, capital_cost = 580000.0),
            TransformerThermalSpec("TX_40MVA_ONAF"; rated_mva = 40.0, cooling_mode = :onaf, capital_cost = 720000.0),
        ],
    )
    s_res = run_transformer_sizing(s_case)
    println("Transformer sizing status: $(s_res.status)")
    if s_res.selected_candidate !== nothing
        sel = s_res.selected_candidate
        println("  Selected: $(sel.candidate_id) (peak_HS=$(round(sel.peak_hot_spot_c; digits=1)) C, F_EQA=$(round(sel.equivalent_aging_factor_feqa; digits=4)), 24h LOL=$(round(sel.loss_of_life_pct; digits=5))%)")
    end
    return (c_res, s_res)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
