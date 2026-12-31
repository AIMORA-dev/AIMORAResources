# Network equivalents

Choose the buses to retain and the external network to reduce. Define which terminal quantities the equivalent must preserve.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.NetworkReductionStudy` provides typed static, dynamic coherency, frequency-dependent rational, and measurement-fitted network reduction workflows with explicit preserved-port, operating-point, frequency-range, passivity, stability, and error validity contracts.

## Capabilities

1. **Static network equivalents (`run_static_network_reduction`)**:
   - `:kron`: Sparse Schur-complement admittance elimination (`Y_eq = Y_rr - Y_re Y_ee^{-1} Y_er`) with constant-current boundary injections.
   - `:ward`: Sparse Schur-complement admittance elimination with constant-power boundary injections matching exact base-case power flow.
   - `:extended_ward`: Monticelli Extended Ward equivalent attaching fictitious zero-MW boundary PV voltage-support buses via exact external-PV Schur-complement reactive impedance, preserving external reactive voltage regulation during contingencies.
   - `:rei`: Dimo Radial Equivalent Independent aggregation preserving total external generation and load onto zero-loss fictitious REI nodes.
   - Every static equivalent returns a directly executable `reduced_case::BalancedPowerFlowCase` along with passivity (`eigmin(0.5*(Y + Y'))`), reciprocity, and base-case voltage/power verification metrics.

2. **Coherency identification and dynamic equivalents (`run_dynamic_coherency_reduction`)**:
   - `:slow_coherency`: Avramovic / Chow–Kokotovic slow-coherency eigenbasis and column-pivoted QR grouping on the Kron-reduced electromechanical synchronizing matrix `M^{-1} K`.
   - `:trajectory_coherency`: Direct rotor-angle swing clustering from a converged `RMSDynamicResult` disturbance trajectory.
   - `:explicit_groups`: User-specified external coherent generator partitions.
   - Performs Zhukov/Podmore inertial and parallel-reactance aggregation preserving exact total kinetic energy (`sum H_i S_i`) and returns directly executable `reduced_pf_case` and `reduced_rms_case` models.

3. **Frequency-dependent multi-port rational equivalents (`run_frequency_dependent_reduction`)**:
   - Evaluates the exact multi-port Kron-reduced frequency-dependent admittance `Y_port(j 2 pi f)` across `[f_min_hz, f_max_hz]` and fits a common-pole causal rational macro-model `Y(s) = D + s E + sum_k R_k / (s - p_k)` via Relaxed Vector Fitting with strict LHP pole stability (`Re(p_k) < 0`) and passivity verification/enforcement.

4. **Measurement-fitted network equivalents (`fit_measurement_network_equivalent`)**:
   - `:thevenin_norton`: Multi-port linear least-squares complex Norton/Thevenin fit `I_port = I_norton - Y_norton V_port` from operating snapshots with explicit SVD excitation sufficiency checks (refusing zero-excitation or rank-deficient datasets).
   - `:rational_admittance`: Multi-port rational Vector Fitting from measured frequency-response sweeps.

## Validity Limits and Exclusions

- Static Ward, Kron, Extended Ward, and REI equivalents are exact at the bound base operating point (`operating_point_signature_sha256`); post-contingency accuracy degrades with electrical distance and external nonlinearity (Extended Ward mitigates external reactive-support error relative to plain Ward).
- Dynamic coherency equivalents preserve electromechanical inter-area swing dynamics and total kinetic energy; local intra-area oscillations within an aggregated external group are intentionally eliminated.
- Frequency-dependent rational equivalents are valid over their declared frequency range `[f_min_hz, f_max_hz]` and assume linear passive external networks without nonlinear saturation or switching converters.
- Measurement-fitted equivalents depend on sufficient multi-port excitation and stationarity across the measurement window; unexcited or rank-deficient snapshots are explicitly refused rather than silently extrapolated.
