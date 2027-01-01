# Prepare a network study

Start with the quantity you need to report. For a switching study, the voltage across an open breaker and the voltage from a bus to ground answer different questions. Decide where to measure before you select the model.

For a guided exercise, [find the recovery voltage across a breaker](generated/breaker-voltage.md). The exercise uses recorded data and takes you from the three pole voltages to the largest peak.

## Before you begin

Gather the single-line diagram, equipment ratings, operating point and sequence of events. You can inspect the [case library](example-catalog.md) and its recorded results without installing software. To prepare inputs programmatically, follow the [package setup](api.md). Network calculations require a compatible [solver](solver-reference.md).

## 1. Select the study

Use an electromagnetic transient (EMT) study when the waveform within a cycle matters. If you need the impedance of the cable over a frequency range, start with [line and cable parameters](wideband-line-parameters.md). The [study reference](study-reference.md) lists the available calculation paths.

## 2. Define the network

| Input | What to specify | Why it matters |
| --- | --- | --- |
| Source | Voltage, frequency, phase and equivalent impedance | Sets the driving voltage and available current. |
| Connections | Buses, phase order, grounding and switch positions | Determines the conducting paths before the event. |
| Equipment | Electrical parameters, terminal order and units | Determines the sign and scale of each result. |
| Initial state | Stored charge, winding current and operating point | Determines the response immediately after switching. |

Check whether voltage ratings are phase-to-ground or line-to-line and whether they are peak or RMS values. For per-unit quantities, record the base voltage and power.

## 3. Schedule the event

Specify the initial switch position, command time and operating rule. Leave enough time before the command to inspect the initial state. Extend the run until the response of interest has finished.

Choose the integration step to resolve the fastest behavior retained by the model. The output interval controls how much of that behavior appears in a saved waveform. Record both settings.

## 4. Select outputs

For a breaker, record the voltage on each side, pole current and switch state. Use the same terminal order throughout the study. For each phase, the voltage across the pole is

```math
v_{\mathrm{pole}}(t) = v_{\mathrm{bus}}(t) - v_{\mathrm{bank}}(t).
```

Reversing the terminal order changes the sign. Use the absolute value only when the requested result is a magnitude.

## 5. Review the run

Check that the initial values agree with the intended operating point. Locate the command, current interruption and voltage recovery separately. A command time alone cannot establish when a pole stopped carrying current.

Save the case revision, operating conditions, event record, channel units and calculation settings with the report.

## Related topics

[Engineering workflow](professional-workflow.md) · [Initial conditions](consistent-emt-initialization.md) · [Read a breaker record](results-and-reporting.md) · [Troubleshooting](troubleshooting.md)
