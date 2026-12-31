# Harmonics and filter design

Use frequency scans to locate resonances. Use harmonic injections to determine the voltage distortion at specific buses.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.HarmonicStudy` provides sparse multi-frequency harmonic load flow, driving-point impedance frequency scans with automatic parallel and series resonance detection, IEEE 519-2022 voltage distortion screening, IEEE C57.110-2018 transformer $K$-factor thermal derating, and passive single-tuned, damped high-pass, and zero-fundamental-loss C-type filter design (`HarmonicResult`).

## Key Physics & Standards

- **Sparse Frequency-Dependent Network $Y(h)$:** Supports skin-effect conductor resistance $R(h) = R_1(1 + \alpha(h^\beta - 1))$, exact distributed hyperbolic long-line $\pi$-equivalents capturing quarter-wave standing-wave resonances, sequence-aware transformer vector-group phase shifts ($\pm 30^\circ$ Dyn/Yd producing exact 12-pulse 5th/7th harmonic cancellation), delta triplen blocking, and CIGRE TB 766 linear load damping (`:parallel_rl`, `:series_rl`, `:cigre_c`).
- **Passive Filter Topologies & Tolerance Detuning:** Single-tuned RLC, 2nd-order damped high-pass, and C-type damped filters (with $X_{C2} = X_L$ giving identically zero fundamental active-power loss), explicit capacitor tolerance detuning $\delta_C$, and IEEE Std 18-2012 capacitor RMS ($\le 1.10\text{ pu}$) and arithmetic peak ($\le 1.20\text{ pu}$) voltage duty checks.
- **Compliance & Thermal Derating:** IEEE 519-2022 Table 1 voltage THD/IHD limits by voltage class and IEEE C57.110-2018 harmonic loss factor $F_{HL}$, $K$-factor, and transformer current derating $I_{\max} = \sqrt{(1 + P_{EC-R})/(1 + F_{HL} P_{EC-R})}$.

## Validity Limits

All results carry `conformance_claim = :analytical_implementation`. Balanced positive/negative-sequence decoupled harmonic penetration assumes negligible cross-frequency converter coupling; severe unbalanced zero-sequence resonance or converter control-network harmonic instability requires phase-domain or EMT escalation.
