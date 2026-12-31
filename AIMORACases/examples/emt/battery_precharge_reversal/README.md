# Battery precharge, reversal and grid disturbance

[Case gallery](../../../../GALLERY.md) · [Study guide](../../../../docs/src/study-reference.md) · [Catalog](../../catalog.toml)

This generic instantaneous EMT example connects an 800 V, 50 Ah constant-OCV pack to a 1 mF DC link. The pack resistance is 0.6 Ω, the initial SOC is 0.60, and the temperature boundary is fixed at 25 °C. During precharge the converter is isolated. A 59.4 Ω series precharge resistor limits inrush, and the main contactor closes on the first accepted tick at or above 760 V.

The accepted precharge voltage initializes the grid-connected, two-level switching-detailed converter with a series-L filter, a PLL current controller and a 1 kΩ reference resistor from each DC rail to ground. The case requests −45 kW for charging, then +30 kW for discharge at 60 ms after close. The 400 V line-to-line RMS, 50 Hz grid source falls to 55% of nominal from 100 to 120 ms after close. The default step is 2 µs and the carrier is 10 kHz.

## Run the example

From this example directory, run `make run` with the production solver available on the Julia load path. To choose an output directory from the workspace root, use the direct command below.

```sh
julia AIMORAResources/AIMORACases/examples/emt/battery_precharge_reversal/run.jl ./battery-output
```

## Outputs

In the committed 2 µs output, integrating pack-terminal power from 40 to 60 ms after close gives −643.83 J (charging). From 80 to 100 ms it gives +661.60 J (discharging). A separate 1 µs refinement gives −644.54 J and +660.73 J over the same intervals. The public case uses the native switching backend with capacitor-current event solves and backward-Euler damping after abrupt scheduled commutations.

The case writes `precharge.csv` with DC-link voltage, pack current and contactor state from the start of precharge. The `grid_connected.csv` file tracks battery and converter behavior with time relative to contactor close. Interpret positive pack current and terminal power as battery discharge and negative values as charging. The SOC and stored energy channels include precharge charge removal. Inspect `pack_current.svg` for current reversal and the pack response to the grid disturbance. The converter mode reports controller limiting, while the phase current columns report the sampled instantaneous currents.

Battery checkpoints are trusted local restart files. The reader checks the Engine and Solver source signatures, Julia version, machine target and word size before loading the study. A source change can require a new checkpoint even when the state layout is identical. Resume a frozen binary with its original producer.

The pack and grid parameters are synthetic. The precharge contactor is ideal and the converter is isolated during precharge. The case has no temperature evolution, electrochemical polarization, DC/DC stage or certification claim.
