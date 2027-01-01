# Engineering records

Choose the engineering quantity you want to examine. Each record links to the model inputs, data and available calculations. A saved waveform lets you inspect the result without repeating the network simulation.

## Transients and equipment

| Study | Quantity to inspect | How to read the record |
| --- | --- | --- |
| [Series RLC switching](generated/capacitor-peak.md) | Capacitor voltage | For the 1.5811 Ω case the recorded peak is 1.92395 pu at 500 µs. The analytical peak is 1.92444 pu. The maximum pointwise difference is 0.03091 pu. [Equation and time grid](https://github.com/AIMORA-dev/.github/blob/b5af604/examples/comparisons.md) |
| [Transmission line](generated/wave-arrival.md) | First load voltage above 0.5 pu | The arrival sample is at 40 µs. The spacing between samples is 20 µs. |
| [Transformer parameters](https://github.com/AIMORA-dev/.github/blob/1b9b77c/examples/transformers.md) | Resistance, inductance, impedance and admittance matrices | Three parameter conversions reproduce six stored matrices at CSV precision. For a terminal disturbance, inspect the [magnetic circuit case](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f93/AIMORACases/examples/emt/transformer_magnetic_equivalent). The event is a fault at 5 ms. An energization study would need a closing angle, initial flux and measured inrush current. |
| [Lightning along the towers](generated/tower-surge.md) | Tower 1 gap voltage per unit of injected current | The [1 A test](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306/AIMORACases/examples/emt/lightning_along_towers) gives a peak magnitude of **34.5 kV/kA** between the ground wire and the outside phase. This linear model excludes flashover. |
| [Classic Case 0012](https://github.com/AIMORA-dev/.github/blob/a940ccf/examples/network.md) | Signed ground-wire to phase voltage at tower 1 | The [archived deck](https://github.com/AIMORA-dev/AIMORAResources/tree/5c4c791/AIMORACases/examples/classic_emtp/case0012_lightning_tower_surge) reports **−34.52588 pu at 0.9996 µs**. Towers 2–4 had open bases. Use only the first 2.1 µs of the archived tower 1 trace. The [corrected deck](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306/AIMORACases/examples/classic_emtp/case0012_lightning_tower_surge) has its own outputs. Retain the terminal order. Converting this record to kV/kA requires a verified voltage base and current normalization. Keep the two records separate. |
| [Cable transient](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f93/AIMORACases/examples/line_runtime/cable) | Receiving voltage and terminal current | The 2 ms record uses a 10 µs step. Inspect the fault between 0.75 and 1.25 ms. The [refinement record](https://github.com/AIMORA-dev/AIMORAResources/blob/f004f93/AIMORACases/examples/line_runtime/cable/outputs/runtime_refinement.csv) lists differences at common time samples. |
| [Circuit breaker](generated/breaker-voltage.md) | Pole voltage following the opening command | The opening command is at 1 ms. The largest recorded magnitude is 2.51504 pu on phase C at 44.45 ms. Current and switch state are needed to identify the interruption time. |

[Which cases ran successfully?](public-case-run.md)

## Other studies

| Study | Public material | Scope |
| --- | --- | --- |
| [Three-phase fault](https://github.com/AIMORA-dev/AIMORAResources/blob/f004f93/AIMORACases/examples/phasor/short_circuit_iec/run.jl) | Industrial network inputs and fault types | The example defines a fault-duty study. A verified time-domain fault-current waveform is still needed. The separate [transmission fault record](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f93/AIMORACases/examples/emt/transmission_fault_switching) ends before the scheduled breaker opening and has unresolved voltage scaling. |
| [Grid-following converter](https://github.com/AIMORA-dev/AIMORA.jl/blob/0f07e36/VERIFICATION.md) | Active and reactive power on a balanced grid | The average-value model omits switching ripple. The record includes time-step sensitivity, assumptions and case revisions. |
| [Multimachine network](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f93/AIMORACases/examples/phasor/small_signal_kundur) | Two-area network with four machines | The example describes a modal study. A reproducible operating point, trajectory and damping estimate would be needed to establish an independent benchmark. |
| [Large network workloads](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f93/AIMORACases/examples/emt/performance_execution_modes) | Matrix sizes, execution modes and residuals | A 100,000-node sparse test describes a linear system. End-to-end EMT timing, memory and scaling require complete network runs on specified hardware. |

## Reproduce a record

1. Open a case and record its input revision, units, initial conditions, time step and event schedule.
2. Select the output channel and its terminal order. Keep the original sample times and base quantities.
3. For a guided exercise, download the script and CSV together from [Examples](example-catalog.md). For a new network calculation, check [solver requirements](generated/availability.md).
4. Report the measured value, its time, the reference method and the largest error over the interval. Identify any missing samples or unresolved units.

Hardware and original run times are unknown for archives that omit them. The time required to read a CSV is separate from network solution time.
