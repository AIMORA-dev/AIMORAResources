# Balanced AC power flow

Use a positive-sequence model to find steady-state bus voltages, branch flows and losses. Specify the reference bus, load demand and generator limits for each island.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.BalancedPowerFlow` defines the inputs for radial and meshed networks. The model uses a common power base, a voltage base at each bus and a positive-sequence representation. The operating point is represented by `BalancedOperatingPointResult`.

## Supported Capabilities

- **Bus & generator controls:** `:slack`, `:pv`, `:pq`, multi-generator buses, active-set reactive power limits (`[q_min_mvar, q_max_mvar]`) with PV↔PQ switching and voltage-restoration release, and distributed slack participation (`slack_weight`).
- **Topology & apparatus:** General meshed and radial networks, multiple electrical islands, $\pi$-model transmission lines and cables, two-winding off-nominal tap and phase-shifting transformers (`a = tap_ratio * exp(j * shift_rad)` on `from_bus`), fixed bus shunts (`g_mw`, capacitive `b_mvar`), constant-power / constant-current / constant-impedance (ZIP) loads, and ideal zero-impedance closed breakers solved via exact supernode contraction and leaf-peeling KCL current recovery without any small-impedance proxy.
- **Physical SI helpers:** `cable_branch_from_si` and `transformer_branch_from_si` provide exact SI-to-pu conversion consistent with AIMORA’s distribution feeder conventions.
- **Solver methods:**
  1. `:newton_raphson` (default): Sparse analytical polar Newton-Raphson with Armijo backtracking damping.
  2. `:fast_decoupled_xb`: Stott-Alsac Fast Decoupled Load Flow (XB) reusing constant sparse LU factorizations verified against the exact nonlinear AC power-balance residuals.

## Equations and Sign Conventions

On system three-phase base $S_{\mathrm{base}}$ (`base_mva`) and bus line-to-line RMS base $V_{\mathrm{nom},i}$ (`nominal_kv`):

- Complex branch admittance matrix for branch $k=(i,j)$ with series admittance $y_s = (r + jx)^{-1}$, charging $y_{\mathrm{sh}} = j b_{\mathrm{ch}}/2$, magnetizing shunt $y_m = g_m + j b_m$, and complex tap $a = \tau e^{j\phi}$:
  $$Y_{ff} = \frac{y_s + y_{\mathrm{sh}}}{\tau^2} + y_m, \quad Y_{ft} = -\frac{y_s}{a^*}, \quad Y_{tf} = -\frac{y_s}{a}, \quad Y_{tt} = y_s + y_{\mathrm{sh}}.$$
- Nodal balance: $\tilde{S}_{\mathrm{calc},i} = \tilde{V}_i (\mathbf{Y}_{\mathrm{bus}} \tilde{\mathbf{V}})_i^* = (P_{\mathrm{gen},i} - P_{\mathrm{load},i}(V_i)) + j(Q_{\mathrm{gen},i} - Q_{\mathrm{load},i}(V_i))$.
- Positive $Q_{\mathrm{load}}$ is inductive demand; positive $B_{\mathrm{shunt}}$ is capacitive reactive injection.

## Validity Boundaries and Exclusions

This study solves balanced three-phase fundamental-frequency sinusoidal steady state. Phase unbalance, explicit neutral conductors, harmonics, and dynamic electromechanical transients belong to `REQ-PF-UNBALANCED-001`, harmonic studies, and `REQ-RMS-DYNAMICS-001`.

## Public Example

See `AIMORACases/examples/phasor/balanced_power_flow/run_example.jl` for runnable IEEE 14-bus (Newton-Raphson & Fast Decoupled XB) and SI radial feeder examples.
