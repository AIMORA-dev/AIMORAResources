# DC short-circuit calculations

Identify the energy sources connected to the faulted bus. Choose whether the required result is a current estimate or its time history.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.DCShortCircuitStudy` provides two explicitly separated, cross-checkable DC short-circuit formulations emitting the canonical reusable `AIMORA.FaultDuty.FaultDutyResult` plus typed `DCFaultWaveformDetail` trajectories:

1. **IEC 61660-1:1997 Standard Approximation (`:iec_61660_1997`):**
   - Evaluates the two-segment IEC 61660-1 §2.2 approximation function for stationary batteries (`§4.2`), smoothing / DC-link capacitors (`§4.3` exact underdamped/critically-damped/overdamped RLC peak), uncontrolled & current-limited rectifiers/converters (`§4.1`), and separately excited DC motors (`§4.4`).
   - Computes multi-bus DC cable transfer impedances $(R_{\text{path}}, L_{\text{path}})$ and exact `§2.3` common-branch coupling correction factors $\sigma_j$ via sparse DC MNA.
2. **Exact Coupled Time-Domain RLC Transient (`:time_domain_rlc`):**
   - Solves the coupled multi-bus DC grid transient using an unconditionally A-stable trapezoidal (Dommel companion-model) sparse MNA solver factoring the constant companion conductance matrix once per faulted bus.
   - Models exact capacitor discharge energy conservation ($\int_0^\infty i_C^2 R \, dt = \frac{1}{2} C V_0^2$), exact DC motor electromechanical energy discharge ($\frac{1}{2} J \omega_0^2$), converter current-limiting ceilings, pole-to-pole and pole-to-ground faults, and **DC breaker arc-voltage interruption** (`v_arc > E`) with sub-step clearing time $t_{\text{clear}}$, absorbed arc energy $E_{\text{arc}}$ (kJ), let-through $I^2 t$, and switchgear duty checks.

## Explicit Validity Limits

- Lumped-parameter RLC DC grid representation; does not model distributed traveling-wave cable reflections or sub-microsecond power-electronic IGBT switching.
- Reports `conformance_claim = :analytical_implementation`; external statutory certification is not claimed.

See `AIMORAResources/AIMORACases/examples/phasor/short_circuit_dc/run.jl` for a runnable 750 V BESS/traction substation example.
