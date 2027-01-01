# Renewables and microgrids

Specify the connection point, operating mode and disturbance sequence. Record the quantities used to assess the transition between modes.

## Formulation and scope

The method described for `AIMORA.RenewableMicrogridComplianceStudy` covers four coupled renewable and DER engineering capabilities:

1. **Single- and Two-Diode PV Source Physics (`run_pv_source_eval`):** De Soto / IEC 60891 irradiance and cell-temperature scaling with exact Newton-Raphson diode residual closure, series-parallel string aggregation, partial-shading bypass diode clamping, global multi-peak MPP tracking, and inverter AC clipping.
2. **1-RC Electrochemical-Thermal BESS Plant (`run_bess_plant_cycle`):** Coupled 1-RC Thevenin polarization voltage, lumped pack thermal ODE, SoC/voltage/temperature BMS power curtailment, exact electrical port energy conservation, and equivalent-full-cycle SOH degradation.
3. **Microgrid Seamless Islanding & Resynchronization (`run_microgrid_transition`):** Multi-unit Grid-Forming (GFM) virtual-inertia $P$-$f$ / $Q$-$V$ droop sharing with Grid-Following (GFL) PV injection, under-frequency load shedding (UFLS), and secondary frequency restoration resynchronization.
4. **IEEE Std 1547-2018 DER Compliance Screening (`run_der_compliance_screen`):** Clause-level analytical screening against Category II and Category III abnormal voltage and frequency ride-through envelopes and Category B Volt-VAR deadband characteristics, carrying an explicit non-certification notice.

## Scope and Limits

All compliance outputs represent analytical screening (`conformance_claim = :analytical_implementation`) and do not substitute for IEEE 1547.1 / UL 1741 laboratory certification. Independent scientific qualification is required before external compliance claims.
