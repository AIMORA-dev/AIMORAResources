# Optimal power flow and hosting capacity

Define the operating limits and contingencies. Identify the first constraint that restricts additional generation or load.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.OPFSecurityHostingStudy` unifies three planning and operational phasor analysis workflows over a shared canonical `OPFNetworkCase`:

- **DC Optimal Power Flow (`run_dc_opf` -> `EconomicScheduleResult`):** Convex quadratic DC-OPF solved via a sparse primal-dual Mehrotra predictor-corrector interior-point method, reporting optimal dispatch, nodal Locational Marginal Prices (LMPs), branch congestion shadow prices, primal/dual KKT residuals, duality gap, and typed `:infeasible` diagnostics.
- **AC Optimal Power Flow (`run_ac_opf` -> `EconomicScheduleResult`):** Full nonlinear polar AC-OPF solved via a sparse primal-dual interior-point method with exact analytical Jacobian and Lagrangian Hessian, supporting both economic cost minimization and active-power loss minimization subject to exact AC power balance, bus voltage limits, generator P/Q capability bounds, and quadratic apparent-power branch thermal limits $|S_{ij}|^2 \le S_{\max}^2$.
- **N-1 & N-k Contingency Security (`run_contingency_security` -> `ContingencySecurityResult`):** Sparse single-factorization LODF N-1 screening (and sparse post-outage $B_{\text{dc}}$ for N-k) with exact network connectivity/islanding detection, followed by ranked full AC Newton-Raphson verification of post-contingency thermal loading and emergency bus voltages.
- **DER Hosting Capacity (`run_hosting_capacity` -> `HostingCapacityResult`):** Full nonlinear AC Newton-Raphson bisection at minimum-load conditions checking overvoltage, voltage-rise, thermal-overload, and short-circuit fault-current ceiling constraints to report exact per-bus `max_der_mw` and the binding physical limit.

## Validity Limits

All formulations declare `conformance_claim = :analytical_implementation`. DC-OPF is a linearized lossless approximation; nonconvex AC-OPF certifies KKT local optimality rather than a global optimality proof; static contingency and hosting analyses do not substitute for transient stability (`RMSDynamicsStudy`) or EMT escalation when dynamic limits govern.
