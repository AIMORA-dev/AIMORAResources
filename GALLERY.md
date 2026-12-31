# Power system case gallery

[Search all registered cases](https://aimora-dev.github.io/AIMORAResources/generated/case-library/) · [Guided examples](https://aimora-dev.github.io/AIMORAResources/example-catalog/) · [Engineering records](docs/src/benchmark-guide.md)

Start with the first row to run an example without production access. The remaining rows link to archived evidence that can be inspected without running a solver. A network case may require a licensed backend to repeat. The [case catalog](AIMORACases/examples/catalog.toml) records requirements.

| Study and input | What to inspect | Published evidence |
| --- | --- | --- |
| [01 · Grid-following inverter](AIMORACases/examples/emt/inverter/) | Active power peaks at 0.86531 pu after a step to 0.85 pu. | [Data](AIMORACases/examples/emt/inverter/outputs/inverter_timeseries.csv) · [Analytical checks](https://github.com/AIMORA-dev/AIMORA.jl/blob/main/VERIFICATION.md) |
| [02 · Series RLC step](AIMORACases/examples/classic_emtp/case0001_series_rlc_step/) | A unit step produces a peak voltage of 1.92395 pu. Compare the damping with the equation in the case notes. | [Summary](AIMORACases/examples/classic_emtp/case0001_series_rlc_step/outputs/summary.md) |
| [03 · Parallel RLC discharge](AIMORACases/examples/classic_emtp/case0002_parallel_rlc_discharge/) | Inspect the initially charged capacitor over 1,001 samples at 10 µs. | [Data and waveform](AIMORACases/examples/classic_emtp/case0002_parallel_rlc_discharge/outputs/) |
| [04 · Capacitor bank recovery](AIMORACases/examples/classic_emtp/case0007_capacitor_bank_recovery_voltage/) | Read the [pole voltages](https://github.com/AIMORA-dev/.github/blob/main/examples/network.md) after the opening command. Voltage separation alone cannot establish current interruption. | [Data and waveform](AIMORACases/examples/classic_emtp/case0007_capacitor_bank_recovery_voltage/outputs/) |
| [05 · Back-to-back capacitor banks](AIMORACases/examples/classic_emtp/case0008_back_to_back_capacitor_banks/) | Inspect the oscillation immediately after closing. The deck step is 10 µs. | [Data and waveform](AIMORACases/examples/classic_emtp/case0008_back_to_back_capacitor_banks/outputs/) |
| [06 · Capacitor restrike](AIMORACases/examples/classic_emtp/case0009_capacitor_restrike/) | Relate the voltage excursions to the repeated switching events. | [Data and waveform](AIMORACases/examples/classic_emtp/case0009_capacitor_restrike/outputs/) |
| [07 · Lightning at a tower](AIMORACases/examples/classic_emtp/case0012_lightning_tower_surge/) | Follow surge arrivals across the 18-node model at a 10.2 ns time step. | [Data and waveform](AIMORACases/examples/classic_emtp/case0012_lightning_tower_surge/outputs/) |
| [08 · Frequency-dependent line](AIMORACases/examples/emt/frequency_dependent_line/) | Compare the time response with the recorded 115 µs travel time. | [Frequency and time traces](AIMORACases/examples/emt/frequency_dependent_line/outputs/) |
| [09 · Three-winding transformer](AIMORACases/examples/emt/transformer_bctran/) | The synthetic case reports exact restart across a run of 1,000 accepted steps. | [Restart record](AIMORACases/examples/emt/transformer_bctran/outputs/summary.md) |
| [10 · Transmission fault](AIMORACases/examples/emt/transmission_fault_switching/) | The trace ends at 9.99 ms, before the 20 ms breaker opening. Check the window before interpreting clearing behavior. | [Schedule and limits](AIMORACases/examples/emt/transmission_fault_switching/outputs/summary.md) |

## Reading the evidence

![Active power in the public inverter case](https://raw.githubusercontent.com/AIMORA-dev/.github/e84a98a7073f727845ea4060b3dafb0c93cec9b2/profile/response.svg)

The first case has a [public reproduction and closed-form comparison](https://github.com/AIMORA-dev/AIMORA.jl/actions/runs/52977365579). The other entries describe [archived cases at revision 5c4c791](https://github.com/AIMORA-dev/AIMORAResources/tree/5c4c791d6bc0278a43962ff109e6b8f85cad67f0/AIMORACases/examples). Recorded waveforms alone do not establish numerical accuracy. Check channel definitions and base quantities before comparing cases. In particular, the transmission fault summary reports an unusually large voltage. Its scaling needs review before quantitative use.

For a reproducible comparison, record both revisions, the exact input, initialization, time step, event times, voltage and power bases, output channel and error definition. State whether an independent calculation, an external program or a measured trace supplies the reference. Include processor and runtime details for timing claims.

## Five checks you can repeat without a production license

The [archived waveform report](https://github.com/AIMORA-dev/.github/blob/b5af604/examples/comparisons.md) covers a series RLC circuit, a matched line, a switched divider and two sinusoidal sources. The report links to the exact EMT inputs, which are a separate selection from the ten examples above. The comparison uses the original timestamps.

For the capacitor voltage, the peak differs from the analytical value by 0.00049 pu. The largest pointwise difference is 0.03091 pu. Use both measures when judging whether a trace answers your engineering question.

To contribute, [explain the switching sample](https://github.com/AIMORA-dev/AIMORAResources/issues/46) or [measure the travelling wave delay](https://github.com/AIMORA-dev/AIMORAResources/issues/47).
