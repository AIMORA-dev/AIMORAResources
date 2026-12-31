# Protection coordination

Use the same fault scenario for the primary and backup devices. Read operating times from the device characteristics and record the time margin.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.ProtectionCoordinationStudy` provides static time-current characteristic (TCC) coordination, automated relay time-multiplier-setting (TMS) selection, CT knee-point saturation screening, and equipment short-circuit thermal withstand verification directly coupled to canonical `AIMORA.FaultDuty.FaultDutyResult` envelopes.

## Supported Devices & Standards

- **Inverse-Time & Definite-Time Overcurrent Relays (ANSI 51/50):** IEC 60255-151:2009 (`:iec_standard_inverse`, `:iec_very_inverse`, `:iec_extremely_inverse`, `:iec_long_time_inverse`), IEEE C37.112-2018 (`:ieee_moderately_inverse`, `:ieee_very_inverse`, `:ieee_extremely_inverse`), and `:definite_time`, with optional instantaneous (50) element, pickup/timing tolerance bands, overtravel, breaker interrupting time, and IEEE C37.110 CT knee-point saturation screening ($V_{\text{req}} = I_{\text{sec}}(R_{\text{ct}} + Z_b)(1 + X/R) > V_{\text{knee}}$).
- **Expulsion & Current-Limiting Fuses:** Monotonic log-log piecewise-linear minimum-melting-time (MMT) and total-clearing-time (TCT) curves with configurable pre-heating safety factor.
- **Automatic Circuit Reclosers:** Dual fast (fuse-saving) and delayed (fuse-blowing / lockout) inverse-time curves with shot schedules and mechanical interrupting time.
- **Low-Voltage Molded-Case / Power Circuit Breakers (MCCB):** Long-time ($I^2 t$), short-time (definite or $I^2 t$-in), and instantaneous magnetic trip regions with explicit lower/upper tolerance bands.
- **Equipment Thermal Damage Curves:** IEEE C57.109-1993 liquid-immersed transformer through-fault curves (Categories I–IV, frequent/infrequent mechanical knees, and $\Delta$-Y secondary SLG reflection factor $1/\sqrt{3} \approx 0.577$), IEC 60949:1988 adiabatic copper/aluminum XLPE/PVC cable short-circuit withstand $I^2 t \le (K S)^2$, and direct busbar $I^2 t$ withstand limits.

## Canonical Cross-Study Reuse

- **Upstream:** `extract_fault_envelopes(max_result, min_result; fault_type=:three_phase)` consumes any canonical `AIMORA.FaultDuty.FaultDutyResult` (IEC 60909, ANSI C37, general unbalanced, or DC) and records `source_fault_duty_hash`.
- **Downstream:** `ProtectionClearingResult` and `clearing_time_for_bus(res, bus_id; device_id, regime)` supply verified pickup/operate/clear intervals directly to arc-flash, equipment sizing, and reliability studies without reimplementing curve equations.

## Validity Limits & Non-Certification Boundary

All curves and withstand models are declared with `conformance_claim = :analytical_implementation`. Static steady-state RMS TCC coordination does not replace dynamic/sampled electromagnetic transient protection simulation when severe CT transient saturation, DC offset decay, or evolving fault trajectories dominate, and generic device parameters do not constitute manufacturer-certified device acceptance.
