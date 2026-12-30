@testset "independent balanced AC power-flow references (REQ-PF-BALANCED-001)" begin
    ex = independent_two_bus_ac_lossless_exact(1.05, 1.00, 0.10, 2.5)
    @test ex.feasible
    @test ex.p_max_pu ≈ 10.5
    @test !independent_two_bus_ac_lossless_exact(1.05, 1.00, 0.10, 11.0).feasible

    ref = independent_balanced_ac_rectangular_reference(
        [
            IndependentBalancedBus(:slack, 1.05, 0.0, 0.0, 0.0, -Inf, Inf, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 1.0, 0.0, 0.0),
            IndependentBalancedBus(:pv,    1.00, 0.0, 0.0, 0.0, -10.0, 10.0, 2.5, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 1.0, 0.0, 0.0),
        ],
        [IndependentBalancedBranch(1, 2, 0.0, 0.10, 0.0, 1.0, 0.0, true)],
    )
    @test ref.converged
    @test ref.angle_rad[2] ≈ ex.angle2_rad atol = 1.0e-11
    @test ref.q_gen_pu[1] ≈ ex.q1_pu atol = 1.0e-10
    @test ref.q_gen_pu[2] ≈ ex.q2_gen_pu atol = 1.0e-10
    @test abs(ref.total_p_loss_pu) <= 1.0e-12
end
