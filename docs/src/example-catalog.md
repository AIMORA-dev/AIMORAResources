# Examples

Explore three electromagnetic transient studies using archived AIMORA simulations. Each lesson includes the circuit or network description, sample data, a script and a plot.

- [![Three breaker pole voltages](generated/breaker-voltage.svg)](generated/breaker-voltage.md) [Capacitor bank switching](generated/breaker-voltage.md) Which pole sees the highest recovery voltage? A one-cycle recording misses the 2.515 pu peak on pole C.

- [![Tower 1 insulator voltage](generated/tower-surge.svg)](generated/tower-surge.md) [Lightning on a 230 kV line](generated/tower-surge.md) Find the voltage across the insulation when both ends of the insulator rise in potential.

- [![Capacitor voltage](generated/capacitor-peak.svg)](generated/capacitor-peak.md) [Capacitor energization](generated/capacitor-peak.md) Why does a 1 pu step drive the capacitor to 1.924 pu? Locate the first crest and follow the decay.

## Explore the effect of resistance

[Simulate a series RLC circuit](generated/rlc-step.md) using the analytical step response. Increase the resistance from 10 Ω to 20 Ω and observe the change in overshoot. This lesson calculates a new response for each set of inputs.

## Learn to read results

| Task | What to check |
| --- | --- |
| [Read a cable impedance scan](generated/cable-scan.md) | Distinguish modal characteristic impedance from cable input impedance. |
| [Measure wave travel time](generated/wave-arrival.md) | Check how the sampling interval limits the arrival time estimate. The archived trace is available while the [network script has an import error](public-case-run.md). |
| [Close a bus tie](generated/tie-switch.md) | Use the equivalent load resistance to explain the new bus voltage. |
| [Calculate line voltage](generated/line-voltage.md) | Subtract two phase voltages at the same instant. |

## Downloads and network models

[Explore capacitor bank switching in your browser](https://aimora-dev.github.io/switching/). Select a pole to see its two terminal voltages, watch the replay or download the Python notebook to change the time window.

[Download all eight lessons](https://aimora-dev.github.io/AIMORAResources/generated/aimora-examples.zip) with scripts, data and plots. Seven scripts process saved samples. To run a network simulation, [browse the case library](generated/case-library.md) and check the [execution requirements](generated/availability.md).
