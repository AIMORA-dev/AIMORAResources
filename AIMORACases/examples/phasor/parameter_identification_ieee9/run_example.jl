using AIMORA
using AIMORAReferenceModels
using Printf

if !AIMORA.solver_available() && Base.find_package("AIMORASolvers") !== nothing
    @eval using AIMORASolvers
    @eval AIMORA.activate_solver!(AIMORASolvers.production_backend())
end

const PF  = AIMORA.BalancedPowerFlow
const RMS = AIMORA.RMSDynamics
const PI  = AIMORA.ParameterIdentificationStudy

function _run_g2_case(pf, op, d9, h2::Float64, d2::Float64, fault_bus::String, t_clear::Float64, t_grid::Vector{Float64})
    machs = [
        RMS.RMSSynchronousMachineSpec(
            id = g.id, generator_id = g.id, bus = g.bus, model = :classical,
            mva_base = g.mva,
            h_s = (g.id == "G2" ? h2 : g.h_s),
            d_pu = (g.id == "G2" ? d2 : 2.0),
            xdp_pu = g.xdp,
        ) for g in d9.generators
    ]
    evs = [
        RMS.RMSEventSpec(id = "flt", time_s = 0.05, kind = :bus_fault, target_id = fault_bus, r_fault_pu = 0.05),
        RMS.RMSEventSpec(id = "clr", time_s = t_clear, kind = :clear_fault, target_id = fault_bus),
    ]
    rc = RMS.RMSDynamicsCase(revision = "ex-pi-9-$(fault_bus)", power_flow_case = pf, machines = machs, events = evs, t_stop_s = t_grid[end])
    res = RMS.run_rms_dynamics(rc, op)
    ig2 = findfirst(==("G2"), res.machine_ids)
    # Linearly interpolate onto uniform PMU observation grid t_grid
    nt = length(t_grid)
    out = zeros(Float64, 2, nt)
    ts = res.time_s
    idx = 1
    for k in 1:nt
        tk = t_grid[k]
        while idx < length(ts) - 1 && ts[idx + 1] < tk
            idx += 1
        end
        denom = max(ts[idx + 1] - ts[idx], 1.0e-12)
        w = clamp((tk - ts[idx]) / denom, 0.0, 1.0)
        out[1, k] = (1.0 - w) * res.machine_omega_pu[ig2, idx] + w * res.machine_omega_pu[ig2, idx + 1]
        out[2, k] = (1.0 - w) * res.machine_pe_mw[ig2, idx]    + w * res.machine_pe_mw[ig2, idx + 1]
    end
    return out
end

function main()
    d9 = ieee9_wscc_benchmark_data()
    pf = PF.BalancedPowerFlowCase(
        revision = "ex-pi-ieee9-pf", base_mva = d9.base_mva, frequency_hz = d9.frequency_hz,
        buses = [PF.BalancedBus(id = b.id, nominal_kv = b.kv, bus_type = b.type, v_init_pu = b.v0) for b in d9.buses],
        generators = [PF.BalancedGenerator(id = g.id, bus = g.bus, p_mw = g.p_mw, v_setpoint_pu = g.v_sp, slack_weight = g.slack_w) for g in d9.generators],
        loads = [PF.BalancedLoad(id = l.id, bus = l.bus, p_mw = l.p_mw, q_mvar = l.q_mvar) for l in d9.loads],
        branches = [PF.BalancedBranch(id = br.id, from_bus = br.from, to_bus = br.to, r_pu = br.r, x_pu = br.x, b_ch_pu = br.b, kind = br.kind) for br in d9.branches],
    )
    op = PF.run_balanced_power_flow(pf)
    if op isa AIMORA.SolverUnavailableResult
        println("Open-core mode: ", op.message)
        return
    end

    t_grid = collect(0.0:0.02:1.2)
    h_true = 6.4; d_true = 2.5
    sig = [2.0e-4, 0.4]

    # Two training disturbances (B7, B5) and one held-out disturbance (B9)
    specs = [("ev_B7", "B7", 0.11, false, 11), ("ev_B5", "B5", 0.13, false, 23), ("ev_B9_heldout", "B9", 0.12, true, 37)]
    obs_list = PI.EventObservation[]
    for (eid, fbus, tclr, held, seed) in specs
        Y_clean = _run_g2_case(pf, op, d9, h_true, d_true, fbus, tclr, t_grid)
        noise = vcat(
            deterministic_gaussian_noise(1, length(t_grid); sigma = sig[1], seed = seed),
            deterministic_gaussian_noise(1, length(t_grid); sigma = sig[2], seed = seed + 1),
        )
        push!(obs_list, PI.EventObservation(
            id = eid, domain = :phasor, time_s = t_grid,
            channels = Y_clean .+ noise,
            channel_names = ["omega_G2_pu", "Pe_G2_MW"],
            channel_sigmas = sig,
            is_held_out = held,
            metadata = Dict("fault_bus_num" => Float64(parse(Int, fbus[2:end])), "t_clear" => tclr),
        ))
    end

    sim(th, o) = _run_g2_case(pf, op, d9, th[1], th[2], "B$(Int(o.metadata["fault_bus_num"]))", o.metadata["t_clear"], o.time_s)
    params = [
        PI.ParameterSpec(name = "H_G2", initial = 4.2, lower = 1.0, upper = 15.0, scale = 5.0, units = "s"),
        PI.ParameterSpec(name = "D_G2", initial = 0.8, lower = 0.0, upper = 10.0, scale = 2.0, units = "pu"),
    ]
    res = PI.run_parameter_identification(
        params, obs_list;
        settings = PI.ParameterIdentificationSettings(model_family = :custom_simulator, run_cross_validation = true),
        simulator = sim,
    )
    @printf("IEEE 9-bus G2 Calibration: status=%s, iters=%d, rank=%d/2\n", String(res.status), res.iterations, res.identifiability.identifiable_rank)
    @printf("  H_G2 = %.4f s (true=%.4f, 95%% CI=[%.4f, %.4f])\n", res.parameter_dict["H_G2"], h_true, res.identifiability.ci95_lower[1], res.identifiability.ci95_upper[1])
    @printf("  D_G2 = %.4f pu (true=%.4f, 95%% CI=[%.4f, %.4f])\n", res.parameter_dict["D_G2"], d_true, res.identifiability.ci95_lower[2], res.identifiability.ci95_upper[2])
    @printf("  Train RMSE=%.4f, LOOCV RMSE=%.4f, Held-out B9 RMSE=%.4f\n", res.train_rmse, res.cv_mean_rmse, res.held_out_mean_rmse)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
