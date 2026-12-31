# Unit commitment and feeder configuration

Specify the planning horizon, demand and available equipment. Keep changes in generator commitment separate from changes in network topology.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

AIMORA provides deterministic multi-period operational optimization and distribution topology switching through `AIMORA.UnitCommitmentReconfigStudy`:

- **Multi-Period Unit Commitment & Economic Dispatch (`run_unit_commitment`, `run_economic_dispatch`):** Combines quadratic fuel costs, carbon-price emissions, startup/shutdown costs, minimum up/down time chronology, ramp-up/ramp-down limits, spinning reserve margins, battery energy storage state-of-charge chronology (charge/discharge efficiencies and terminal energy targets), and optional DC PTDF network congestion limits. Every unit commitment run reports a mathematically certified Lagrangian Relaxation dual lower bound (`dual_lower_bound`) alongside the feasible integer primal schedule and explicit `optimality_gap_pct`.
- **Distribution Feeder Reconfiguration (`run_feeder_reconfiguration`):** Minimizes three-phase balanced AC $I^2 R$ network losses via Baran–Wu / Civanlar branch-exchange search over exact Forward–Backward Sweep radial power flow, strictly enforcing spanning-forest radiality, bus voltage bounds (`v_min_pu`, `v_max_pu`), conductor ampacity limits (`max_loading_pct`), locked switches, and maximum switching operation counts (`max_switch_operations`).
- **Contingency Service Restoration (`run_service_restoration`):** Isolates a faulted distribution branch and computes a radiality-, voltage-, ampacity-, and crew-budget-compliant tie-switch restoration sequence maximizing priority-weighted restored load (with selective downstream sectionalizing load-shedding when tie-feeder thermal or voltage limits bind).

## Scope & Boundaries

- Unit commitment schedules are deterministic day-ahead/intraday formulations (`conformance_claim = :analytical_implementation`); stochastic reserve pricing and AC optimal power flow unit commitment require dedicated extensions.
- Feeder reconfiguration and service restoration assume balanced three-phase radial/spanning-forest operation; unbalanced four-wire neutral currents, cold-load pickup inrush, and protection re-coordination are evaluated via dedicated studies.
