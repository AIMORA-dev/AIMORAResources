using AIMORA
using Printf

if !AIMORA.solver_available() && Base.find_package("AIMORASolvers") !== nothing
    @eval using AIMORASolvers
    @eval AIMORA.activate_solver!(AIMORASolvers.production_backend())
end
const DCPF = AIMORA.DCPowerFlowStudy

# 1. Public IEEE 14-bus AC Linearized ("DC") Power Flow (standard public benchmark data)
function build_ieee14_ac_linearized_case()
    buses = [
        DCPF.ACLinearizedBus(id = "B1",  nominal_kv = 138.0, bus_type = :slack, p_gen_mw = 232.4, p_load_mw = 0.0),
        DCPF.ACLinearizedBus(id = "B2",  nominal_kv = 138.0, bus_type = :pv,    p_gen_mw = 40.0,  p_load_mw = 21.7),
        DCPF.ACLinearizedBus(id = "B3",  nominal_kv = 138.0, bus_type = :pv,    p_gen_mw = 0.0,   p_load_mw = 94.2),
        DCPF.ACLinearizedBus(id = "B4",  nominal_kv = 138.0, bus_type = :pq,    p_gen_mw = 0.0,   p_load_mw = 47.8),
        DCPF.ACLinearizedBus(id = "B5",  nominal_kv = 138.0, bus_type = :pq,    p_gen_mw = 0.0,   p_load_mw = 7.6),
        DCPF.ACLinearizedBus(id = "B6",  nominal_kv = 13.8,  bus_type = :pv,    p_gen_mw = 0.0,   p_load_mw = 11.2),
        DCPF.ACLinearizedBus(id = "B7",  nominal_kv = 13.8,  bus_type = :pq,    p_gen_mw = 0.0,   p_load_mw = 0.0),
        DCPF.ACLinearizedBus(id = "B8",  nominal_kv = 18.0,  bus_type = :pv,    p_gen_mw = 0.0,   p_load_mw = 0.0),
        DCPF.ACLinearizedBus(id = "B9",  nominal_kv = 13.8,  bus_type = :pq,    p_gen_mw = 0.0,   p_load_mw = 29.5),
        DCPF.ACLinearizedBus(id = "B10", nominal_kv = 13.8,  bus_type = :pq,    p_gen_mw = 0.0,   p_load_mw = 9.0),
        DCPF.ACLinearizedBus(id = "B11", nominal_kv = 13.8,  bus_type = :pq,    p_gen_mw = 0.0,   p_load_mw = 3.5),
        DCPF.ACLinearizedBus(id = "B12", nominal_kv = 13.8,  bus_type = :pq,    p_gen_mw = 0.0,   p_load_mw = 6.1),
        DCPF.ACLinearizedBus(id = "B13", nominal_kv = 13.8,  bus_type = :pq,    p_gen_mw = 0.0,   p_load_mw = 13.5),
        DCPF.ACLinearizedBus(id = "B14", nominal_kv = 13.8,  bus_type = :pq,    p_gen_mw = 0.0,   p_load_mw = 14.9),
    ]
    branches = [
        DCPF.ACLinearizedBranch(id = "L1-2",   from_bus = "B1",  to_bus = "B2",  x_pu = 0.05917),
        DCPF.ACLinearizedBranch(id = "L1-5",   from_bus = "B1",  to_bus = "B5",  x_pu = 0.22304),
        DCPF.ACLinearizedBranch(id = "L2-3",   from_bus = "B2",  to_bus = "B3",  x_pu = 0.19797),
        DCPF.ACLinearizedBranch(id = "L2-4",   from_bus = "B2",  to_bus = "B4",  x_pu = 0.17632),
        DCPF.ACLinearizedBranch(id = "L2-5",   from_bus = "B2",  to_bus = "B5",  x_pu = 0.17388),
        DCPF.ACLinearizedBranch(id = "L3-4",   from_bus = "B3",  to_bus = "B4",  x_pu = 0.17103),
        DCPF.ACLinearizedBranch(id = "L4-5",   from_bus = "B4",  to_bus = "B5",  x_pu = 0.04211),
        DCPF.ACLinearizedBranch(id = "T4-7",   from_bus = "B4",  to_bus = "B7",  x_pu = 0.20912, tap_ratio = 0.978),
        DCPF.ACLinearizedBranch(id = "T4-9",   from_bus = "B4",  to_bus = "B9",  x_pu = 0.55618, tap_ratio = 0.969),
        DCPF.ACLinearizedBranch(id = "T5-6",   from_bus = "B5",  to_bus = "B6",  x_pu = 0.25202, tap_ratio = 0.932),
        DCPF.ACLinearizedBranch(id = "L6-11",  from_bus = "B6",  to_bus = "B11", x_pu = 0.19890),
        DCPF.ACLinearizedBranch(id = "L6-12",  from_bus = "B6",  to_bus = "B12", x_pu = 0.25581),
        DCPF.ACLinearizedBranch(id = "L6-13",  from_bus = "B6",  to_bus = "B13", x_pu = 0.13027),
        DCPF.ACLinearizedBranch(id = "L7-8",   from_bus = "B7",  to_bus = "B8",  x_pu = 0.17615),
        DCPF.ACLinearizedBranch(id = "L7-9",   from_bus = "B7",  to_bus = "B9",  x_pu = 0.11001),
        DCPF.ACLinearizedBranch(id = "L9-10",  from_bus = "B9",  to_bus = "B10", x_pu = 0.08450),
        DCPF.ACLinearizedBranch(id = "L9-14",  from_bus = "B9",  to_bus = "B14", x_pu = 0.27038),
        DCPF.ACLinearizedBranch(id = "L10-11", from_bus = "B10", to_bus = "B11", x_pu = 0.19207),
        DCPF.ACLinearizedBranch(id = "L12-13", from_bus = "B12", to_bus = "B13", x_pu = 0.19988),
        DCPF.ACLinearizedBranch(id = "L13-14", from_bus = "B13", to_bus = "B14", x_pu = 0.34802),
    ]
    return DCPF.ACLinearizedPowerFlowCase(
        revision = "ieee14-ac-linearized-v1",
        base_mva = 100.0,
        frequency_hz = 60.0,
        buses = buses,
        branches = branches,
        settings = DCPF.ACLinearizedPowerFlowSettings(compute_ptdf = true),
    )
end

# 2. Public 5-Bus Multi-Voltage Physical DC Microgrid
function build_dc_microgrid_case()
    buses = [
        DCPF.PhysicalDCBus(id = "RECT1", nominal_v = 800.0, bus_type = :droop, v_spec_v = 800.0, droop_v_per_w = 0.0008, p_min_w = 0.0, p_max_w = 60_000.0),
        DCPF.PhysicalDCBus(id = "BESS1", nominal_v = 800.0, bus_type = :droop, v_spec_v = 800.0, droop_v_per_w = 0.0010, p_min_w = -20_000.0, p_max_w = 10_000.0),
        DCPF.PhysicalDCBus(id = "BUS800_A", nominal_v = 800.0, bus_type = :power, p_load_w = 18_000.0, zip_z = 0.2, zip_i = 0.3, zip_p = 0.5),
        DCPF.PhysicalDCBus(id = "BUS800_B", nominal_v = 800.0, bus_type = :power, p_load_w = 6_000.0),
        DCPF.PhysicalDCBus(id = "BUS400",   nominal_v = 400.0, bus_type = :power, p_load_w = 12_000.0, zip_z = 0.4, zip_i = 0.0, zip_p = 0.6),
    ]
    branches = [
        DCPF.PhysicalDCBranch(id = "CAB1", from_bus = "RECT1", to_bus = "BUS800_A", r_ohm = 0.18, kind = :cable, ampacity_a = 100.0),
        DCPF.PhysicalDCBranch(id = "CAB2", from_bus = "BESS1", to_bus = "BUS800_A", r_ohm = 0.22, kind = :cable, ampacity_a = 80.0),
        DCPF.PhysicalDCBranch(id = "BRK_TIE", from_bus = "BUS800_A", to_bus = "BUS800_B", r_ohm = 0.0, kind = :breaker, ampacity_a = 120.0),
        DCPF.PhysicalDCBranch(id = "DCDC_800_400", from_bus = "BUS800_B", to_bus = "BUS400", r_ohm = 0.12, kind = :dc_dc_converter, voltage_ratio = 0.5, ampacity_a = 60.0),
    ]
    return DCPF.PhysicalDCNetworkCase(
        revision = "dc-microgrid-5bus-v1",
        buses = buses,
        branches = branches,
    )
end

ac_case = build_ieee14_ac_linearized_case()
@assert isempty(DCPF.validate_ac_linearized_case(ac_case))
ac_res = DCPF.run_ac_linearized_power_flow(ac_case)
if ac_res isa AIMORA.SolverUnavailableResult
    println("IEEE 14-bus AC Linearized: open_core mode ($(ac_res.message))")
else
    @printf("IEEE 14-bus AC Linearized: status=%s max_mismatch=%.3e MW slack_gen=%.3f MW min_angle=%.3f deg\n",
        ac_res.status, ac_res.max_power_mismatch_mw, ac_res.buses[1].p_gen_total_mw, ac_res.islands[1].min_angle_deg)
end

dc_case = build_dc_microgrid_case()
@assert isempty(DCPF.validate_physical_dc_case(dc_case))
dc_res = DCPF.run_physical_dc_power_flow(dc_case)
if dc_res isa AIMORA.SolverUnavailableResult
    println("5-bus Physical DC Microgrid: open_core mode ($(dc_res.message))")
else
    @printf("5-bus Physical DC Microgrid: status=%s iters=%d gen=%.2f W load=%.2f W loss=%.2f W ebal_res=%.3e W\n",
        dc_res.status, dc_res.iterations, dc_res.total_generation_w, dc_res.total_load_w, dc_res.total_branch_loss_w, dc_res.energy_balance_residual_w)
end
