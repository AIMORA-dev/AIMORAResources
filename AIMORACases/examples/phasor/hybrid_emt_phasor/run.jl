# Public example: Multirate Hybrid EMT-Phasor Co-Simulation
# Demonstrates a 3-bus network partitioned across a Kron-Thevenin boundary bus,
# running a timed 3-phase fault & clearing in the 3-phase Dommel EMT zone coupled
# to a synchronous generator in the Phasor-DAE external zone, plus checkpoint restart.

using AIMORA
using AIMORA.HybridEMTPhasorStudy

function main()
    # Exact steady-state electrical power for r_tot = 0.05, x_tot = 0.42, r_load = 2.0, E' = 1.05
    z_full = complex(0.01 + 0.02 + 0.02 + 2.0, 0.20 + 0.12 + 0.10)
    i0 = 1.05 / z_full
    p_mech0 = real(1.05 * conj(i0))

    case = HybridEMTPhasorCase(;
        name = "three_bus_hybrid_fault_example",
        frequency_hz = 60.0,
        base_mva = 100.0,
        phasor_buses = ["B1", "B2"],
        emt_buses = ["B2", "B3"],
        boundary_bus = "B2",
        phasor_machines = [
            PhasorMachineSpec("G1", "B1"; h_s = 4.0, d_pu = 2.0, r_a_pu = 0.01, x_dp_pu = 0.20, e_prime_pu = 1.05, delta0_rad = 0.0, p_mech_pu = p_mech0),
        ],
        phasor_branches = [
            PhasorBranchSpec("L12", "B1", "B2"; r_pu = 0.02, x_pu = 0.12),
        ],
        emt_branches = [
            EMTBranchSpec("L23", "B2", "B3"; r_pu = 0.02, x_pu = 0.10),
        ],
        emt_loads = [
            EMTLoadSpec("LD3", "B3"; r_shunt_pu = 2.0),
        ],
        events = [
            HybridEventSpec("fault_on", 0.04, :emt_3ph_fault, "B3"; value = 0.05),
            HybridEventSpec("fault_off", 0.10, :emt_fault_clear, "B3"; value = 0.0),
        ],
    )

    settings = HybridEMTPhasorSettings(;
        t_end_s = 0.16,
        dt_macro_s = 0.002,
        substeps_per_macro = 20,
        coupling_mode = :iterative_waveform_relaxation,
        extractor_mode = :clarke_park,
    )

    res = run_hybrid_emt_phasor(case; settings = settings)
    if res isa AIMORA.SolverUnavailableResult
        println("Open-core mode: $(res.message) (capability=$(res.required_capability))")
        return res
    end

    validate_hybrid_result(res)
    g1 = res.machine_traces[1]
    println("Hybrid EMT-Phasor status: $(res.status) (converged=$(res.converged))")
    println("  Macro steps: $(length(res.port_trace.times_macro_s) - 1), Micro steps: $(length(res.port_trace.times_micro_s) - 1)")
    println("  G1 peak rotor angle: $(round(maximum(g1.delta_rad); digits=5)) rad, final omega: $(round(g1.omega_pu[end]; digits=5)) pu")
    times_s = res.port_trace.times_macro_s
    mismatch = res.port_trace.interface_power_residual_pu
    before_fault = maximum(mismatch[times_s .< 0.039])
    println("  Interface power mismatch before the fault: $(round(before_fault; sigdigits=3)) pu, at the end: $(round(mismatch[end]; sigdigits=3)) pu")
    during_fault = maximum(mismatch[0.039 .< times_s .< 0.099])
    overall, step = findmax(mismatch)
    println("  Largest mismatch during the fault: $(round(during_fault; sigdigits=3)) pu, in the whole run: $(round(overall; sigdigits=3)) pu at $(round(1000times_s[step]; digits=1)) ms")
    println("  Mean WR iters: $(round(res.mean_wr_iterations; digits=2))")
    println("  Final checkpoint SHA-256: $(res.final_checkpoint.signature_sha256[1:16])...")
    return res
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
