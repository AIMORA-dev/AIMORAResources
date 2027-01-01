# Examples

[Calculate transformer parameters](getting-started.md#Calculate-transformer-parameters) with AIMORA. Change a measured loss and read the new winding matrices. No account is required.

**Recorded result** means you are reading saved AIMORA output. Moving a cursor or plotting another channel uses the same run. Independent checks help interpret the data.

[Series RLC energization](generated/capacitor-peak.md) shows how the capacitor voltage rises above the applied step.

The six studies below use recorded data. Open a study to see the inputs, the waveform and the calculation behind the answer.

- [![Three breaker pole voltages](generated/breaker-voltage.svg)](generated/breaker-voltage.md) [Capacitor bank switching](generated/breaker-voltage.md) Which breaker pole sees the highest voltage? Pole C reaches 2.515 pu within the first cycle. Inspect the bus and bank voltages to see why. **Recorded result**

- [![Far-end voltage for three closings](generated/line-reclosing.svg)](generated/line-reclosing.md) [Reclosing a charged line](generated/line-reclosing.md) Why can reclosing triple the voltage? Trapped charge gives 3 pu. A closing resistor cuts it to 1 pu. **Recorded result**

- [![Peak voltage against closing angle](generated/closing-angle.svg)](generated/closing-angle.md) [Choosing a closing angle](generated/closing-angle.md) When should a capacitor breaker close? In 21 runs, the worst instant is 72°, not the voltage peak. **Recorded result**

- [![Inrush current for three reactors](generated/bank-inrush.svg)](generated/bank-inrush.md) [Back-to-back capacitor banks](generated/bank-inrush.md) Increasing the reactor from 25 to 500 µH reduces the peak from 1.227 to 0.376 A/V. **Recorded result**

- [![Insulation voltage at three towers](generated/tower-surge.svg)](generated/tower-surge.md) [Lightning along a 230 kV line](generated/tower-surge.md) Is the next tower at risk? The struck tower sees 34.5 kV per kA. The next sees 10.1. **Recorded result**

- [![Converter phase currents](generated/converter-fault.svg)](generated/converter-fault.md) [Converter during a grid fault](generated/converter-fault.md) What happens when the grid voltage collapses? Current peaks at 1.4 times normal before recovery. **Recorded result**

## Reading an AIMORA study

The [capacitor energization study](generated/capacitor-peak.md) records the response of an AIMORA network. Inspect the first peak and the time step used to capture it. The data viewers read existing samples. A new network run requires a supported licensed installation.

## Short exercises

These small exercises practise reading saved data. They contain few samples and are not full studies.

| Exercise | What you practise |
| :--- | :--- |
| [Cable impedance scan](generated/cable-scan.md) | Read four frequencies from a cable calculation. |
| [Wave travel time](generated/wave-arrival.md) | See how the sampling interval limits an arrival time. |
| [Bus tie switching](generated/tie-switch.md) | Explain a new bus voltage using equivalent resistance. |
| [Line-to-line voltage](generated/line-voltage.md) | Subtract two phase voltages at the same instant. |

## Downloads and more cases

[Explore capacitor bank switching in your browser](https://aimora-dev.github.io/switching/), or [download the transformer calculation and eleven recorded studies](https://aimora-dev.github.io/AIMORAResources/generated/aimora-examples.zip) with their data and plots. For other equipment, [search the case library](generated/case-library.md).
