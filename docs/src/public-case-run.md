# Public case execution record

## Current results

Eleven AIMORA examples have completed public runs across two checks. The [follow-up regression](https://github.com/AIMORA-dev/AIMORAResources/actions/runs/53220269915) ran four previously blocked scripts. The [current regression workflow](https://github.com/AIMORA-dev/AIMORAResources/blob/main/.github/workflows/public-inputs.yml) selects the [AIMORA.StudyTools package revision](https://github.com/AIMORA-dev/AIMORA.jl/tree/073d4e04f10925e49b6906a782bc0399a999839b) for subsequent checks. Each started in an empty output folder. The test matched headers and 926 rows across seven CSV files with a relative tolerance of `1e-9` and an absolute tolerance of `1e-12`. These checks establish repeatability against archived examples.

| Updated example | Verified output |
| --- | --- |
| `emt_fault_equivalent_fitting` | Admittance matrix and fault equivalent fit |
| `emt_nonlinear_characteristic_gallery` | Saturation, hysteresis and zinc oxide characteristics |
| `emt_source_waveform_gallery` | Seven waveform channels over 801 samples |
| `emt_tabulated_and_analytic_sources` | Tabulated and analytic source values over 81 samples |

The line and machine scripts still require runtime modules. The follow-up verified that both stop without producing files when those modules are absent. Licensed execution is unverified. Their original public catalog flags alone do not establish availability.

## Initial run

This audit retains every tested script. Seven completed scripts use AIMORA. The eighth, `emt_performance_execution_modes`, solves a matrix independently and is excluded from the example library.

[GitHub Actions run](https://github.com/AIMORA-dev/.github/actions/runs/53216118008) · Ubuntu x86-64 · Julia 1.10.14

[Engine](https://github.com/AIMORA-dev/AIMORA.jl/tree/8333f86c93cf95bb6301b62ae8223f210caaf016) · [Case catalog](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/catalog.toml)

These results apply only to the engine and catalog revisions linked above.

**Eight scripts wrote files. Six stopped before producing a result.** The [previous run](https://github.com/AIMORA-dev/.github/actions/runs/53043260804) stopped on the same six scripts. Select a case to inspect its inputs or [read the archived results](#Why-six-cases-stopped).

The runner started each of the 14 cases marked as public in a separate process
with an empty output folder. Completion means exit code zero and at least one saved file.
The check covers execution only. The licensed network solver was absent.

| Case and input | Result | Files |
| --- | --- | ---: |
| [`core_study_catalog_and_scenario`](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/core/study_catalog_and_scenario) | Completed | 5 |
| [`emt_fault_equivalent_fitting`](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/fault_equivalent_fitting) | Needs review | 0 |
| [`emt_inverter`](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/inverter) | Completed | 4 |
| [`emt_line_models`](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/line_models) | Needs review | 0 |
| [`emt_machine_tacs_interface`](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/machine_tacs_interface) | Needs review | 0 |
| [`emt_nonlinear_characteristic_gallery`](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/nonlinear_characteristic_gallery) | Needs review | 0 |
| [`emt_realtime_cpu`](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/realtime_cpu) | Completed | 1 |
| [`emt_performance_execution_modes`](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/performance_execution_modes) | Completed | 2 |
| [`emt_realtime_loopback`](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/realtime_loopback) | Completed | 4 |
| [`emt_source_waveform_gallery`](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/source_waveform_gallery) | Needs review | 0 |
| [`emt_tabulated_and_analytic_sources`](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/tabulated_and_analytic_sources) | Needs review | 0 |
| [`transformer_parameters_multiphase_sequence_tests`](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/transformer_parameters/multiphase_sequence_tests) | Completed | 4 |
| [`transformer_parameters_saturable_two_winding`](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/transformer_parameters/saturable_two_winding) | Completed | 4 |
| [`transformer_parameters_two_winding_short_circuit`](https://github.com/AIMORA-dev/AIMORAResources/tree/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/transformer_parameters/two_winding_short_circuit) | Completed | 4 |

## Why six cases stopped

In the initial run, all six scripts stopped on line 8 because the public package did not load a required module. The follow-up above covers the revised scripts. An import error alone does not establish a problem with your account.

These CSV files were saved before this check. Each link opens the original record. The observations describe those files only.

| Case and archived CSV | First unavailable module | What to inspect |
| --- | --- | --- |
| [Fault equivalents](https://github.com/AIMORA-dev/AIMORAResources/blob/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/fault_equivalent_fitting/outputs/fault_equivalent_fit.csv) | `EMTStudy` | At node 2, the target and reconstructed reactances both round to 2.5 Ω. Inspect the residual before using the fitted branch. |
| [Line propagation](https://github.com/AIMORA-dev/AIMORAResources/blob/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/line_models/outputs/bergeron_line_trace.csv) | `EMTStudy` | The receiving voltage is zero at 20 µs and nearly 1 pu at 40 µs. Follow the [arrival exercise](generated/wave-arrival.md) to identify the first changed sample. |
| [Machine signals](https://github.com/AIMORA-dev/AIMORAResources/blob/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/machine_tacs_interface/outputs/machine_tacs_transfer.csv) | `Companion` | Request −8 routes the value −0.75 to index 3. This checks signal routing. The supplied values do not describe an operating generator. |
| [Magnetic saturation](https://github.com/AIMORA-dev/AIMORAResources/blob/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/nonlinear_characteristic_gallery/outputs/saturation_curve.csv) | `Nonlinear` | Read the flux at 4 A and 8 A. It rises from 1.31 Wb to 1.79 Wb as current doubles. |
| [Source waveforms](https://github.com/AIMORA-dev/AIMORAResources/blob/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/source_waveform_gallery/outputs/source_waveforms.csv) | `Sources` | At 10 ms the ramp stays at 1 while the ramp with a falling slope reaches 0.9. |
| [Source interpolation](https://github.com/AIMORA-dev/AIMORAResources/blob/854f306bde6d72d395dcb3f3df046da3f53cadfc/AIMORACases/examples/emt/tabulated_and_analytic_sources/outputs/source_program.csv) | `EMTStudy` | At 2.5 ms the interpolated table gives 0.4755 in slot 1 and the analytical ramp gives 0.5 in slot 2. |

The line case needs `EMTStudy` and `Lines`. The machine case needs `Companion` and `Machines`.

## What the waveforms represent

- The eleven [recorded examples](example-catalog.md) read saved AIMORA case outputs. Their viewers locate peaks or read channels from those samples. Connecting lines on plots are visual guides.
- The [transformer record](https://github.com/AIMORA-dev/.github/blob/1b9b77c/examples/transformers.md) documents a fresh public calculation and records the differences from the stored matrices.
- The website cover is decorative artwork. Its shape does not represent a measured voltage or a simulation result.

See [engineering records](benchmark-guide.md) for individual models, sampling intervals and outstanding limitations.
