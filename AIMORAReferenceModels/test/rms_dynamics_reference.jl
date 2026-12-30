@testset "independent Kron-reduced RMS reference and benchmark datasets" begin
    d9 = ieee9_wscc_benchmark_data()
    @test length(d9.buses) == 9
    @test length(d9.generators) == 3
    @test length(d9.branches) == 9

    dk = kundur_two_area_benchmark_data()
    @test length(dk.buses) == 11
    @test length(dk.generators) == 4
    @test length(dk.branches) == 12

    d39 = ieee39_new_england_benchmark_data()
    @test length(d39.buses) == 39
    @test length(d39.generators) == 10
    @test length(d39.branches) == 46

    # Simple 2-bus SMIB check on Kron reference: flat run stays at exact equilibrium
    y_line = inv(ComplexF64(0.0, 0.2))
    y_load = ComplexF64(0.8, 0.0) # 0.8 pu constant-impedance load at V=1.0
    Y = ComplexF64[y_line -y_line; -y_line (y_line + y_load)]
    v2 = ComplexF64(1.0, 0.0)
    i1 = y_load * v2
    v1 = v2 + i1 / y_line
    s1 = v1 * conj(i1)
    ref_flat = independent_kron_classical_rms_reference(
        ybus_pre = Y,
        ybus_fault = Y,
        ybus_post = Y,
        gen_buses = [1],
        v_bus_cplx = [v1, v2],
        p_gen_sys_pu = [real(s1)],
        q_gen_sys_pu = [imag(s1)],
        h_sys_s = [5.0],
        d_sys_pu = [2.0],
        xdp_sys_pu = [0.2],
        t_fault_s = 0.1,
        t_clear_s = 0.2,
        t_stop_s = 0.5,
        dt_s = 1.0e-3,
    )
    @test maximum(abs.(ref_flat.omega_pu .- 1.0)) < 1.0e-12
    @test maximum(abs.(ref_flat.delta_rad .- ref_flat.delta0_rad[1])) < 1.0e-12
end
