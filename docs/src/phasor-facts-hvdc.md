# FACTS and HVDC controls

Identify the controlled terminal, regulated quantity and operating limits before applying a disturbance.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.RMSDynamics` provides eight network-coupled dynamic-phasor FACTS and HVDC realizations sharing physical converter ratings, limits, protection, discrete blocking, and tap/setpoint transitions on the sparse hybrid phasor DAE architecture.

## Supported Equipment Families

| Family | Ports | Control & Physics | Limits & Protection |
| --- | --- | --- | --- |
| `:svc` | Shunt (1-port) | Controllable susceptance `B_svc` (`Q = B_svc * V^2`) with anti-windup voltage PI | `[b_min_pu, b_max_pu]`, `:facts_block` / `:facts_unblock` |
| `:statcom` | Shunt (1-port) | Controllable reactive current `I_q` (`Q = I_q * V`) + DC-link voltage dynamics | Circular `i_max_pu`, `:facts_block` / `:facts_unblock` |
| `:tcsc` | Series (2-port) | Controllable series reactance `X_tcsc` regulating line active power flow | `[x_min_pu, x_max_pu]`, bypass on `:facts_block` |
| `:sssc` | Series (2-port) | Quadrature injected series voltage regulating line active power flow | `[-v_ser_max_pu, v_ser_max_pu]`, bypass on `:facts_block` |
| `:upfc` | Series+Shunt (2-port) | Independent series `(V_sd, V_sq)` for `(P_to, Q_to)` + shunt VSC regulating `V_from` & shared DC link | Circular `v_ser_max_pu`, shunt `i_max_pu`, DC-link power balance |
| `:lcc_hvdc` | HVDC (2-port) | Bipolar quasi-steady-state LCC with rectifier `alpha`, inverter `gamma`, converter taps, DC inductance/resistance, exact AC reactive absorption | VDCOL (`v_vdcol_pu`), low-voltage commutation blocking (`v_block_pu`), `:facts_tap_step` |
| `:vsc_hvdc` | HVDC (2-port) | Decoupled `P_from / Q_from / Q_to` and terminal-2 DC-link voltage regulation with switching + DC cable losses | Circular `i_max_pu` at both ends, DC over/under-voltage blocking |
| `:mmc_hvdc` | HVDC (2-port) | Reduced dynamic-phasor MMC extending VSC-HVDC with aggregated arm submodule capacitor energy states (`w_arm1, w_arm2`) and energy-balancing control | Circular `i_max_pu`, total DC + arm stored-energy conservation, DC blocking |

## Discrete Transitions

All eight families expose deterministic discrete transitions via `RMSEventSpec`:

- `:facts_block` / `:facts_unblock`: block converter IGBTs/thyristors or bypass series FACTS.
- `:facts_tap_step`: step converter transformer tap ratio multiplier (`tap_multiplier`, e.g., LCC-HVDC rectifier tap).
- `:facts_setpoint_step`: step active-power (MW) or shunt voltage (pu) setpoint (`delta_setpoint`).

## Modeling Limits

- Dynamic-phasor realizations represent balanced positive-sequence fundamental-frequency envelopes and average converter behavior; sub-cycle PWM switching harmonics, individual MMC submodule capacitor voltage sorting, and asymmetrical single-phase commutation failures require EMT-domain studies.
- Cross-fidelity verification against a three-phase instantaneous-value 60 Hz average-model EMT RK4 reference confirms fundamental active-power and DC-link voltage envelope parity on shared physical parameters.

## Runnable Example

See `AIMORACases/examples/phasor/facts_hvdc_transmission/run_example.jl` for a multi-device transmission corridor study comparing SVC vs STATCOM voltage support, TCSC power-flow regulation, and LCC/VSC/MMC HVDC power transfers and blocking transitions.
