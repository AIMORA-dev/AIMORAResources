@testset "independent DC and linearized power-flow references (REQ-PF-DC-001)" begin
    # 1. AC linearized 3-bus triangle with phase shifter
    ref_ac = independent_ac_linearized_reference(
        [true, false, false],
        [0.0, 0.5, -1.2],
        [0.0, 0.0, 0.0],
        [0.0, 0.0, 0.0],
        [
            IndependentACLinearizedBranch(1, 2, 0.10, 1.0, 0.0, true),
            IndependentACLinearizedBranch(2, 3, 0.20, 1.05, deg2rad(2.5), true),
            IndependentACLinearizedBranch(1, 3, 0.25, 1.0, 0.0, true),
        ],
    )
    @test ref_ac.max_mismatch_pu <= 1.0e-13
    @test ref_ac.p_slack_adj_pu[1] ≈ 0.7 atol = 1.0e-13
    @test sum(ref_ac.p_net_pu) ≈ 0.0 atol = 1.0e-13

    # 2. Exact 2-bus physical DC quadratic + nose-point infeasibility
    exact_ok = independent_two_bus_dc_exact(400.0, 0.5, 20_000.0)
    @test exact_ok.feasible
    @test exact_ok.p_max_w ≈ 80_000.0
    @test exact_ok.v_load_v * exact_ok.current_a ≈ 20_000.0 atol = 1.0e-10
    @test exact_ok.p_source_w - exact_ok.p_loss_w ≈ 20_000.0 atol = 1.0e-10

    exact_bad = independent_two_bus_dc_exact(400.0, 0.5, 85_000.0)
    @test !exact_bad.feasible

    # 3. Independent dense power-balance physical DC matches closed-form exact
    ref_dc = independent_physical_dc_reference(
        [
            IndependentPhysicalDCBus(400.0, :slack, 400.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, -Inf, Inf),
            IndependentPhysicalDCBus(400.0, :power, 400.0, 0.0, 20_000.0, 0.0, 0.0, 1.0, 0.0, 0.0, -Inf, Inf),
        ],
        [IndependentPhysicalDCBranch(1, 2, 0.5, 1.0, true)],
    )
    @test ref_dc.converged
    @test ref_dc.voltage_v[2] ≈ exact_ok.v_load_v rtol = 1.0e-12
    @test ref_dc.branch_p_loss_w[1] ≈ exact_ok.p_loss_w rtol = 1.0e-12
    @test abs(ref_dc.energy_balance_residual_w) <= 1.0e-10

    # 4. Outer-loop exhaustion immediately after a droop mode change MUST refuse convergence
    droop_buses = [
        IndependentPhysicalDCBus(800.0, :droop, 800.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.001, 0.0, 60_000.0),
        IndependentPhysicalDCBus(800.0, :droop, 800.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.001, 0.0, 5_000.0), # clamps on outer iter 1
        IndependentPhysicalDCBus(800.0, :power, 800.0, 0.0, 20_000.0, 0.0, 0.0, 1.0, 0.0, 0.0, -Inf, Inf),
    ]
    droop_branches = [
        IndependentPhysicalDCBranch(1, 3, 0.2, 1.0, true),
        IndependentPhysicalDCBranch(2, 3, 0.2, 1.0, true),
    ]
    ref_exhausted = independent_physical_dc_reference(droop_buses, droop_branches; max_outer_iter = 1)
    @test !ref_exhausted.converged
    ref_stabilized = independent_physical_dc_reference(droop_buses, droop_branches; max_outer_iter = 5)
    @test ref_stabilized.converged
    @test ref_stabilized.p_gen_w[2] ≈ 5_000.0 atol = 1.0e-8
    @test abs(ref_stabilized.energy_balance_residual_w) <= 1.0e-9
end
