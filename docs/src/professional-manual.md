# Choose a study

The required output determines the study type. For example, a cable parameter calculation gives impedance per unit length. To find the voltage at the far end of an energized cable, you also need its length, termination, source and switching sequence.

## Select the calculation

| Required result | Start with | Prepare |
| --- | --- | --- |
| Instantaneous current or voltage after an event | [Electromagnetic transients](consistent-emt-initialization.md) | Network topology, initial conditions, switching schedule and recording interval |
| Series impedance and shunt admittance | [Line and cable parameters](wideband-line-parameters.md) | Conductor dimensions, positions, materials, soil and frequency range |
| Terminal response of a winding | [Transformers and reactors](transformer-reactor-hierarchy.md) | Winding connections, test data and frequency range |
| Relay action or breaker sequence | [Protection and breakers](emt-protection-breaker.md) | Measurement channels, settings, logic and timing |
| Steady-state bus magnitudes and angles | [Balanced power flow](balanced-power-flow.md) | Bus types, injections, controls, limits and network impedances |

## Select model detail

Use the lowest level of detail that represents the physical effect you need to observe. For instance, a terminal equivalent can represent the external response of a transformer while omitting internal winding stresses. If the required quantity is internal, select a model that exposes it and obtain the corresponding parameters.

## Check availability

Find the study in the [study index](generated/study-catalog.md). Check its status and the [solver requirements](solver-reference.md) for your installation. Some topics document model definitions and planned studies. The [study reference](study-reference.md) explains how to interpret each status.

## Next steps

[Prepare a network study](getting-started.md) · [Select equipment](model-reference.md) · [Find a case](example-catalog.md)
