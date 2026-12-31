# Regional inertia estimation

Select the disturbance window and measurement region. Keep power and frequency records on the same time base.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.InertiaEstimationStudy` provides typed regional active-power balance and PMU-based inertia estimation workflows supporting both external PMU measurements (`:external_pmu`) and simulated PMU measurements (`:simulated_pmu`), with explicit separation between **physical synchronous inertia** and **apparent effective inertia**.

## Governing Equations and Sign Convention

For a synchronous region on base $S_{\mathrm{base}}$ (MVA) and nominal frequency $f_0$ (Hz, typically 50 or 60 Hz), the regional swing equation for weighted Centre-of-Inertia (COI) per-unit frequency deviation $\Delta f_{\mathrm{pu}}(t) = (f_{\mathrm{COI}}(t) - f_{\mathrm{pre}}) / f_0$ is:

$$2 H_{\mathrm{sync}} \frac{d(\Delta f_{\mathrm{pu}})}{dt} + D_{\mathrm{sync}} \Delta f_{\mathrm{pu}} = \frac{\Delta P_{\mathrm{disturbance}}(t) + \Delta P_{\mathrm{BESS}}(t)}{S_{\mathrm{base}}}$$

- **Active-power sign convention:** $\Delta P_{\mathrm{disturbance}} < 0$ represents a generation trip or load increase (active-power deficit driving $df/dt < 0$); $\Delta P_{\mathrm{BESS}} > 0$ represents fast active-power injection supporting frequency recovery.
- **Physical versus apparent inertia:** When battery fast frequency response (FFR) provides derivative virtual inertia $\Delta P_{\mathrm{vi}} = -K_d \, df/dt$, including measured or reconstructed $\Delta P_{\mathrm{BESS}}(t)$ in the regional balance recovers physical synchronous inertia $H_{\mathrm{sync}}$ (kinetic energy $E_{\mathrm{sync}} = H_{\mathrm{sync}} S_{\mathrm{base}}$ in MW·s). Omitting $\Delta P_{\mathrm{BESS}}(t)$ (`bess_attribution = :omitted`) yields apparent effective inertia $H_{\mathrm{app}} \approx H_{\mathrm{sync}} + \frac{K_d f_0}{2 S_{\mathrm{base}}}$, and the result explicitly sets `inertia_kind = :apparent_effective` with a diagnostic warning.

## Supported Estimation Methods

1. **Disturbance integral-swing (`:disturbance_swing`):** Integrates the regional swing equation via trapezoidal quadrature over the post-event inertial window to avoid noisy numerical differentiation, solving for $(H, D)$ with HAC-consistent standard errors and 95% confidence intervals.
2. **Quadratic frequency fitting (`:quadratic_fit`):** Fits $\Delta f(t) = c_0 + c_1 (t - t_0) + c_2 (t - t_0)^2$ over the initial post-disturbance window and evaluates $H = \Delta P_{\mathrm{step,pu}} f_0 / (2 c_1)$ with analytical Delta-method uncertainty.
3. **ARMAX identification (`:armax`):** Estimates $A(q^{-1}) \Delta f_{\mathrm{pu}}[k] = B(q^{-1}) \Delta P_{\mathrm{net,pu}}[k] + C(q^{-1}) e[k]$ via Extended Least Squares (ELS) across ambient, disturbance, or probing regimes, projecting $(A, B)$ to continuous-time inertia via exact ZOH matrix-logarithm inversion with Delta-method standard errors and innovation whiteness diagnostics.
4. **Active probing cross-spectral transfer function (`:active_probing`):** Evaluates Hann-windowed Welch cross- and auto-spectral densities and magnitude-squared coherence $\gamma^2(f_k)$, regressing $\operatorname{Im}(G(j\omega_k)^{-1}) = 2 H \omega_k$ over high-coherence probing tones.

## BESS Attribution and Held-Out Validation

- **Attribution modes:** `:measured` (uses `balance.p_bess_measured_mw`), `:reconstructed` (reconstructs BESS response from COI frequency and `BESSAttributionModel` step, deadband droop, derivative virtual inertia, saturation, and converter lag), and `:omitted` (quantifies omission bias / apparent inertia).
- **Held-out validation:** `validate_heldout_event(training_result, heldout_case)` runs open-loop simulation of the identified model against an unseen disturbance event and reports frequency RMSE (mHz), nadir error (mHz), nadir-time error (ms), RoCoF error (mHz/s), and $R^2$.

## Scientific Scope and Limitations

This pilot operates on synchronized regional PMU and active-power balance time series (external or synthetic). It does not claim full multi-machine network-coupled RMS simulation (which requires the dynamic phasor DAE stack), proprietary field-data calibration, or grid-code certification.
