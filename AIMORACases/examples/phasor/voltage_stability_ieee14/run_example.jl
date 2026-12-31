using AIMORA
using AIMORAReferenceModels
using Printf

if !AIMORA.solver_available() && Base.find_package("AIMORASolvers") !== nothing
    @eval using AIMORASolvers
    @eval AIMORA.activate_solver!(AIMORASolvers.production_backend())
end

const PF = AIMORA.BalancedPowerFlow
const VS = AIMORA.VoltageStabilityStudy

function main()
    d = ieee14_voltage_stability_benchmark_data()
    pf = PF.BalancedPowerFlowCase(
        revision = "example-ieee14-voltage-stability-v1",
        base_mva = d.base_mva,
        buses = [
            PF.BalancedBus(id = b.id, nominal_kv = b.kv, bus_type = b.type, v_init_pu = b.v0)
            for b in d.buses
        ],
        generators = [
            PF.BalancedGenerator(
                id = g.id, bus = g.bus, p_mw = g.p_mw, v_setpoint_pu = g.v_sp,
                q_min_mvar = g.q_min, q_max_mvar = g.q_max, slack_weight = g.slack_w,
            ) for g in d.generators
        ],
        loads = [
            PF.BalancedLoad(id = l.id, bus = l.bus, p_mw = l.p_mw, q_mvar = l.q_mvar)
            for l in d.loads
        ],
        shunts = [
            PF.BalancedShunt(id = s.id, bus = s.bus, g_mw = s.g_mw, b_mvar = s.b_mvar)
            for s in d.shunts
        ],
        branches = [
            PF.BalancedBranch(
                id = br.id, from_bus = br.from, to_bus = br.to,
                r_pu = br.r, x_pu = br.x, b_ch_pu = br.b, tap_ratio = br.tap,
            ) for br in d.branches
        ],
    )

    op = PF.run_balanced_power_flow(pf)
    if op isa AIMORA.SolverUnavailableResult
        println("Open-core mode: ", op.message)
        return
    end

    assess_q = VS.assess_voltage_stability(
        pf, op;
        direction = VS.CPFDirectionSpec(proportional_base_load = true),
        cpf_settings = VS.CPFSettings(step_size = 0.05, enforce_q_limits = true, trace_lower_branch = true),
    )
    cpf_nolim = VS.run_continuation_power_flow(
        pf;
        direction = VS.CPFDirectionSpec(proportional_base_load = true),
        settings = VS.CPFSettings(step_size = 0.05, enforce_q_limits = false, trace_lower_branch = true),
    )

    @printf("IEEE 14-bus CPF (no Q-limits):   lambda_max=%.4f  P_max=%.2f MW  margin=%.2f MW  event=%s\n",
            cpf_nolim.lambda_max, cpf_nolim.p_load_max_mw, cpf_nolim.transfer_margin_mw, String(cpf_nolim.limiting_event))
    @printf("IEEE 14-bus CPF (with Q-limits): lambda_max=%.4f  P_max=%.2f MW  margin=%.2f MW  event=%s  Q_events=%d\n",
            assess_q.cpf.lambda_max, assess_q.cpf.p_load_max_mw, assess_q.cpf.transfer_margin_mw,
            String(assess_q.cpf.limiting_event), count(e -> e.kind in (:q_max_limit, :q_min_limit), assess_q.cpf.events))
    @printf("IEEE 14-bus V-Q Modal: min_eig=%.4f  weakest_bus=%s (part=%.3f, dV/dQ=%.4f pu/MVAr)\n",
            assess_q.vq_modal.min_eigenvalue, assess_q.vq_modal.weakest_bus_id,
            assess_q.vq_modal.weak_bus_ranking[1].critical_participation,
            assess_q.vq_modal.weak_bus_ranking[1].dv_dq_pu_per_mvar)
    @printf("IEEE 14-bus Q-V Curve (%s): V_base=%.4f pu  V_crit=%.4f pu  Q_margin=%.2f MVAr  conclusion=%s\n",
            assess_q.qv.bus_id, assess_q.qv.v_base_pu, assess_q.qv.v_crit_pu, assess_q.qv.q_margin_mvar,
            String(assess_q.overall_conclusion))
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
