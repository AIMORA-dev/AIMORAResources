# Cases and equipment catalogs

A **case** describes a network, its operating conditions and a calculation. A **catalog** stores equipment data you can reuse in different cases. For instance, a transformer rating belongs to the equipment record. The time at which its breaker closes belongs to the case.

## Choose a case

| To study | Open | Look for |
| --- | --- | --- |
| Capacitor energization | [Series RLC circuit](generated/capacitor-peak.md) | The first voltage peak and its time |
| Line energization | [Wave travel](generated/wave-arrival.md) | Sending and receiving voltages |
| Network switching | [Tie switch](generated/tie-switch.md) | The two bus voltages before and after the command |
| Cable parameters | [Frequency scan](generated/cable-scan.md) | Impedance in ohms at each frequency |

## Find the files

1. Open a worked example and choose **Open network case**.
2. Read the case README for the connections, units and initial conditions.
3. Open the `outputs` folder for the recorded CSV data. When available, the SVG file shows the waveform and the summary lists the calculation settings.

To change the network or event schedule, edit a copy of the input and run the model with the required solver. Editing a saved CSV only changes the recorded values.

## Find a specialized model

- [Current and voltage measurement](emt-measurement-chains.md) covers instrument transformers, electronic sensors and sampling.
- [Rotating machines](modern-emt-machine-families.md) covers electrical and mechanical outputs for synchronous and induction machines.
- [Converter controls and filters](extended-vsc-controls-and-filters.md) covers controller settings and filter connections.
- [Variable time steps](dassl-class-variable-step-emt.md) explains how to record output around switching events.

The following commands require the resource packages in your [contributor environment](https://github.com/AIMORA-dev/AIMORAOpenWorkspace).

## Locate a case by name

Use `available_cases()` to list cases and `case_path` to locate the input for a particular case.

```julia
using AIMORACases

AIMORACases.available_cases()
AIMORACases.case_path(:emt_rlc_energization)
```

Cases are grouped by study, and each catalog row records its required product
capabilities and whether the compiled reference can consume it.

## Equipment catalogs

`AIMORACatalogs` stores open, versioned equipment data with common
nameplate fields and separate study facets.

```julia
using AIMORACatalogs

transformer = AIMORACatalogs.asset(:generic_transformer_10mva)
AIMORACatalogs.study_tabs(transformer)
AIMORACatalogs.study_facet(transformer, :power_flow)
```

Manufacturer or commercial data may be published only with recorded
provenance and redistribution permission. Synthetic entries must be labelled,
and no catalog entry implies manufacturer certification.
