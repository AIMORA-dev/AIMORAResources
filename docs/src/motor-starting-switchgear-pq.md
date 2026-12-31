# Motor starting and power quality

Trace the motor current and bus voltage through acceleration. Note both the depth of the voltage dip and how long it lasts.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.MotorStartingPowerQualityStudy` provides three integrated industrial engineering workflows:

- **Induction Motor Starting (`run_motor_starting`):** Couples single- or double-cage Steinmetz motor models to a Thevenin supply bus and parallel static plant load with RK4 mechanical swing integration (`2H dw/dt = Te - Tm`), supporting Direct-On-Line (DOL), Star-Delta (`Y-Δ`), Autotransformer, Current-Limited Soft Starter, Series Reactor, and Constant-V/f VFD starting methods. Reports acceleration time, bus voltage dip, breakdown torque, locked-rotor current/torque, stall detection, and rotor starting $I^2 t$ thermal margin.
- **Switchgear Making/Breaking/TRV Duty Audit (`run_switchgear_duty_audit`):** Directly consumes canonical `AIMORA.FaultDuty.FaultDutyResult` outputs to verify IEC 62271-100 symmetrical interrupting, asymmetrical breaking at contact parting, peak making, short-time thermal withstand ($I_{\text{th}}^2 t$), and 2-parameter single-frequency RLC Transient Recovery Voltage (TRV $u_c$ and RRRV) envelopes.
- **Unified Power Quality Analytics (`run_power_quality_analysis`):** Performs IEC 61000-4-30 half-cycle sliding 1-cycle RMS sag/swell/interruption detection, IEEE 1159 duration classification, SEMI F47 & ITIC ride-through screening, exact Fortescue negative/zero-sequence unbalance (`VUF`, EN 50160 `2.0%` check) and NEMA `PVUR`, and IEC 61000-4-15 lamp-eye-brain analytical flicker severity ($P_{\text{st}}$) screening (`conformance_claim = :analytical_implementation`).
