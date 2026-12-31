# AC short-circuit calculations · IEC

Select the fault location, fault type and operating condition. Record the source and equipment contributions separately from the total fault current.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.IECShortCircuitStudy` implements AC three-phase and unbalanced sequence short-circuit calculations per **IEC 60909-0:2016 (Edition 2.0)** and returns the canonical reusable `AIMORA.FaultDuty.FaultDutyResult` contract consumed by protection coordination, arc-flash, switchgear/equipment rating, cable thermal withstand, grounding, planning, and reliability studies.

## Standard Scope and Equations

1. **Equivalent Voltage Source (`c * U_n / sqrt(3)`):** Applies IEC 60909-0:2016 Table 1 voltage factors (`c_max = 1.05` or `1.10` for LV `<= 1 kV`, `1.10` for MV/HV; `c_min = 0.95` for LV, `1.00` for MV/HV) with optional per-bus overrides.
2. **Impedance Correction Factors:**
   - Two-winding and three-winding network transformers (`§3.3.3`): $K_T = 0.95 \, c_{\max} / (1 + 0.6 \, x_T)$ applied to positive, negative, and zero sequence (pairwise before star conversion for 3W transformers), with explicit vector-group zero-sequence winding topologies (`YNyn`, `YNd`, `Dyn`, `Dd`, `Yyn`, `YNy`, `Yd`, `Dy`) and neutral grounding impedances $3 Z_n$.
   - Directly connected synchronous generators (`§3.6.1`): $K_G = (U_n / U_{rG}) \, c_{\max} / (1 + x_d'' \sin\varphi_{rG})$.
   - Power station units with or without OLTC (`§3.7`): $K_S$ and $K_{SO}$.
3. **Rotating Motors and Full-Size Converter IBRs:**
   - Asynchronous motors (`§3.8`) are included in `:max_fault` subject to the `§3.8.2` negligibility check ($\sum I_{rM} \le 0.01 I_{kQ}''$) and excluded automatically in `:min_fault`.
   - Full-size converter units (`§3.9`, PV/BESS/Type 4 wind) are modeled as positive-sequence current sources $I_{kPF}'' = k_{PF} I_{rPF}$ superimposed via $Z_{1,kj} / (Z_{1,kk} + Z_f)$ without aperiodic DC offset (`i_p,PF = sqrt(2) * I_kPF''`).
4. **Fault Quantities and Peak Factor Methods (`§4.2–4.8`):**
   - Balanced three-phase (`:three_phase`) and unbalanced sequence (`:slg`, `:ll`, `:llg`) faults with sparse positive-, negative-, and zero-sequence LU factorizations and exact ungrounded zero-sequence island detection ($Z_0 = \infty$).
   - Peak factor $\kappa = 1.02 + 0.98 e^{-3 R/X}$ via Method A (uniform minimum $R/X$), Method B (fault-point $R/X$ with 1.15 meshed factor capped at 1.8 LV / 2.0 MV-HV), and **Method C** (recommended equivalent frequency $f_c = 0.4 f_n$, i.e. 20 Hz at 50 Hz / 24 Hz at 60 Hz).
   - Aperiodic DC component $i_{dc}(t_{\min})$, meshed near-to-generator/motor symmetrical breaking current $I_b$ ($\mu, q$ factors), steady-state $I_k$ ($\lambda$ factor), thermal equivalent current $I_{th} = I_k'' \sqrt{m + n}$, and let-through $I^2 t$.

## Explicit Validity Limits and Conformance Boundary

- Applies to balanced three-phase 50 Hz / 60 Hz AC networks under the IEC 60909-0:2016 equivalent voltage source assumptions (pre-fault load currents and line shunt capacitances neglected).
- Does not model pre-fault load-flow superposition, transformer core saturation, or EMT switching transients.
- Reports `conformance_claim = :analytical_implementation` in `StandardReference`; external commercial tool certification or statutory compliance is not claimed.

## Reusable `FaultDutyResult` and Example

See `AIMORAResources/AIMORACases/examples/phasor/short_circuit_iec/run.jl` for a complete 110/20/0.4 kV industrial plant study computing `:max_fault` and `:min_fault` duties, switchgear utilization checks, and `FaultDutyEnvelope` outputs.
