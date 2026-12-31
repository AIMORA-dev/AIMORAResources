# Phasor study scripts

These scripts show how to organize network inputs and request a calculation. They sit outside the [registered case library](https://aimora-dev.github.io/AIMORAResources/generated/case-library/). Check [study availability](https://aimora-dev.github.io/AIMORAResources/generated/availability/) before attempting a run. A script can build a model and return a message that the requested calculation is unavailable.

## Power flow and estimation

- [Balanced AC power flow](balanced_power_flow/run_example.jl)
- [DC and linearized power flow](dc_power_flow/run_example.jl)
- [Load allocation on the IEEE 14-bus network](load_allocation_ieee14/run_example.jl)
- [A day of time-series power flow](qsts_ieee14_24h/run_example.jl)
- [Static state estimation](state_estimation_ieee14/run_example.jl)
- [Dynamic state estimation](dynamic_state_estimation_smib/run_example.jl)
- [Voltage stability and continuation power flow](voltage_stability_ieee14/run_example.jl)
- [Network reduction with retained buses](network_reduction_kundur/run_example.jl)

## Faults, protection and equipment

- [Arc flash screening](arc_flash_screening/run.jl)
- [AC short-circuit duties using ANSI methods](short_circuit_ansi/run.jl)
- [AC short-circuit duties using IEC methods](short_circuit_iec/run.jl)
- [Unbalanced faults](short_circuit_unbalanced/run.jl)
- [DC faults](short_circuit_dc/run.jl)
- [Equipment sizing and thermal aging](equipment_sizing_thermal/run.jl)
- [Fault location](fault_location/run.jl)
- [Protection coordination](protection_coordination/run.jl)

## Dynamics and power quality

- [RMS dynamics](rms_dynamics/run_example.jl)
- [Dynamic network equations](phasor_dae/run_example.jl)
- [Small-signal analysis of a four-machine network](small_signal_kundur/run_example.jl)
- [Harmonics and filter design](harmonic_analysis/run.jl)
- [Regional inertia estimation](inertia_estimation/run_example.jl)
- [Battery frequency response on a 39-bus network](frequency_response_39bus/run_example.jl)
- [Coupled EMT and phasor study](hybrid_emt_phasor/run.jl)
- [FACTS and HVDC controls](facts_hvdc_transmission/run_example.jl)
- [Parameter estimation on a nine-bus network](parameter_identification_ieee9/run_example.jl)

## Planning and operation

- [Optimal power flow and hosting capacity](opf_security_hosting/run.jl)
- [Reliability and uncertainty](reliability_probabilistic/run.jl)
- [Renewables and microgrid operation](renewable_microgrid_compliance/run.jl)
