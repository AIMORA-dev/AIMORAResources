# Linearized AC and physical DC power flow

Choose the formulation from the network itself. A linearized AC study solves for voltage angles. A resistive DC network study solves for terminal voltages.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

AIMORA provides two strictly separate static network formulations under `AIMORA.DCPowerFlowStudy`:

1. **AC Linearized ("DC") Power Flow** (`ACLinearizedPowerFlowCase` / `run_ac_linearized_power_flow`), representation `StaticPhasor`, fidelity `LinearizedACApproximation`.
2. **Physical DC Network Power Flow** (`PhysicalDCNetworkCase` / `run_physical_dc_power_flow`), representation `StaticDCNetwork`, fidelity `NonlinearResistiveDC`.

The two formulations use distinct input types, study descriptors, solver capabilities, and result structures. Passing a physical DC network to the AC linearized solver or vice versa throws an explicit `ArgumentError` and is never silently coerced.

## 1. AC Linearized ("DC") Power Flow

### Equations and Sign Conventions

On a declared three-phase system power base $S_{\mathrm{base}}$ (`base_mva`) and nominal frequency `frequency_hz`, every closed branch $k = (i, j)$ with series reactance $x_k \neq 0$ (pu), off-nominal tap ratio $\tau_k > 0$, and phase shift $\phi_k = \mathrm{deg2rad}(\text{phase\_shift\_deg}_k)$ carries active power:

$$P_{k,\mathrm{from}} = b_k (\theta_i - \theta_j - \phi_k), \qquad P_{k,\mathrm{to}} = -P_{k,\mathrm{from}}, \qquad b_k = \frac{1}{\tau_k x_k}.$$

Positive $\phi_k$ advances the from-side voltage angle relative to the to-side at zero active flow (matching the MATPOWER phase-shifter sign convention). Nodal active-power balance at every bus $i$ is:

$$\sum_{k \ni i} P_{k,i} = \frac{P_{\mathrm{gen},i} - P_{\mathrm{load},i} - G_{\mathrm{sh},i}}{S_{\mathrm{base}}} + \Delta P_{\mathrm{slack},i}.$$

Each electrical island (connected component over closed branches) requires exactly one `:slack` angle-reference bus. When positive `slack_weight` values are provided in an island, the net island active-power mismatch is distributed proportionally across those buses while the single `:slack` bus anchors the reference angle.

Prepared studies (`AIMORA.prepare_study(case, AC_LINEARIZED_POWER_FLOW_STUDY)`) cache the sparse per-island LU factorization of the reduced susceptance matrix $B_{FF}$, enabling zero-refactorization repeated RHS solves and PTDF sensitivity queries (`compute_ac_linearized_ptdf`).

### Validity Domain and Exclusions

The AC linearized formulation assumes flat unit voltage magnitudes ($|V_i| = 1.0\,\text{pu}$), negligible series resistance ($R \ll X$), small angle differences ($\sin\Delta\theta \approx \Delta\theta$), zero reactive-power flow, and zero series $I^2 R$ line losses. It does not substitute for full nonlinear AC power flow (`REQ-PF-BALANCED-001`) or physical DC circuit analysis.

## 2. Physical DC Network Power Flow

### Equations and Sign Conventions

All quantities are formulated in physical SI units (`V`, `A`, `Ω`, `S`, `W`), with per-unit voltages reported relative to each bus's `nominal_v`.

- **Lines and cables (`:line`, `:cable`, $R_k > 0$):** Ohm's law $I_{k,\mathrm{from}} = (V_i - V_j)/R_k$, $I_{k,\mathrm{to}} = -I_{k,\mathrm{from}}$, exact Joule loss $P_{\mathrm{loss},k} = I_{k,\mathrm{from}}^2 R_k$.
- **DC-DC converters (`:dc_dc_converter`, voltage ratio $k_r > 0$, secondary-referred resistance $R_k > 0$):** $I_{\mathrm{sec}} = (k_r V_i - V_j)/R_k$, $I_{\mathrm{from}} = k_r I_{\mathrm{sec}}$, $I_{\mathrm{to}} = -I_{\mathrm{sec}}$, exact power loss $P_{\mathrm{loss},k} = I_{\mathrm{sec}}^2 R_k$.
- **Ideal closed breakers (`:breaker`, $R_k = 0$):** Solved via exact modified nodal analysis (MNA) with explicit breaker current variable $I_{\mathrm{sw}}$ and constraint $V_i - V_j = 0$, without any small-resistance approximation. Zero-impedance breaker loops and direct shorts across fixed-voltage `:slack` buses are rejected with typed diagnostics.
- **ZIP loads:** $P_{\mathrm{load},i}(V_i) = P_{0,i}\left[a_Z (V_i/V_{\mathrm{nom},i})^2 + a_I (V_i/V_{\mathrm{nom},i}) + a_P\right]$ with $a_Z + a_I + a_P = 1$.
- **Voltage-power droop converters (`:droop`, $k_d > 0$):** $P_{\mathrm{gen},i}(V_i) = P_{0,i} + (V_{0,i} - V_i)/k_d$, clamped via exact active-set complementarity to $[P_{\min,i}, P_{\max,i}]$.

Every converged solution satisfies nodal KCL, nodal power balance, and global energy conservation $\sum P_{\mathrm{gen}} - \sum P_{\mathrm{load}} - \sum P_{\mathrm{shunt}} - \sum P_{\mathrm{loss}} = 0$. Operating points beyond the maximum transferable DC power (voltage-collapse nose point) are detected and reported as `:not_converged` with typed diagnostics.

## 3. Public Example

See `AIMORACases/examples/phasor/dc_power_flow/run_example.jl` for runnable IEEE 14-bus AC linearized and 5-bus multi-voltage physical DC microgrid examples.
