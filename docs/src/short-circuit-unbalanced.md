# Unbalanced faults

Specify faulted phases, grounding paths and fault impedance. Use phase quantities to identify the current through each conductor.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.UnbalancedFaultStudy` solves general single, simultaneous, evolving, open-conductor, high-impedance, and user-defined faults in both balanced and mutually coupled asymmetric three-phase networks using exact sparse $3N$ Modified Nodal Analysis (MNA), returning the canonical reusable `AIMORA.FaultDuty.FaultDutyResult`.

## Supported Network Elements and Fault Primitives

1. **Network Elements:**
   - Asymmetric mutually coupled $3\times 3$ lines/cables (`PhaseBranchSpec`) with optional $3\times 3$ shunt admittance matrices (and convenience conversion from sequence impedances $(Z_0, Z_1, Z_2)$ via `sequence_to_phase_matrix`).
   - Exact $6\times 6$ phase-domain two-winding transformers (`PhaseTransformerSpec`) supporting `:YNyn0`, `:YNd11`, `:YNd1`, `:Dyn11`, `:Dyn1`, and `:Dd0` with exact $\pm 30^\circ$ clock phase shifts and neutral grounding impedance $3 Z_n$.
   - Three-phase voltage sources (`PhaseVoltageSourceSpec`), constant-admittance loads/shunts (`PhaseShuntSpec`), and current-limited converters (`PhaseConverterSpec`).
2. **Exact MNA Fault Primitives (`AbstractUnbalancedFaultEvent`):**
   - `ShuntFaultEvent`: bolted or finite-impedance `:three_phase_ground`, `:three_phase` (ungrounded floating star), `:slg`, `:ll`, and `:llg` on any chosen phase subset `(:a, :b, :c)` via exact Lagrange-multiplier MNA constraints (zero penalty ill-conditioning).
   - `OpenConductorFaultEvent`: 1-open or 2-open series conductor breaks (or finite series fuse/arc impedance) using exact mutually coupled Schur-complement admittance $Y[C, C] = Z_{abc}[C, C]^{-1}$, reporting open-terminal recovery voltages.
   - `HighImpedanceFaultEvent`: linear high resistance $R_{\text{base}}$ or nonlinear current/voltage-dependent arc/soil resistance $R_f(|I|) = R_{\text{base}} + R_{\text{arc}} / (|I| + I_{\text{ref}})^\alpha + V_{\text{arc}} / |I|$ converged via damped fixed-point iteration.
   - `UserDefinedFaultEvent`: arbitrary $3m \times 3m$ boundary admittance matrix $Y_f$ stamped across one or multiple buses (supporting cross-bus / double-circuit inter-phase faults).
   - **Simultaneous and Evolving Scenarios:** stack arbitrary events in one `FaultStageSpec` for simultaneous faults (cross-country faults, broken-conductor-to-ground) or sequence multiple stages in `UnbalancedFaultScenario` for evolving faults with cumulative thermal energy $\sum_s I_s^2 \Delta t_s$.

## Explicit Validity Limits

- Fundamental-frequency phasor steady-state per stage; does not model sub-cycle electromagnetic switching transients, saturation, or IEC/ANSI statutory voltage multipliers.

See `AIMORAResources/AIMORACases/examples/phasor/short_circuit_unbalanced/run.jl` for a runnable 3-stage evolving fault example.
