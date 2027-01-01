# Semiconductors

Add effects such as recovered charge, tail current, switching energy and heating to a basic semiconductor switch.

## Technical overview

AIMORA extends the existing `PowerSemiconductorSwitch` owner with explicitly selected generic fidelity components. The unextended diode, thyristor, IGBT, and MOSFET constructors retain their existing ten-channel trace and piecewise-linear behavior.

## Admitted components

The public engine can compose recovered minority-carrier charge, continuous nonlinear junction charge, exponential turn-off tail current, deterministic switching-event energy tables, passive one-through-eight-stage Cauer thermal state, bidirectional TRIAC latching, and gate-turn-off thyristor refusal policy. Each component owns typed SI parameters, provenance, uncertainty, and a bounded validity domain.

Recovered charge uses the accepted backward-Euler balance

```math
q_n = \max\!\left(0, \frac{q_{n-1}+\Delta t\,i_d}{1+\Delta t/\tau}\right).
```

The nonlinear junction satisfies `dq/dv = C(v) > 0`. Backward Euler uses `i_n = (q_n - q_{n-1}) / h`. Trapezoidal integration uses `i_n = 2(q_n - q_{n-1}) / h - i_{n-1}` with the previous accepted displacement current. Turn-off tail current is nonnegative and decays exponentially to its declared cutoff. Switching energy is trilinearly interpolated without extrapolation and is deposited once after an accepted event. The Cauer network has strictly positive thermal resistance and capacitance and rejects heat to a declared ambient temperature.

The electrical loss history and Cauer ladder receive the same accepted continuous channel and active-tail heat. Smooth trapezoidal steps average the accepted endpoint powers. Backward-Euler substeps use right-end power. The Cauer step uses the interval-average heat input and retains the instantaneous endpoint loss in its state. A switching-energy impulse is evaluated at the temperature immediately before the event and deposited separately at that boundary. Junction storage and numerical companion work remain separate from heat.

## Runtime ownership and state

An extended switch is passed to the nonlinear-device list and must not simultaneously appear in the linear element list. The private solver prepares one exact candidate time, timestep, and integration method before residual/Jacobian evaluation. Trial evaluation is non-mutating. Charge, tail, event energy, loss, temperature, and history state change only after the coupled network solution is accepted; a failed acceptance restores the complete transaction.

`power_semiconductor_extended_state` reports selected components, conduction direction, GTO disposition, recovered charge/current, nonlinear capacitance/charge/displacement current/stored energy, tail state, event and cumulative energies, thermal temperatures, ambient heat flow, and stored thermal energy. Baseline trace channels and `PowerSemiconductorTerminalState` remain unchanged.

## Provenance and uncertainty

Generic parameters must name a source, SI units, transformation, uncertainty or explicit unknown, validity domain, and physical parameter nature. A manufacturer name is unavailable without lawful, versioned device evidence. Energy tables refuse coordinates outside their axes. Junction and thermal state refuse their declared voltage or temperature domains. A declared compact schema is hash-, version-, licence-, and redistribution-bound and is not an arbitrary SPICE, HDL, encrypted, or proprietary model loader.

## Public case

`AIMORACases` case `emt_extended_semiconductor_commutation` reads the generic diode EMT facet from `AIMORACatalogs` and uses it to construct the recovered diode and its junction, event-table axes, and thermal ladder. The coupled exercise connects that diode to a gated IGBT through finite conductance and verifies exact replay from live recovered charge and turn-off tail. Accepted traces include signed port currents, charge and displacement, event counts, switching energies, and both thermal stage temperatures. Public users can inspect the contracts, parameters, independent reference equations, and results; production execution requires an explicitly activated private backend.

## Limits

This capability does not establish manufacturer prediction, arbitrary compact-model compatibility, drift-diffusion or spatial device physics, destructive failure, ageing or lifetime, protected-standard conformance, ATP/PSCAD equivalence, or certification. A generic parameter set cannot inherit any of those claims. Bridge and converter family qualification remains separate.
