# RMS transient stability

Begin with a steady operating point. Track rotor angles, speed and bus voltage through a disturbance and the recovery period.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.RMSDynamics` provides consistent dynamic operating-point initialization (`REQ-DAE-INITIALIZATION-001`) and network-coupled positive-sequence RMS transient stability and dynamic security simulation (`REQ-RMS-DYNAMICS-001`), built directly on `AIMORA.BalancedPowerFlow` and `AIMORA.PhasorDAEModelAPI`.

## Operating-Point Binding and Zero-Artificial-Settling Initialization

`initialize_rms_dynamics(case, op)` converts a converged `BalancedOperatingPointResult` into exact differential and algebraic initial states `(x0, y0, z0)`:

- **Cross-study signature verification:** Rejects tampered or stale operating points whose effective input signature does not match `case.power_flow_case`.
- **Synchronous machines:** Computes exact initial rotor angle $\delta_0$, transient/subtransient fluxes ($E'_{q0}, E'_{d0}, \psi_{1d0}, \psi_{2q0}$), field voltage $E_{fd0}$, AVR reference $V_{\text{ref}}$, and mechanical torque $P_{m0}$ directly from terminal $(V, P_g, Q_g)$ on each machine's MVA base. Explicitly reports initial exciter or governor limit violations.
- **Dynamic induction motors:** Solves exact steady-state rotor slip $s_0$ and transient EMF $(E'_{d0}, E'_{q0})$ from motor active power and bus voltage, reconciling remaining static bus demand so network KCL holds to machine precision at $t = 0$.
- **Zero artificial settling:** Flat-run trajectories without disturbances remain flat at equilibrium (`max |fx0|, |fy0| < 1e-11`).

## Dynamic Equipment Library

- **Synchronous machines (`RMSSynchronousMachineSpec`):** `:classical` (2-state swing), `:two_axis` (4th-order Sauer-Pai), and `:subtransient` (6th-order GENROU-class) with explicit machine-to-system MVA base conversion.
- **Excitation / AVR (`RMSExciterSpec`):** `:none` or `:ieee_st1a` with transducer lag $T_r$, amplifier $K_a/(1 + s T_a)$, and non-windup field-voltage limits $[E_{fd,\min}, E_{fd,\max}]$.
- **Turbine-Governor (`RMSGovernorSpec`):** `:none` or `:tgov1` with speed droop $R$, valve limits $[P_{\min}, P_{\max}]$, turbine lead-lag $(1 + s T_2)/(1 + s T_3)$, and damping $D_t$.
- **Power System Stabilizer (`RMSPSSSpec`):** `:none` or `:pss1a` speed-input washout and dual lead-lag stages with output limits.
- **Induction motors (`RMSInductionMotorSpec`):** 3rd-order transient-EMF induction motor with quadratic speed-dependent mechanical load torque.
- **Network & loads:** Full unreduced sparse rectangular $Y_{\text{bus}}(V_r, V_i)$ coupling with dynamic ZIP + frequency-sensitive loads and low-voltage constant-admittance transition below `v_low_zip_pu` for bolted faults.

## Disturbances, Protection, CCT, and Batches

- Scheduled events (`RMSEventSpec`): `:bus_fault`, `:clear_fault`, `:branch_trip`, `:branch_reclose`, `:generator_trip`, `:load_step`.
- Dynamic protection (`RMSUFLSSpec`): automatic under-frequency load shedding via directed zero-crossing root localization on COI frequency.
- Critical Clearing Time (`compute_critical_clearing_time`): deterministic bisection over clearing time for bus faults with optional line clearing.
- Linearization (`linearize_rms_dynamics`): exact descriptor linearization at the initialized equilibrium.
- Deterministic contingency batches (`run_rms_contingency_batch`): isolated per-contingency execution with SHA-256 batch digest.

## Known Boundaries and Limitations

- Positive-sequence fundamental-frequency phasor representation; unbalanced phase-domain faults and sub-cycle electromagnetic transients belong to dedicated short-circuit and EMT studies.
- Grid-following/grid-forming IBRs and FACTS/HVDC phasor models extend this framework in subsequent dynamic-phasor modules.

## Example

See `AIMORACases/examples/phasor/rms_dynamics/run_example.jl` for an executable IEEE 9-bus fault-clearing, CCT, and cold-restart workflow.
