# Dynamic phasor equations

Separate states that evolve over time from algebraic network quantities. Both sets must satisfy the model at initialization.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

AIMORA provides a sparse hybrid differential-algebraic equation (DAE) kernel and compositional dynamic model interface in `AIMORA.PhasorDAEModelAPI` for dynamic phasor and electromechanical transient simulations.

## Mathematical Formulation

Every dynamic-phasor problem is assembled from composable `AbstractPhasorDAEModel` components into the semi-explicit index-1 hybrid DAE system:

$$M \dot{x} = f(x, y, z, t), \qquad 0 = g(x, y, z, t)$$

where:

- $x \in \mathbb{R}^{n_x}$ are continuous differential states with sparse mass matrix $M$;
- $y \in \mathbb{R}^{n_y}$ are continuous algebraic states governed by instantaneous network or controller constraints $g(x, y, z, t) = 0$;
- $z \in \mathbb{R}^{n_z}$ are discrete mode, limit, breaker, or tap states that mutate only at scheduled events or localized directed zero-crossing root surfaces $r_k(x, y, z, t) = 0$.

## Compositional Model Contract

Models implement `AbstractPhasorDAEModel` and contribute sparse block equations without owning the global DAE solve:

- `model_id(m)` — unique deterministic model identifier;
- `state_inventory(m)` — typed `DAEStateDescriptor` declarations naming differential and algebraic states, units, nominal scales, and physical limits;
- `discrete_state_init(m)` — initial discrete mode vector;
- `mass_triplets!(I, J, V, m, x_off)` — sparse mass matrix contributions;
- `residual!(fx, fy, m, x_loc, y_loc, z_loc, x_glob, y_glob, t)` — differential and algebraic residuals;
- `jacobian_triplets!(triplets, m, x_off, y_off, x_loc, y_loc, z_loc, x_glob, y_glob, t)` — sparse $f_x$, $f_y$, $g_x$, $g_y$ Jacobian blocks;
- `event_surfaces(m)`, `evaluate_event_surface(...)`, and `apply_event_transition!(...)` — directed zero-crossing surfaces (`:rising`, `:falling`, `:both`) with deterministic `(priority, model_idx, surface_idx)` transition ordering.

Reusable built-in primitives include `LinearAlgebraicConstraintModel`, `LimitedLagModel` (with directed upper/lower anti-windup limits), and `ClassicalSwingBusModel`.

## Numerical Integration, Hybrid Events, and Integrity

When an active solver backend advertising `:phasor_dae_kernel` is loaded:

- **Algebraic consistency:** Initial conditions and post-event states restore $g(x, y, z, t^+) = 0$ via sparse Newton iterations; rank-deficient or singular $g_y$ (index $\ge 2$) is explicitly refused with `:algebraic_jacobian_singular`.
- **Sparse integration:** Implicit trapezoidal integration with modified Newton iteration, sparse LU factorization reuse, Armijo backtracking line search, and variable-step Milne local truncation error (LTE) adaptive step control with atomic rollback on step rejection.
- **Post-event damping:** Configurable backward-Euler damping steps (`post_event_be_steps`) suppress trapezoidal ringing immediately after discontinuities.
- **Event chronology:** Scheduled events (`ScheduledDAEEvent`) are hit exactly and sorted deterministically by `(time_s, priority, id)`. Directed zero crossings are localized by bisection to `root_time_tolerance_s`.
- **Checkpointing and signatures:** Every `PhasorDAEProblem` carries a streaming binary SHA-256 `dae_problem_signature` binding all model types, parameters, initial states, events, and settings. `PhasorDAECheckpoint` captures full state, discrete modes, event cursors, and adaptive predictor history with SHA-256 verification for deterministic cold restart.
- **Exact descriptor linearization:** `linearize_phasor_dae` exports sparse $(M, A_{fx}, B_{fy}, C_{gx}, D_{gy})$, checks index-1 nonsingularity of $D_{gy}$, and computes the reduced differential state matrix $A_{\text{red}} = M^{-1}(A_{fx} - B_{fy} D_{gy}^{-1} C_{gx})$.

## Known Boundaries and Limitations

- **Index-1 requirement:** Higher-index DAEs with singular $g_y$ are diagnosed and refused rather than regularized silently.
- **Open-core behavior:** Without an active production solver backend, `run_phasor_dae`, `linearize_phasor_dae`, and `run_phasor_dae_batch` return typed `SolverUnavailableResult` while problem validation, layout assembly, and SHA-256 signature verification remain available.
- **Full network equipment libraries:** Multi-machine synchronous generators, exciters, governors, induction motors, IBRs, and FACTS/HVDC equipment models build directly on this compositional API in subsequent dynamic-phasor modules.

## Example

See `AIMORACases/examples/phasor/phasor_dae/run_example.jl` for an executable SMIB disturbance, anti-windup limit localization, descriptor linearization, and checkpoint cold-restart workflow.
