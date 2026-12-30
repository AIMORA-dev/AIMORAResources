@testset "independent TR-BDF2 phasor DAE reference" begin
    # 1. Manufactured nonlinear index-1 DAE convergence order check
    alpha, omega, c, d = 0.8, 3.0, 0.35, -0.25
    M = [1.0 0.0; 0.0 1.0]
    function eval_fg(x, y, _t)
        g1 = y[1] - x[1] - c * x[1]^2 - d * x[2]
        f1 = -alpha * x[1] - omega * x[2] + g1
        f2 = omega * x[1] - alpha * x[2]
        return ([f1, f2], [g1])
    end

    errs = Float64[]
    for dt in (0.04, 0.02, 0.01)
        tr = independent_trbdf2_dae(M, eval_fg, [1.0, 0.0], [0.0]; t_start_s = 0.0, t_stop_s = 1.0, dt_s = dt)
        ex = independent_manufactured_dae_exact(1.0; alpha = alpha, omega = omega, c = c, d = d)
        err = max(maximum(abs.(tr.x[:, end] .- ex.x)), abs(tr.y[1, end] - ex.y[1]))
        push!(errs, err)
        @test tr.max_algebraic_residual < 1.0e-11
    end
    @test errs[1] / errs[2] > 3.7
    @test errs[2] / errs[3] > 3.8

    # 2. Independent SMIB fault/clear reference trajectory & eigenvalues
    smib = independent_smib_trbdf2_reference(t_stop_s = 0.6, dt_s = 1.0e-3)
    @test smib.trajectory.max_algebraic_residual < 1.0e-11
    @test all(ev -> real(ev) < 0.0, smib.pre_fault_eigenvalues)
    @test abs(smib.trajectory.time_s[end] - 0.6) < 1.0e-12
    @test maximum(smib.trajectory.x[1, :]) > smib.delta0_rad
end
