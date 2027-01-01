# Examples

[Plot a series RLC response](generated/rlc-step.md) with Julia alone, or [calculate transformer parameters](getting-started.md#Calculate-transformer-parameters) with the public AIMORA package. Both let you change an input and calculate a new result without an account.

The six studies below use recorded data. Open a study to see the inputs, the waveform and the calculation behind the answer.

- [![Three breaker pole voltages](generated/breaker-voltage.svg)](generated/breaker-voltage.md) [Capacitor bank switching](generated/breaker-voltage.md) Which breaker pole sees the highest voltage? Pole C reaches 2.515 pu within the first cycle. Inspect the bus and bank voltages to see why. **Recorded result**

- [![Far-end voltage for three closings](generated/line-reclosing.svg)](generated/line-reclosing.md) [Reclosing a charged line](generated/line-reclosing.md) Why can reclosing triple the voltage? Trapped charge gives 3 pu. A closing resistor cuts it to 1 pu. **Recorded result**

- [![Peak voltage against closing angle](generated/closing-angle.svg)](generated/closing-angle.md) [Choosing a closing angle](generated/closing-angle.md) When should a capacitor breaker close? In 21 runs, the worst instant is 72°, not the voltage peak. **Recorded result**

- [![Inrush current for three reactors](generated/bank-inrush.svg)](generated/bank-inrush.md) [Back-to-back capacitor banks](generated/bank-inrush.md) How large should the reactor be? At 12.47 kV, inrush falls from 12.5 kA to 3.8 kA. **Recorded result**

- [![Insulation voltage at three towers](generated/tower-surge.svg)](generated/tower-surge.md) [Lightning along a 230 kV line](generated/tower-surge.md) Is the next tower at risk? The struck tower sees 34.5 kV per kA. The next sees 10.1. **Recorded result**

- [![Converter phase currents](generated/converter-fault.svg)](generated/converter-fault.md) [Converter during a grid fault](generated/converter-fault.md) What happens when the grid voltage collapses? Current peaks at 1.4 times normal before recovery. **Recorded result**

## Start here

[Simulate a series RLC circuit](generated/rlc-step.md). Change the resistance, run the script again and see how the overshoot changes. **Runs free**

Then compare it with a network simulation of a [capacitor being energized](generated/capacitor-peak.md), where a 1 pu step drives the capacitor to 1.924 pu. **Recorded result**

## What the labels mean

| Label | Meaning |
| :--- | :--- |
| Runs free | The script calculates the answer on your computer. No account or license is needed. |
| Recorded result | The free script reads saved AIMORA results. See [study availability](generated/availability.md) before attempting to reproduce the underlying simulation. |

## How these results are checked

Each of the six studies above compares its result with a hand calculation or an independent circuit model. The lesson page shows the comparison and states what the model leaves out.

## Short exercises

These small exercises practise reading saved data. They contain few samples and are not full studies.

| Exercise | What you practise |
| :--- | :--- |
| [Cable impedance scan](generated/cable-scan.md) | Read four frequencies from a cable calculation. |
| [Wave travel time](generated/wave-arrival.md) | See how the sampling interval limits an arrival time. |
| [Bus tie switching](generated/tie-switch.md) | Explain a new bus voltage using equivalent resistance. |
| [Line-to-line voltage](generated/line-voltage.md) | Subtract two phase voltages at the same instant. |

## Downloads and more cases

[Explore capacitor bank switching in your browser](https://aimora-dev.github.io/switching/), or [download all twelve scripts](https://aimora-dev.github.io/AIMORAResources/generated/aimora-examples.zip) with their data and plots. For other equipment, [search the case library](generated/case-library.md).
