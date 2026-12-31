# Equipment loading and thermal aging

Define the load cycle and ambient conditions. Examine the duration of a thermal excursion as well as the maximum temperature.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.EquipmentSizingThermalStudy` provides multi-constraint electrical cable sizing (`REQ-SIZING-001`, `REQ-CABLE-SIZING-001`) and dynamic transformer thermal & insulation aging assessment (`REQ-TRANSFORMER-SIZING-001`, `REQ-TRANSFORMER-THERMAL-001`).

## Cable Ampacity and Multi-Constraint Sizing

`run_cable_sizing` evaluates every catalogue cable across `1..max_parallel_runs` against three coupled physical constraints plus lifecycle total cost of ownership (installed capital cost plus present-value $I^2 R$ energy losses):

- **IEC 60287-1-1:2023 Ampacity:** Computes steady-state permissible AC current accounting for conductor temperature correction, skin/proximity factors, dielectric loss, sheath/armour loss factors, thermal resistances $T_1 \dots T_4$, and grouping derating.
- **Three-Phase Voltage Drop:** Evaluates AC voltage drop along `length_km` at `power_factor` against `max_voltage_drop_pct`.
- **IEC 60949:1988 Adiabatic Short-Circuit Withstand:** Directly binds upstream `AIMORA.FaultDuty.FaultDutyResult` and `AIMORA.ProtectionCoordinationStudy.ProtectionClearingResult` (with SHA-256 provenance signatures) or explicit `(fault_current_ka, fault_clearing_time_s)` inputs.

## Transformer Dynamic Thermal and Loss-of-Life

`run_transformer_thermal` and `run_transformer_sizing` solve the IEEE Std C57.91-2011 Clause 7 top-oil and winding hot-spot differential equations via exact piecewise-constant exponential integration with IEEE C57.110 harmonic $K$-factor eddy-current stray-loss scaling, computing Arrhenius aging acceleration $F_{\text{AA}}$, equivalent aging factor $F_{\text{EQA}}$, and percent loss of life (`ThermalStateResult`).

## Scope and Limits

The cable model represents steady-state IEC 60287-1-1 ratings (not 2D FEM transient duct-bank thermal fields), and the transformer model follows IEEE C57.91 Clause 7 (not Annex G bottom-oil or moisture-chemistry aging). Independent scientific qualification is required before procurement or asset-life certification.
