@testset "Independent regional inertia estimation reference" begin
    t = collect(0.0:0.02:10.0)
    ana = analytical_step_swing_response(t; nominal_frequency_hz = 60.0, base_mva = 1000.0, h_s = 5.0, damping_pu = 1.0, delta_p_mw = -100.0, t_event_s = 2.0)
    @test ana.exact_initial_rocof_hz_s ≈ -0.6 atol = 1.0e-12
    @test ana.frequency_hz[1] == 60.0
    @test ana.frequency_hz[end] < 60.0

    # RK4 truth simulator must match analytical step swing closely
    rk4 = simulate_regional_frequency_truth(
        duration_s = 10.0,
        dt_s = 0.02,
        nominal_frequency_hz = 60.0,
        base_mva = 1000.0,
        h_sync_s = 5.0,
        damping_pu = 1.0,
        step_mw = -100.0,
        event_time_s = 2.0,
        n_pmus = 3,
    )
    @test maximum(abs.(rk4.f_coi_true_hz .- ana.frequency_hz)) < 1.0e-6
    @test rk4.kinetic_energy_sync_mws ≈ 5000.0
    # Weighted COI across multi-PMU streams must cancel zero-sum local oscillations
    w_sum = sum(rk4.pmu_weights)
    coi_check = sum(rk4.pmu_weights[i] .* rk4.pmu_frequencies_hz[i] for i in eachindex(rk4.pmu_weights)) ./ w_sum
    @test maximum(abs.(coi_check .- rk4.f_coi_true_hz)) < 1.0e-12

    # Instantaneous BESS virtual inertia increases apparent inertia by K_d * f0 / (2 * S_base)
    rk4_bess = simulate_regional_frequency_truth(
        duration_s = 8.0,
        dt_s = 0.02,
        nominal_frequency_hz = 60.0,
        base_mva = 1000.0,
        h_sync_s = 4.0,
        damping_pu = 1.0,
        step_mw = -80.0,
        event_time_s = 2.0,
        bess_rated_mw = 200.0,
        bess_virtual_inertia_mws_per_hz = 50.0,
        bess_time_constant_s = 0.0,
    )
    @test rk4_bess.h_vi_equiv_s ≈ 1.5 atol = 1.0e-12
    @test rk4_bess.h_apparent_true_s ≈ 5.5 atol = 1.0e-12
end
