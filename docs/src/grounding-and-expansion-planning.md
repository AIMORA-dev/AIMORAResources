# Grounding and network expansion

Select the study horizon and network configuration. Grounding and expansion studies require different site data and decision criteria.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.GroundingPlanningStudy` delivers three core substation and system planning capabilities:

- **IEEE Std 80-2013 Substation Grounding Grid Design (`run_substation_grounding`):** Computes surface crushed-rock derating ($C_s$), tolerable 50 kg / 70 kg touch and step potentials, Onderdonk minimum conductor cross-section, DC decrement factor ($D_f$), Sverak grid resistance ($R_g$), Ground Potential Rise (GPR), and IEEE Std 80 mesh ($E_m$) and step ($E_s$) voltages with perimeter ground-rod effectiveness. Accepts direct upstream `AIMORA.FaultDuty.FaultDutyResult` binding.
- **Discrete Capacitor & DER Placement (`run_capacitor_der_placement`):** Selects strictly discrete catalogue shunt capacitor banks and DER units on radial distribution feeders via exact AC Forward–Backward Sweep power flow, minimizing multi-year discounted NPV total cost while enforcing voltage (`v_min_pu`, `v_max_pu`), thermal loading, and CapEx budget constraints.
- **Multi-Year Expansion Planning (`run_expansion_planning`):** Evaluates discrete transmission line and generation capacity expansion portfolios across a multi-year load-growth horizon, selecting optimal build years to minimize discounted CapEx + O&M NPV while enforcing annual reserve margin and DC branch thermal limits.
