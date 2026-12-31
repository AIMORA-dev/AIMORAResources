# Small-signal stability

Identify oscillation frequencies, damping and participating states around an operating point. A change in the operating point can change the modes.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.SmallSignalStudy` performs descriptor-system small-signal stability and modal analysis on the exact same accepted `AIMORA.RMSDynamics` or `AIMORA.PhasorDAEModelAPI` equilibrium without re-formulating equipment equations.

## Mathematical Formulation

Starting from the index-1 hybrid phasor DAE linearized at `(x0, y0, z0, t0)`:

- Differential block: `M * d(dx)/dt = J_x * dx + J_y * dy + B_u * du`
- Algebraic block: `0 = G_x * dx + G_y * dy`

When `G_y` is nonsingular (index-1), sparse LU elimination yields the exact reduced state matrix `A_sys = M^{-1} (J_x - J_y G_y^{-1} G_x)` and algebraic reconstruction map `K_yx = -G_y^{-1} G_x` (`dy = K_yx * dx`). Higher-index / singular `G_y` equilibria are explicitly refused with `:algebraic_jacobian_singular`.

## Outputs

- **Eigenvalues, Frequency, and Damping:** `lambda_i = sigma_i + j * omega_i`, oscillation frequency `f_i = |omega_i| / (2*pi)`, and damping ratio `zeta_i = -sigma_i / |lambda_i|`.
- **Biorthogonal Eigenvectors & Participation Factors:** unit-norm right eigenvectors `V`, biorthogonal left eigenvectors `W` (`W^T * V = I`), exact complex participation factors `P_ki = v_ki * w_ki` (`sum_k P_ki = 1`), and subsystem controller participation breakdowns (`:rotor_swing`, `:machine_flux`, `:exciter_avr`, `:governor`, `:pss`, `:motor`, `:ibr_bess`, `:facts_hvdc`).
- **Mode Shapes:** normalized complex machine speed/angle phasors (`extract_electromechanical_mode_shape`) plus algebraic bus voltage mode shapes `V_y = K_yx * V`.
- **Transfer Residues & Sensitivities:** modal controllability `W^T * B`, observability `C * V`, residues `R_i = (C * v_i)(w_i^T * B)` (`compute_modal_residues`), and exact first-order eigenvalue sensitivities `d(lambda_i)/dp = w_i^T (dA/dp) v_i` (`compute_eigenvalue_sensitivity`).
- **Nonlinear Small-Perturbation Cross-Check:** `compare_linear_vs_nonlinear_small_perturbation` compares the exact matrix-exponential linearized response against the full nonlinear `AIMORA.RMSDynamics` trajectory.

## Runnable Example

See `AIMORACases/examples/phasor/small_signal_kundur/run_example.jl` for the Kundur 2-area 4-machine 11-bus inter-area mode study (mode shapes, PSS stabilization, controller participation, and linearized vs nonlinear small-perturbation comparison).
