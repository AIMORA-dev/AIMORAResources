# Parameter identification

Estimate model parameters from recorded responses. Select the channels, time window and parameter bounds before fitting the model.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.ParameterIdentificationStudy` provides typed Maximum A Posteriori (MAP) parameter calibration from measured waveforms (`domain = :waveform`) and phasor trajectories (`domain = :phasor`) with physical box bounds, Gaussian priors, event onset alignment, Fisher-information identifiability analysis, posterior covariance and 95% uncertainty intervals, leave-one-event-out cross-validation, and frozen held-out event validation.

## Supported Equipment Families

1. `:line_transformer` — Instantaneous RL waveform calibration `(R, L)` and two-end synchronized phasor Pi-line/transformer calibration `(R, X, B_ch, tap)`.
2. `:zip_dynamic_load` — Composite static ZIP plus Karlsson–Hill exponential-recovery dynamic load calibration `(P0, Q0, z_p, i_p, p_p, T_p, alpha_t, z_q)`.
3. `:ibr_controller` — Grid-following/grid-forming IBR frequency droop, filtered RoCoF, and reactive voltage-droop loop calibration `(k_droop, k_rocof, tau_p, k_v, tau_q)`.
4. `:exciter_governor` — Automatic Voltage Regulator (`Ka, Ta`) and TGOV1 turbine-governor (`droop_r, T1, T2, T3`) controller calibration.
5. `:synchronous_machine` — Terminal-playback swing equation calibration `(H, D)`.
6. `:custom_simulator` — Arbitrary typed forward simulator callback `simulate(theta, obs)` enabling direct full-network coupled `AIMORA.RMSDynamics` parameter calibration.

## Identifiability and Uncertainty Guarantees

- Data Fisher Information Matrix `F_data = J_w' J_w` is separated strictly from prior precision `F_prior = diag(1 / prior_std^2)`.
- Rank-deficient or zero-excitation datasets without regularizing priors are explicitly classified as `:unidentifiable` rather than returning silent ill-conditioned estimates.
- Datasets whose nullspace is only regularized by Gaussian priors are explicitly classified as `:prior_dominated` with per-parameter `prior_fraction` reported.
- Cross-validation folds refit solely on `(K - 1)` training events, and held-out events (`is_held_out = true`) are evaluated strictly on the frozen MAP estimate without refitting.

## Validity Limits and Exclusions

- Posterior covariance and 95% intervals rely on local linearization around the MAP optimum (`H_map^{-1} (s^2 F_data + F_prior) H_map^{-1}`) and assume approximately Gaussian, weakly correlated measurement residuals.
- Parameters resting on an active box boundary (`at_bound[j] != :none`) have truncated local intervals and must not be interpreted as unconstrained interior Gaussian estimates.
- Event alignment aligns scalar time origins across recordings; clock drift, phase-angle wrapping across unsynchronized PMUs, or unmodeled topology changes during a recording require pre-qualification.
