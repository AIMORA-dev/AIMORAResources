# AC fault and breaker duties · ANSI

Match the calculation interval to the equipment duty under study. Keep momentary, interrupting and delayed currents distinct in the report.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.ANSIShortCircuitStudy` implements AC short-circuit and circuit-breaker duty evaluation per **IEEE Std C37.010-2016** (symmetrical rating basis), **IEEE Std C37.5** (total-current rating basis), and **IEEE Std C37.13** (low-voltage power circuit breakers), emitting the canonical reusable `AIMORA.FaultDuty.FaultDutyResult` plus typed `ANSIBusDutyDetail` diagnostics.

## Key Distinctions from IEC 60909

1. **Separate Purely Reactive ($X$-only) and Purely Resistive ($R$-only) Networks (`IEEE C37.010 §5.3.1`):**
   - Fault-point $X/R$ is computed strictly as $(X/R)_{\text{ANSI}} = X_{\text{sep}} / R_{\text{sep}}$ from independent sparse $X$-only and $R$-only network reductions — never from complex $\text{Im}(Z_{kk}) / \text{Re}(Z_{kk})$. On parallel paths with unequal $X/R$, $(X/R)_{\text{ANSI}}$ is strictly more conservative than complex $X/R$.
2. **Three Distinct Rotating-Machine Impedance Networks (`IEEE C37.010 Table 1`):**
   - **First-Cycle / Momentary (0.5 cycle):** generators at $1.0 X_d''$ (or $0.75 X_d'$ without amortisseurs), synchronous & large induction motors at $1.0 X''$, medium induction motors at $1.2 X''$, small induction motors at $1.67 X''$.
   - **Interrupting (contact parting, 2/3/5/8-cycle breakers):** synchronous & large induction motors at $1.5 X''$, medium induction motors at $3.0 X''$, small induction motors omitted.
   - **30-Cycle Short-Time:** generators at $X_d'$, all motors omitted.
   - Transformers use exact nameplate impedance without IEC $K_T$ correction; pre-fault voltage is user-specified per bus (`1.0` or `1.05` pu) without IEC Table 1 $c$-factors.
3. **E/X vs E/Z, NACD Ratio, and Multiplying Factors:**
   - Supports both `:e_over_x` (default IEEE C37.010) and `:e_over_z` (complex impedance) bases.
   - Computes No-AC-Decay (`NACD`) from remote vs local source contributions and interpolates interrupting multiplying factors $MF$ across symmetrical (`:c37_010_sym` with breaker $S$-factor and $X/R \le 17$ unity threshold), total-current (`:c37_5_total`), and low-voltage (`:c37_13_lv` with 6.6 or 4.9 test $X/R$) rating bases.
   - Mixed-basis switchgear checking evaluates every `ANSIBreakerRatingSpec` using its own rating basis, interrupting cycles, and LV test $X/R$.

## Explicit Validity Limits and Conformance Boundary

- Applies to balanced three-phase 60 Hz / 50 Hz AC networks under IEEE C37.010 / C37.5 / C37.13 assumptions (pre-fault load currents and shunt capacitances neglected).
- Reports `conformance_claim = :analytical_implementation` in `StandardReference`; external commercial tool certification or statutory switchgear certification is not claimed.

See `AIMORAResources/AIMORACases/examples/phasor/short_circuit_ansi/run.jl` for a complete 138/13.8/0.48 kV mixed-breaker-basis facility example.
