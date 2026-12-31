# Phasor FACTS and HVDC Transmission Corridor Example

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md) · [Independent references](../../../../AIMORAReferenceModels/)

This example exercises dynamic-phasor FACTS and HVDC equipment in `AIMORA.RMSDynamics` on a three-bus synchronous transmission network:

1. Compares shunt `:svc` (`Q ~ V^2`) vs `:statcom` (`Q ~ V`) reactive support under a bus voltage sag.
2. Demonstrates `:tcsc` series power-flow setpoint stepping and bypass (`:facts_block`).
3. Runs `:vsc_hvdc` and `:mmc_hvdc` active-power step and blocking/unblocking transitions with DC-link energy tracking.

Run in open-core or solver-active mode from the workspace root:

```bash
julia AIMORAResources/AIMORACases/examples/phasor/facts_hvdc_transmission/run_example.jl
```
