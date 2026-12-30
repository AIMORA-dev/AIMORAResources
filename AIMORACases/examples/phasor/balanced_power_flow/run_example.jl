using AIMORA
using Printf

if !AIMORA.solver_available() && Base.find_package("AIMORASolvers") !== nothing
    @eval using AIMORASolvers
    @eval AIMORA.activate_solver!(AIMORASolvers.production_backend())
end
const BPF = AIMORA.BalancedPowerFlow

function build_ieee14_balanced_case(; method::Symbol = :newton_raphson)
    buses = [
        BPF.BalancedBus(id = "B1",  nominal_kv = 138.0, bus_type = :slack, v_init_pu = 1.060),
        BPF.BalancedBus(id = "B2",  nominal_kv = 138.0, bus_type = :pv,    v_init_pu = 1.045),
        BPF.BalancedBus(id = "B3",  nominal_kv = 138.0, bus_type = :pv,    v_init_pu = 1.010),
        BPF.BalancedBus(id = "B4",  nominal_kv = 138.0, bus_type = :pq),
        BPF.BalancedBus(id = "B5",  nominal_kv = 138.0, bus_type = :pq),
        BPF.BalancedBus(id = "B6",  nominal_kv = 13.8,  bus_type = :pv,    v_init_pu = 1.070),
        BPF.BalancedBus(id = "B7",  nominal_kv = 13.8,  bus_type = :pq),
        BPF.BalancedBus(id = "B8",  nominal_kv = 18.0,  bus_type = :pv,    v_init_pu = 1.090),
        BPF.BalancedBus(id = "B9",  nominal_kv = 13.8,  bus_type = :pq),
        BPF.BalancedBus(id = "B10", nominal_kv = 13.8,  bus_type = :pq),
        BPF.BalancedBus(id = "B11", nominal_kv = 13.8,  bus_type = :pq),
        BPF.BalancedBus(id = "B12", nominal_kv = 13.8,  bus_type = :pq),
        BPF.BalancedBus(id = "B13", nominal_kv = 13.8,  bus_type = :pq),
        BPF.BalancedBus(id = "B14", nominal_kv = 13.8,  bus_type = :pq),
    ]
    generators = [
        BPF.BalancedGenerator(id = "G1", bus = "B1", p_mw = 232.4, v_setpoint_pu = 1.060, q_min_mvar = -100.0, q_max_mvar = 200.0),
        BPF.BalancedGenerator(id = "G2", bus = "B2", p_mw = 40.0,  v_setpoint_pu = 1.045, q_min_mvar = -40.0,  q_max_mvar = 50.0),
        BPF.BalancedGenerator(id = "G3", bus = "B3", p_mw = 0.0,   v_setpoint_pu = 1.010, q_min_mvar = 0.0,    q_max_mvar = 40.0),
        BPF.BalancedGenerator(id = "G6", bus = "B6", p_mw = 0.0,   v_setpoint_pu = 1.070, q_min_mvar = -6.0,   q_max_mvar = 24.0),
        BPF.BalancedGenerator(id = "G8", bus = "B8", p_mw = 0.0,   v_setpoint_pu = 1.090, q_min_mvar = -6.0,   q_max_mvar = 24.0),
    ]
    loads = [
        BPF.BalancedLoad(id = "L2",  bus = "B2",  p_mw = 21.7, q_mvar = 12.7),
        BPF.BalancedLoad(id = "L3",  bus = "B3",  p_mw = 94.2, q_mvar = 19.0),
        BPF.BalancedLoad(id = "L4",  bus = "B4",  p_mw = 47.8, q_mvar = -3.9),
        BPF.BalancedLoad(id = "L5",  bus = "B5",  p_mw = 7.6,  q_mvar = 1.6),
        BPF.BalancedLoad(id = "L6",  bus = "B6",  p_mw = 11.2, q_mvar = 7.5),
        BPF.BalancedLoad(id = "L9",  bus = "B9",  p_mw = 29.5, q_mvar = 16.6),
        BPF.BalancedLoad(id = "L10", bus = "B10", p_mw = 9.0,  q_mvar = 5.8),
        BPF.BalancedLoad(id = "L11", bus = "B11", p_mw = 3.5,  q_mvar = 1.8),
        BPF.BalancedLoad(id = "L12", bus = "B12", p_mw = 6.1,  q_mvar = 1.6),
        BPF.BalancedLoad(id = "L13", bus = "B13", p_mw = 13.5, q_mvar = 5.8),
        BPF.BalancedLoad(id = "L14", bus = "B14", p_mw = 14.9, q_mvar = 5.0),
    ]
    shunts = [
        BPF.BalancedShunt(id = "SH9", bus = "B9", g_mw = 0.0, b_mvar = 19.0),
    ]
    branches = [
        BPF.BalancedBranch(id = "L1-2",   from_bus = "B1",  to_bus = "B2",  r_pu = 0.01938, x_pu = 0.05917, b_ch_pu = 0.0528),
        BPF.BalancedBranch(id = "L1-5",   from_bus = "B1",  to_bus = "B5",  r_pu = 0.05403, x_pu = 0.22304, b_ch_pu = 0.0492),
        BPF.BalancedBranch(id = "L2-3",   from_bus = "B2",  to_bus = "B3",  r_pu = 0.04699, x_pu = 0.19797, b_ch_pu = 0.0438),
        BPF.BalancedBranch(id = "L2-4",   from_bus = "B2",  to_bus = "B4",  r_pu = 0.05811, x_pu = 0.17632, b_ch_pu = 0.0340),
        BPF.BalancedBranch(id = "L2-5",   from_bus = "B2",  to_bus = "B5",  r_pu = 0.05695, x_pu = 0.17388, b_ch_pu = 0.0346),
        BPF.BalancedBranch(id = "L3-4",   from_bus = "B3",  to_bus = "B4",  r_pu = 0.06701, x_pu = 0.17103, b_ch_pu = 0.0128),
        BPF.BalancedBranch(id = "L4-5",   from_bus = "B4",  to_bus = "B5",  r_pu = 0.01335, x_pu = 0.04211, b_ch_pu = 0.0),
        BPF.BalancedBranch(id = "T4-7",   from_bus = "B4",  to_bus = "B7",  r_pu = 0.0,     x_pu = 0.20912, tap_ratio = 0.978, kind = :transformer),
        BPF.BalancedBranch(id = "T4-9",   from_bus = "B4",  to_bus = "B9",  r_pu = 0.0,     x_pu = 0.55618, tap_ratio = 0.969, kind = :transformer),
        BPF.BalancedBranch(id = "T5-6",   from_bus = "B5",  to_bus = "B6",  r_pu = 0.0,     x_pu = 0.25202, tap_ratio = 0.932, kind = :transformer),
        BPF.BalancedBranch(id = "L6-11",  from_bus = "B6",  to_bus = "B11", r_pu = 0.09498, x_pu = 0.19890),
        BPF.BalancedBranch(id = "L6-12",  from_bus = "B6",  to_bus = "B12", r_pu = 0.12291, x_pu = 0.25581),
        BPF.BalancedBranch(id = "L6-13",  from_bus = "B6",  to_bus = "B13", r_pu = 0.06615, x_pu = 0.13027),
        BPF.BalancedBranch(id = "L7-8",   from_bus = "B7",  to_bus = "B8",  r_pu = 0.0,     x_pu = 0.17615),
        BPF.BalancedBranch(id = "L7-9",   from_bus = "B7",  to_bus = "B9",  r_pu = 0.0,     x_pu = 0.11001),
        BPF.BalancedBranch(id = "L9-10",  from_bus = "B9",  to_bus = "B10", r_pu = 0.03181, x_pu = 0.08450),
        BPF.BalancedBranch(id = "L9-14",  from_bus = "B9",  to_bus = "B14", r_pu = 0.12711, x_pu = 0.27038),
        BPF.BalancedBranch(id = "L10-11", from_bus = "B10", to_bus = "B11", r_pu = 0.08205, x_pu = 0.19207),
        BPF.BalancedBranch(id = "L12-13", from_bus = "B12", to_bus = "B13", r_pu = 0.22092, x_pu = 0.19988),
        BPF.BalancedBranch(id = "L13-14", from_bus = "B13", to_bus = "B14", r_pu = 0.17093, x_pu = 0.34802),
    ]
    return BPF.BalancedPowerFlowCase(
        revision = "ieee14-balanced-$(method)-v1",
        base_mva = 100.0,
        frequency_hz = 60.0,
        buses = buses,
        generators = generators,
        loads = loads,
        shunts = shunts,
        branches = branches,
        settings = BPF.BalancedPowerFlowSettings(method = method, enforce_q_limits = true),
    )
end

for m in (:newton_raphson, :fast_decoupled_xb)
    c = build_ieee14_balanced_case(method = m)
    @assert isempty(BPF.validate_balanced_case(c))
    r = BPF.run_balanced_power_flow(c)
    if r isa AIMORA.SolverUnavailableResult
        println("IEEE 14-bus ($m): open_core mode ($(r.message))")
    else
        @printf("IEEE 14-bus (%s): status=%s iters=%d p_gen=%.3f MW p_loss=%.3f MW max_mis=%.2e pu\n",
            m, r.status, r.iterations, r.total_p_gen_mw, r.total_p_loss_mw, r.max_mismatch_pu)
    end
end
