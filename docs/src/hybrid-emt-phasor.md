# Hybrid EMT and phasor simulation

Select the network boundary and the quantities exchanged at its terminals. Specify the time step on each side and the exchange interval.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.HybridEMTPhasorStudy` provides multirate co-simulation coupling a positive-sequence Phasor-DAE external network with a detailed three-phase instantaneous EMT study zone across an explicit Kron-Thevenin electrical boundary.

## Physical Formulation

At every macro communication interval $\Delta t_{\text{macro}}$, the Phasor-DAE subsystem integrates classical synchronous-machine electromechanical swing dynamics coupled to the sparse external network admittance matrix $Y_{\text{ph}}$ and supplies the exact dynamic Kron-Thevenin open-circuit voltage $E_{\text{th}}(\delta)$ and impedance $Z_{\text{th}} = R_{\text{th}} + j X_{\text{th}}$ at `boundary_bus` without duplicating energy sources across the cut.

Inside the EMT zone, the solver integrates $M = \text{substeps\_per\_macro}$ micro-steps of size $h = \Delta t_{\text{macro}} / M$ using three-phase Dommel trapezoidal RL companion models with cached per-phase Cholesky factorizations that refactorize only on timed switching or fault events (`:emt_3ph_fault`, `:emt_slg_fault`, `:emt_fault_clear`, `:emt_load_step`). The Thevenin source phasor is interpolated linearly across micro-steps to avoid zero-order-hold lag.

## Positive-Sequence Extraction and Coupling Modes

- **`:clarke_park`:** Zero-lag instantaneous space-vector demodulation for balanced three-phase faults and electromechanical swings.
- **`:dft_one_cycle`:** Precomputed shift-invariant three-parameter least-squares fundamental demodulation plus Fortescue positive-sequence projection over a one-cycle sliding window, rejecting decaying DC offsets and negative-sequence components during unbalanced single-line-to-ground (SLG) faults even when $1 / (f_0 h)$ is non-integer.
- **`:serial_explicit` vs `:iterative_waveform_relaxation`:** Serial explicit coupling performs one macro exchange per step, whereas iterative waveform relaxation replays the micro-interval from the exact pre-step state until boundary current mismatch satisfies `interface_tol_pu`.

## Interface Continuity, Atomic Rollback, and Cold Restart

Every macro step records exact boundary complex power continuity $|S_{\text{phasor}} - S_{\text{emt}}|$. When `fail_on_interface_exceedance = true` and the residual exceeds `max_allowed_interface_residual_pu`, the solver performs an atomic rollback restoring the complete pre-step Phasor and EMT state (including companion histories, fault conductances, and sliding DFT buffers) with zero state leakage. `HybridCheckpoint` carries a SHA-256 state digest enabling deterministic bit-for-bit cold restart via `resume_hybrid_emt_phasor`.

## Scope and Limits

The current contract models classical synchronous machines in the Phasor-DAE region and balanced/unbalanced RL branches, shunt loads, and shunt faults in the EMT zone. Independent scientific qualification is required before external compliance claims.
