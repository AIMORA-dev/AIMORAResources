using AIMORA
using LinearAlgebra
using Printf

if !AIMORA.solver_available() && Base.find_package("AIMORASolvers") !== nothing
    @eval using AIMORASolvers
    @eval AIMORA.activate_solver!(AIMORASolvers.production_backend())
end

const API = AIMORA.PhasorDAEModelAPI

function main()

    smib = API.ClassicalSwingBusModel(
        id = "SMIB-1",
        frequency_hz = 60.0,
        h_s = 3.5,
        damping_pu = 2.0,
        p_mech_pu = 0.8,
        e_internal_pu = 1.05,
        v_inf_pu = 1.0,
        x_eq_pu = 0.4,
    )
    lag = API.LimitedLagModel(
        id = "GOV-LAG",
        time_constant_s = 0.4,
        gain = 2.0,
        u_base = 0.0,
        u_step = 1.0,
        step_time_s = 0.0,
        lower_limit = -0.5,
        upper_limit = 1.0,
    )
    delta0 = asin(0.8 * 0.4 / (1.05 * 1.0))

    ev_fault = API.ScheduledDAEEvent(
        id = "bus_fault",
        time_s = 0.1,
        priority = 1,
        apply! = (_x, _y, z, _t) -> (z[1] = 5.0; nothing),
    )
    ev_clear = API.ScheduledDAEEvent(
        id = "fault_clear",
        time_s = 0.2,
        priority = 1,
        apply! = (_x, _y, z, _t) -> (z[1] = 1.25; nothing),
    )

    prob = API.PhasorDAEProblem(
        revision = "example-phasor-dae-v1",
        models = [smib, lag],
        t_start_s = 0.0,
        t_stop_s = 1.0,
        x0 = [delta0, 1.0, 0.0],
        y0 = [0.8, 0.0],
        scheduled_events = [ev_fault, ev_clear],
        settings = API.PhasorDAESettings(
            initial_step_s = 0.005,
            maximum_step_s = 0.02,
            adaptive = true,
            relative_tolerance = 1.0e-7,
            absolute_tolerance = 1.0e-9,
        ),
    )

    errs = API.validate_dae_problem(prob)
    isempty(errs) || error("validation failed: " * join(errs, "; "))
    sig = API.dae_problem_signature(prob)
    @printf("Phasor DAE problem validated (%d models, signature=%s...)\n", length(prob.models), sig[1:12])

    res = API.run_phasor_dae(prob)
    if res isa AIMORA.SolverUnavailableResult
        println("Open-core mode: ", res.message)
        return
    end

    @printf(
        "Simulation %s: %d accepted steps, %d rejected, %d events (max residual=%.3e)\n",
        String(res.status),
        res.diagnostics.accepted_steps,
        res.diagnostics.rejected_steps,
        length(res.events),
        res.diagnostics.max_residual_norm,
    )
    for ev in res.events
        @printf("  event t=%.6f s  kind=%-9s  id=%s\n", ev.time_s, String(ev.kind), ev.id)
    end

    lin = API.linearize_phasor_dae(prob; time_s = 0.0, x = [delta0, 1.0, 0.0], y = [0.8, 0.0], z = [1.0, 0.0])
    eigs = eigvals(lin.A_reduced)
    println("Pre-fault reduced eigenvalues: ", join([@sprintf("%.4f%+.4fim", real(v), imag(v)) for v in eigs], ", "))

    part1 = API.run_phasor_dae(prob; stop_after_time_s = 0.2)
    part2 = API.run_phasor_dae(prob; checkpoint = part1.checkpoint)
    restart_diff = maximum(abs.(part2.x_history[:, end] .- res.x_history[:, end]))
    @printf("Cold-restart parity at t=1.0 s: max |dx| = %.3e\n", restart_diff)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
