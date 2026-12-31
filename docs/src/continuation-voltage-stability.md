# Voltage stability

Define a loading direction and follow the operating point as demand increases. Record where a control limit changes the voltage response.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.VoltageStabilityStudy` implements predictor-corrector Continuation Power Flow (CPF), bus Q-V reactive-margin sweeps, Gao–Morison–Kundur reduced-Jacobian V-Q modal weak-bus analysis, and combined static + dynamic voltage-stability assessment (`REQ-PF-CONTINUATION-001`, `REQ-VOLTAGE-STABILITY-001`).

## Governing Formulations

1. **Predictor-Corrector Continuation Power Flow (`run_continuation_power_flow`):**
   Traces the balanced AC power-flow equilibrium manifold $F(\theta, V, \lambda) = 0$ along an arbitrary loading/generation direction $(b_P, b_Q, b_G)$ using sparse tangent prediction and pseudo-arclength Newton correction. Because the augmented Jacobian remains nonsingular at the nose point, CPF smoothly localizes the exact Saddle-Node Bifurcation (SNB) where $d\lambda / ds = 0$ and can continue onto the lower voltage branch.

2. **Reactive Limits and Limit-Induced Bifurcation (LIB):**
   When `enforce_q_limits = true`, generator PV buses crossing $Q_{\max}$ or $Q_{\min}$ are localized by bisection and converted to PQ. If the post-limit tangent oriented into the physically admissible voltage drop reverses $d\lambda/ds < 0$ immediately, the critical point is classified explicitly as `:limit_induced_bifurcation` (distinct from smooth `:saddle_node_bifurcation`). Optional discrete OLTC tap regulation (`OLTCControlSpec`) is supported on the upper branch.

3. **Bus Q-V Reactive Margin (`run_qv_curve`):**
   Sweeps a fictitious synchronous condenser voltage at a target bus while holding real generator reactive limits, locating the exact nose $(V_{\text{crit}}, Q_{\min})$ by golden-section refinement. Positive reactive margin $Q_{\text{margin}} = -Q_{\min} > 0$ with $dQ/dV|_{V_0} > 0$ indicates static reactive adequacy.

4. **Reduced-Jacobian V-Q Modal Analysis (`run_vq_modal_analysis`):**
   Forms the exact Schur complement $J_R = J_{QV} - J_{Q\theta} J_{P\theta}^{-1} J_{PV}$ at a signature-verified `BalancedOperatingPointResult`, reporting ascending eigenvalues $\mu_k$, biorthogonal bus participations, branch reactive-loss participations, generator reactive participations, diagonal sensitivities $\partial V_i / \partial Q_i$, and weakest-bus ranking.

5. **Combined Static and Dynamic Assessment (`assess_voltage_stability`):**
   Combines static CPF margin, V-Q modal stability, Q-V reactive margin, and optional dynamic RMS (`AIMORA.RMSDynamics`) and small-signal (`AIMORA.SmallSignalStudy`) evidence on the exact same operating-point signature, explicitly separating `:static_and_dynamic_stable`, `:static_stable_dynamic_unstable`, `:static_stable`, `:static_marginal`, and `:unstable`.

## Explicit Validity Limits

- Static CPF, Q-V, and V-Q modal studies evaluate balanced positive-sequence steady-state algebraic equilibria; they do not capture sub-second converter trips, motor stalling dynamics, or unbalanced phase collapse without coupled RMS DAE or EMT studies.
- Dynamic evidence must share the exact `BalancedPowerFlowCase` SHA-256 input signature; stale or mismatched operating points are explicitly refused.
