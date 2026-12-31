# AIMORA

![AIMORA power system simulation platform and the single-line diagram of the example inverter](https://raw.githubusercontent.com/AIMORA-dev/.github/e84a98a7073f727845ea4060b3dafb0c93cec9b2/profile/platform.svg)

AIMORA is a **power system simulation platform** for engineers studying electromagnetic transients. Build a network from equipment data, specify when an event occurs, and examine the voltages and currents that follow. A study can capture a capacitor bank switching operation, the arrival of a travelling wave or a converter responding to a new power command.

[AIMORA website](https://aimora-dev.github.io/) · [Run your first simulation](getting-started.md) · [Browse example cases](example-catalog.md) · [Check study availability](study-reference.md)

## A first study in converter control

A 1 MVA inverter feeds a balanced 4.16 kV grid through a series filter. At 50 ms the active power command increases from 0.45 to 0.85 pu. The controller briefly delivers more power than requested. The highest recorded sample is **0.86531 pu at 51.30 ms**.

![Active power during the step and a magnified view of the decay toward the 0.85 pu setpoint](https://raw.githubusercontent.com/AIMORA-dev/.github/e84a98a7073f727845ea4060b3dafb0c93cec9b2/profile/response.svg)

The left panel shows the rise. The right panel expands the vertical scale to show the overshoot. Both use selected samples from the same [public data file](https://github.com/AIMORA-dev/AIMORAResources/blob/5c4c791d6bc0278a43962ff109e6b8f85cad67f0/AIMORACases/examples/emt/inverter/outputs/inverter_timeseries.csv). The [worked example](getting-started.md) explains the model assumptions, numerical error and how to repeat the calculation.

## Choose a workflow

| Task | Start with |
| --- | --- |
| Define a network, an event sequence and the channels to record | [Engineering workflow](professional-workflow.md) and [input cards](deck-card-reference.md) |
| Select equipment representations and check their limits | [Models](model-reference.md) and [equipment catalogs](cases-and-catalogs.md) |
| Compare an output with an analytical solution or a historical case | [Numerical evidence](results-and-validation.md) and [case gallery](https://github.com/AIMORA-dev/AIMORAResources/blob/main/GALLERY.md) |
| Trace a result to the original case and settings | [Results and reporting](results-and-reporting.md) |
| Integrate the platform into an existing application | [Architecture](architecture-reference.md) and [public API](api.md) |

## What can I run?

The public package includes the inverter example, project data structures, validation tools and model descriptions. A production solver is required for many network calculations. Use the [study catalog](study-reference.md) for maturity, the [solver reference](solver-reference.md) for available operations and the [access guide](https://github.com/AIMORA-dev/.github/blob/main/ACCESS.md) for research and industry terms.

Historical BPA EMTP calculations serve as external comparisons for selected cases. The scope of the `aimora_bpa_emtp_replacement_v4` regression set is limited to the cases it covers. See [validation](validation.md) for how AIMORA distinguishes a reference comparison from an independently derived solution.

*AIMORA stands for Analytical Integration for Multiphase Overvoltage and Response Analysis.*
