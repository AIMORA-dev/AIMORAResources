# AIMORA examples

| I want to | Start here |
| --- | --- |
| Inspect a breaker waveform in the browser | [Capacitor bank switching](https://aimora-dev.github.io/switching/) |
| Calculate new winding matrices | [Transformer test data](https://aimora-dev.github.io/AIMORAResources/getting-started/#Calculate-transformer-parameters) |
| Work through a calculation step by step | [Guided examples](https://aimora-dev.github.io/AIMORAResources/example-catalog/) |
| Find a network, model or switching event | [Search the case library](https://aimora-dev.github.io/AIMORAResources/generated/case-library/) |
| Inspect the input structure for a phasor study | [Phasor scripts](phasor/) |
| Check equipment data and solver requirements | [Calculation availability](https://aimora-dev.github.io/AIMORAResources/generated/availability/) |

## Use an existing case

Open the case README to find the required inputs, settings and outputs. A `.deck` file holds network data. The `run.jl` file reads those data or defines a model directly. Open the `outputs` folder, when present, for the recorded waveforms and tables.

To run the series RLC network with a configured production EMT solver, work in a copy of the AIMORACases folder and run the following command. It can replace the existing output files.

```bash
make -C examples/emt/rlc_energization run
```

The [public execution record](https://aimora-dev.github.io/AIMORAResources/public-case-run/) lists verified calculations and the two cases that still require compatible runtime modules.

## Find the source

- [Network transients](emt/) and [classic cases](classic_emtp/)
- [Overhead lines](line_constants/), [cables](cable_constants/) and [frequency-dependent network models](line_runtime/)
- [Transformer parameters](transformer_parameters/)
- [Case registry](catalog.toml) and [source coverage](SOURCE_COVERAGE.md)

The registry supplies the case library. Guided exercises can use data from the same cases. Phasor scripts are indexed separately because they have different execution requirements.
