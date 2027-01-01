# Power system case gallery

[Search all registered cases](https://aimora-dev.github.io/AIMORAResources/generated/case-library/) · [Guided examples](https://aimora-dev.github.io/AIMORAResources/example-catalog/) · [Engineering records](docs/src/benchmark-guide.md)

[Explore capacitor bank switching](https://aimora-dev.github.io/switching/) in a browser. Select a pole, inspect the two terminal voltages and watch the 50 ms event. Download the notebook to change the recording window. The plots use archived simulations. The [case catalog](AIMORACases/examples/catalog.toml) lists requirements for new network runs.

| Study and input | What to inspect | Published evidence |
| --- | --- | --- |
| [Capacitor bank recovery](AIMORACases/examples/classic_emtp/case0007_capacitor_bank_recovery_voltage/) | Read the [pole voltages](https://github.com/AIMORA-dev/.github/blob/main/examples/network.md) after the opening command. Voltage separation alone cannot establish current interruption. | [Data and waveform](AIMORACases/examples/classic_emtp/case0007_capacitor_bank_recovery_voltage/outputs/) |
| [Line reclosing](AIMORACases/examples/emt/line_reclosing_overvoltage/) | Compare 2 pu on an uncharged line, 3 pu with trapped charge and 1 pu with a closing resistor. | [Lesson](https://aimora-dev.github.io/AIMORAResources/generated/line-reclosing/) |
| [Capacitor closing angle](AIMORACases/examples/emt/capacitor_closing_angle/) | Find the best and worst closing instants in 21 runs. | [Lesson](https://aimora-dev.github.io/AIMORAResources/generated/closing-angle/) |
| [Back-to-back capacitor banks](AIMORACases/examples/emt/capacitor_bank_inrush/) | See how four reactor sizes change the inrush current. | [Lesson](https://aimora-dev.github.io/AIMORAResources/generated/bank-inrush/) |
| [Lightning along a line](AIMORACases/examples/emt/lightning_along_towers/) | Compare the insulation voltage at five towers. | [Lesson](https://aimora-dev.github.io/AIMORAResources/generated/tower-surge/) |
| [Series RLC step in AIMORA](AIMORACases/examples/classic_emtp/case0001_series_rlc_step/) | A unit step produces a peak voltage of 1.92395 pu. Compare the damping with the equation in the case notes. | [Summary](AIMORACases/examples/classic_emtp/case0001_series_rlc_step/outputs/summary.md) |
| [Frequency-dependent line](AIMORACases/examples/emt/frequency_dependent_line/) | Compare the time response with the recorded 115 µs travel time. | [Frequency and time traces](AIMORACases/examples/emt/frequency_dependent_line/outputs/) |
| [Three-winding transformer](AIMORACases/examples/emt/transformer_bctran/) | The synthetic case reports exact restart across a run of 1,000 accepted steps. | [Restart record](AIMORACases/examples/emt/transformer_bctran/outputs/summary.md) |
| [Cable impedance](AIMORACases/examples/cable_constants/three_phase_single_layer/) | Read the first propagation mode from 60 to 600 Hz. | [Worked calculation](https://aimora-dev.github.io/AIMORAResources/generated/cable-scan/) |
| [Transformer parameters](AIMORACases/examples/transformer_parameters/) | Inspect the resistance and inductance matrices derived from winding tests. | [Public execution record](https://github.com/AIMORA-dev/.github/blob/1b9b77c/examples/transformers.md) |
| [Capacitor energization](AIMORACases/examples/emt/rlc_energization/) | Locate the first crest at 500 µs and trace the decay. | [Parameters and samples](https://aimora-dev.github.io/AIMORAResources/generated/capacitor-peak/) |

## Corrected records

These entries had input mistakes or were affected by solver faults. Each one was corrected and run again:

- **Input corrected:** classic cases 0008, 0009, 0012 and 0014, the two detailed machine inputs, the switch gallery and the type-16 DC simulator.
- **Needs the matching AIMORA.jl or solver correction:** the four converter cases, user-defined devices and the multirate network.
- **Single-phase machines:** [Types 6 and 7](AIMORACases/examples/emt/universal_machine_type_gallery/#check-the-single-phase-machine-start) include full-duration voltage and current checks. Reproduction requires the corrected automatic initialization.
- **Read the limits:** classic case 0013 gives repeatable peaks, not a repeatable wave shape after about 30 ms.

## Reading the evidence

Check the [public run report](https://aimora-dev.github.io/AIMORAResources/public-case-run/) before executing a script. The [engineering records](https://aimora-dev.github.io/AIMORAResources/benchmark-guide/) describe the scope of each check. Original hardware and solver runtime are unknown where the archive omits them.

For a reproducible comparison, record both revisions, the exact input, initialization, time step, event times, voltage and power bases, output channel and error definition. State whether an independent calculation, an external program or a measured trace supplies the reference. Include processor and runtime details for timing claims.

## Five checks you can repeat without a production license

The [archived waveform report](https://github.com/AIMORA-dev/.github/blob/b5af604/examples/comparisons.md) covers a series RLC circuit, a matched line, a switched divider and two sinusoidal sources. The report links to the exact EMT inputs, which are a separate selection from the examples above. The comparison uses the original timestamps.

For the capacitor voltage, the peak differs from the analytical value by 0.00049 pu. The largest pointwise difference is 0.03091 pu. Use both measures when judging whether a trace answers your engineering question.

To contribute, [explain the switching sample](https://github.com/AIMORA-dev/AIMORAResources/issues/46) or [measure the travelling wave delay](https://github.com/AIMORA-dev/AIMORAResources/issues/47).
