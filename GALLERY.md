# Power system case gallery

[Search all registered cases](https://aimora-dev.github.io/AIMORAResources/generated/case-library/) · [Guided examples](https://aimora-dev.github.io/AIMORAResources/example-catalog/) · [Engineering records](docs/src/benchmark-guide.md)

[Explore capacitor bank switching](https://aimora-dev.github.io/switching/) in a browser. Select a pole, inspect the two terminal voltages and watch the 50 ms event. Download the notebook to change the recording window. The plots use archived simulations. The [case catalog](AIMORACases/examples/catalog.toml) lists requirements for new network runs.

| Study and input | What to inspect | Published evidence |
| --- | --- | --- |
| [Capacitor bank recovery](AIMORACases/examples/classic_emtp/case0007_capacitor_bank_recovery_voltage/) | Read the [pole voltages](https://github.com/AIMORA-dev/.github/blob/main/examples/network.md) after the opening command. Voltage separation alone cannot establish current interruption. | [Data and waveform](AIMORACases/examples/classic_emtp/case0007_capacitor_bank_recovery_voltage/outputs/) |
| [Lightning at a tower](AIMORACases/examples/classic_emtp/case0012_lightning_tower_surge/) | Follow surge arrivals across the 18-node model at a 10.2 ns time step. | [Data and waveform](AIMORACases/examples/classic_emtp/case0012_lightning_tower_surge/outputs/) |
| [Series RLC step](AIMORACases/examples/classic_emtp/case0001_series_rlc_step/) | A unit step produces a peak voltage of 1.92395 pu. Compare the damping with the equation in the case notes. | [Summary](AIMORACases/examples/classic_emtp/case0001_series_rlc_step/outputs/summary.md) |
| [Back-to-back capacitor banks](AIMORACases/examples/classic_emtp/case0008_back_to_back_capacitor_banks/) | Inspect the oscillation immediately after closing. The deck step is 10 µs. | [Data and waveform](AIMORACases/examples/classic_emtp/case0008_back_to_back_capacitor_banks/outputs/) |
| [Capacitor restrike](AIMORACases/examples/classic_emtp/case0009_capacitor_restrike/) | Relate the voltage excursions to the repeated switching events. | [Data and waveform](AIMORACases/examples/classic_emtp/case0009_capacitor_restrike/outputs/) |
| [Frequency-dependent line](AIMORACases/examples/emt/frequency_dependent_line/) | Compare the time response with the recorded 115 µs travel time. | [Frequency and time traces](AIMORACases/examples/emt/frequency_dependent_line/outputs/) |
| [Three-winding transformer](AIMORACases/examples/emt/transformer_bctran/) | The synthetic case reports exact restart across a run of 1,000 accepted steps. | [Restart record](AIMORACases/examples/emt/transformer_bctran/outputs/summary.md) |
| [Cable impedance](AIMORACases/examples/cable_constants/three_phase_single_layer/) | Read the first propagation mode from 60 to 600 Hz. | [Worked calculation](https://aimora-dev.github.io/AIMORAResources/generated/cable-scan/) |
| [Transformer parameters](AIMORACases/examples/transformer_parameters/) | Inspect the resistance and inductance matrices derived from winding tests. | [Public execution record](https://github.com/AIMORA-dev/.github/blob/1b9b77c/examples/transformers.md) |
| [Capacitor energization](AIMORACases/examples/emt/rlc_energization/) | Locate the first crest at 500 µs and trace the decay. | [Parameters and samples](https://aimora-dev.github.io/AIMORAResources/generated/capacitor-peak/) |

## Records under review

- [Parallel discharge](AIMORACases/examples/classic_emtp/case0002_parallel_rlc_discharge/) has an unresolved [timing and waveform discrepancy](https://github.com/AIMORA-dev/.github/blob/a940ccf/examples/network.md). The first recorded departure occurs 20 µs after the command.
- [Transmission fault](AIMORACases/examples/emt/transmission_fault_switching/) ends at 9.99 ms before the scheduled 20 ms breaker opening. Voltage scaling also needs review. This trace cannot show fault clearing.

## Reading the evidence

Check the [public run report](https://aimora-dev.github.io/AIMORAResources/public-case-run/) before executing a script. The [engineering records](https://aimora-dev.github.io/AIMORAResources/benchmark-guide/) describe the scope of each check. Original hardware and solver runtime are unknown where the archive omits them.

For a reproducible comparison, record both revisions, the exact input, initialization, time step, event times, voltage and power bases, output channel and error definition. State whether an independent calculation, an external program or a measured trace supplies the reference. Include processor and runtime details for timing claims.

## Five checks you can repeat without a production license

The [archived waveform report](https://github.com/AIMORA-dev/.github/blob/b5af604/examples/comparisons.md) covers a series RLC circuit, a matched line, a switched divider and two sinusoidal sources. The report links to the exact EMT inputs, which are a separate selection from the ten examples above. The comparison uses the original timestamps.

For the capacitor voltage, the peak differs from the analytical value by 0.00049 pu. The largest pointwise difference is 0.03091 pu. Use both measures when judging whether a trace answers your engineering question.

To contribute, [explain the switching sample](https://github.com/AIMORA-dev/AIMORAResources/issues/46) or [measure the travelling wave delay](https://github.com/AIMORA-dev/AIMORAResources/issues/47).
