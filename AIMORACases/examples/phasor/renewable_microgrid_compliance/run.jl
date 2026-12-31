# Public example: PV Source Physics, 1-RC BESS Plant, Microgrid Transition & IEEE 1547-2018 Screening

using AIMORA
using AIMORA.RenewableMicrogridComplianceStudy

function main()
    pv = PVArrayEvalCase(;
        name = "partially_shaded_pv_array",
        module_spec = PVModuleSpec("M60_2D"; i_02_stc_a = 1e-6, n_modules_series = 10, n_strings_parallel = 2, inverter_ac_limit_w = 5000.0),
        irradiance_w_per_m2 = 1000.0, cell_temp_c = 45.0,
        shaded_modules_in_series = 2, shaded_irradiance_w_per_m2 = 200.0,
    )
    r_pv = run_pv_source_eval(pv)
    if r_pv isa AIMORA.SolverUnavailableResult
        println("Open-core mode: $(r_pv.message) (capability=$(r_pv.required_capability))")
        return r_pv
    end
    println("PV Array (2/10 shaded): V_mpp=$(round(r_pv.v_mpp_v; digits=1)) V, P_dc=$(round(r_pv.p_mpp_dc_w; digits=1)) W, P_ac=$(round(r_pv.p_ac_w; digits=1)) W, bypass=$(r_pv.bypass_active)")

    bess = BESSCycleCase(;
        name = "peak_shave_bess",
        bess = BESSPlantSpec("BESS_1MW"),
        dt_s = 60.0, p_cmd_w_profile = vcat(fill(600e3, 45), fill(-400e3, 30)), soc_init = 0.65,
    )
    r_bess = run_bess_plant_cycle(bess)
    println("BESS 75-min cycle: SoC $(round(bess.soc_init; digits=2)) -> $(round(r_bess.soc[end]; digits=3)), peak_T=$(round(r_bess.peak_temp_c; digits=2)) C, SOH=$(round(r_bess.soh_end; digits=6))")

    mg = MicrogridTransitionCase(;
        name = "campus_microgrid",
        gfm_units = [
            MicrogridGFMSpec("GFM_BESS1"; p_rated_mw = 2.0, p_set_mw = 0.8, m_p_droop = 0.04),
            MicrogridGFMSpec("GFM_BESS2"; p_rated_mw = 1.0, p_set_mw = 0.4, m_p_droop = 0.04),
        ],
        gfl_units = [MicrogridGFLSpec("GFL_PV"; p_output_mw = 0.6)],
        p_load_critical_mw = 2.2, p_load_sheddable_mw = 0.4,
        t_island_s = 0.5, t_resync_cmd_s = 4.0, t_end_s = 6.0,
    )
    r_mg = run_microgrid_transition(mg)
    println("Microgrid transition: f_nadir=$(round(r_mg.f_nadir_hz; digits=3)) Hz, max_RoCoF=$(round(r_mg.max_rocof_hz_per_s; digits=2)) Hz/s, resync=$(r_mg.resync_succeeded) at t=$(round(r_mg.resync_time_s; digits=2)) s")
    return (r_pv, r_bess, r_mg)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
