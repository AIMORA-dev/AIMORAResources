# Arc flash screening

This chapter describes model inputs and assumptions. Screening results alone cannot establish safe working conditions or protective equipment requirements.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.ArcFlashScreeningStudy` provides analytical engineering screening for AC and DC arc-flash incident energy and arc-flash boundaries directly coupled to canonical `AIMORA.FaultDuty.FaultDutyResult` and `AIMORA.ProtectionCoordinationStudy.ProtectionClearingResult`.

## Supported Formulations

- **IEEE 1584-2018 Empirical AC Model (0.208–15 kV, 50/60 Hz):** Supports all five electrode configurations (`:VCB`, `:VCBB`, `:HCB`, `:VOA`, `:HOA`), three-voltage-level interpolation (600 V, 2.7 kV, 14.3 kV), low-voltage (< 600 V) arc-voltage scaling, shallow and typical enclosure box-size correction factors (`CF`), exact analytical arc-flash boundary (`AFB`) inversion, and mandatory reduced minimum arcing current sensitivity ($I_{\text{arc,min}} = I_{\text{arc}}(1 - 0.5 \cdot VarCf)$). When an upstream `AbstractProtectionDeviceSpec` is attached, AIMORA evaluates device clearing times at **both** $I_{\text{arc,nom}}$ and $I_{\text{arc,min}}$ so slower tripping at reduced arcing current is captured automatically.
- **Ralph Lee (1982) Theoretical AC Model (> 15 kV):** Closed-form open-air theoretical incident energy $E = 2.142\times 10^6 \, V_{\text{kV}} I_{\text{bf,kA}} t / D_{\text{mm}}^2\;\text{J/cm}^2$ and arc-flash boundary.
- **Ammerman / Doan Maximum-Power DC Model (`:dc_maximum_power`):** Maximum power transfer ($I_{\text{arc}} = 0.5 I_{\text{bf}}$, $V_{\text{arc}} = 0.5 V_{\text{dc}}$, $P_{\text{arc}} = 0.25 V_{\text{dc}} I_{\text{bf}}$) with spherical open-air ($k_{\text{enc}} = 1$) or box-enclosure ($k_{\text{enc}} = 3$) radiation multiplier.
- **Stokes & Oppenlander (1991) Nonlinear DC Series Arc (`:dc_stokes_oppenlander`):** Solves $V_{\text{dc}} - I_{\text{arc}} R_{\text{sys}} - (20 + 0.534\,g_{\text{mm}}) I_{\text{arc}}^{0.12} = 0$ via damped Newton-Raphson with automatic non-sustaining arc detection.

## Explicit Non-Certification Boundary

All outputs declare `conformance_claim = :analytical_implementation` and carry `ARC_FLASH_NON_CERTIFICATION_NOTICE`. Analytical screening results are **not** a statutory PPE assignment, workplace safety certification, or regulatory arc-flash label approval.
