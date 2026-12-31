using AIMORA
using AIMORAReferenceModels

const PF = AIMORA.BalancedPowerFlow
const LA = AIMORA.LoadAllocationStudy

function build_ieee14_load_alloc_case()
    d14 = ieee14_voltage_stability_benchmark_data()
    buses = [PF.BalancedBus(id = b.id, nominal_kv = b.kv, bus_type = b.type, v_init_pu = b.v0) for b in d14.buses]
    gens  = [PF.BalancedGenerator(id = g.id, bus = g.bus, p_mw = g.p_mw, v_setpoint_pu = g.v_sp, q_min_mvar = g.q_min, q_max_mvar = g.q_max, slack_weight = g.slack_w) for g in d14.generators]
    loads = [PF.BalancedLoad(id = l.id, bus = l.bus, p_mw = l.p_mw, q_mvar = l.q_mvar) for l in d14.loads]
    shunts = [PF.BalancedShunt(id = s.id, bus = s.bus, g_mw = s.g_mw, b_mvar = s.b_mvar) for s in d14.shunts]
    branches = [PF.BalancedBranch(id = br.id, from_bus = br.from, to_bus = br.to, r_pu = br.r, x_pu = br.x, b_ch_pu = br.b, tap_ratio = br.tap) for br in d14.branches]
    pf_case = PF.BalancedPowerFlowCase(
        revision = "ieee14-la-base", base_mva = d14.base_mva,
        buses = buses, generators = gens, loads = loads, shunts = shunts, branches = branches,
    )

    # Prior loads slightly perturbed (~10%) from nominal IEEE 14-bus loads; convert MW -> kW
    targets = LA.LoadAllocationTarget[
        LA.LoadAllocationTarget(
            id = l.id, bus_id = l.bus, phase = :abc,
            connected_kva = max(1000.0, 1.5 * hypot(l.p_mw, l.q_mvar) * 1000.0),
            prior_p_kw = l.p_mw * 1000.0 * 0.92,
            prior_q_kvar = l.q_mvar * 1000.0 * 0.92,
            prior_sigma_kw = max(500.0, 0.20 * abs(l.p_mw) * 1000.0),
            prior_sigma_kvar = max(300.0, 0.20 * max(abs(l.q_mvar), 1.0) * 1000.0),
            p_min_kw = 0.0, q_min_kvar = -20000.0,
        )
        for l in d14.loads
    ]
    # True IEEE 14-bus total generation is 272.393 MW (259.0 MW load + 13.393 MW loss)
    meas = [
        LA.LoadAllocationMeasurement(id = "SUB_P", kind = :substation_p, value = 272_393.0, sigma = 100.0, includes_losses = true),
        LA.LoadAllocationMeasurement(id = "SUB_Q", kind = :substation_q, value = 82_440.0,  sigma = 200.0, includes_losses = true),
        LA.LoadAllocationMeasurement(id = "LV_ZONE_P", kind = :zone_p, value = 72_000.0, sigma = 150.0, target_ids = ["L9", "L10", "L11", "L12", "L13", "L14"], includes_losses = false),
        LA.LoadAllocationMeasurement(id = "SE_L3_P", kind = :se_bus_p, value = 94_200.0, sigma = 250.0, target_ids = ["L3"], includes_losses = false),
    ]
    return LA.LoadAllocationCase(revision = "ieee14-la-v1", targets = targets, measurements = meas, base_case = pf_case)
end

function main()
    lc = build_ieee14_load_alloc_case()
    res = LA.allocate_loads(lc)
    if res isa AIMORA.SolverUnavailableResult
        println("Open-core mode verified: allocate_loads returned SolverUnavailableResult (required capability = :$(res.required_capability))")
        return 0
    end
    println("IEEE 14-Bus Load Allocation: status=$(res.status), ac_loss_iters=$(res.ac_loss_iterations)")
    println("  Total allocated P=$(round(res.total_allocated_p_kw / 1000.0; digits=3)) MW | Reconciled AC loss=$(round(res.reconciled_loss_p_kw / 1000.0; digits=3)) MW")
    println("  Head-end P sum (load + loss) = $(round((res.total_allocated_p_kw + res.reconciled_loss_p_kw) / 1000.0; digits=3)) MW vs measured 272.393 MW")
    println("  Output digest: $(res.output_digest_sha256[1:16])...")
    return 0
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
