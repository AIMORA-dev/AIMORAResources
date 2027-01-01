# Public case execution record

[GitHub Actions run](https://github.com/AIMORA-dev/.github/actions/runs/53043260804) · Ubuntu x86-64 · julia version 1.10.14

[Engine](https://github.com/AIMORA-dev/AIMORA.jl/tree/0f07e36b57f20a8eb5ae110a2c427380ad755c7d) · [Case catalog](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f9376be2ce1535ce08f109f6118e5bb05a5e/AIMORACases/examples/catalog.toml)

These results apply to the engine and catalog revisions linked above. A completed script demonstrates execution on that pair of revisions. Check the [engineering records](benchmark-guide.md) for numerical evidence.

The runner started each of the 14 cases marked as public in a separate process
with an empty output folder. Completion means exit code zero and at least one saved file.
The check covers execution only. The licensed network solver was absent.

| Case and input | Result | Files |
| --- | --- | ---: |
| [`core_study_catalog_and_scenario`](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f9376be2ce1535ce08f109f6118e5bb05a5e/AIMORACases/examples/core/study_catalog_and_scenario) | Completed | 5 |
| [`emt_fault_equivalent_fitting`](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f9376be2ce1535ce08f109f6118e5bb05a5e/AIMORACases/examples/emt/fault_equivalent_fitting) | Needs review | 0 |
| [`emt_inverter`](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f9376be2ce1535ce08f109f6118e5bb05a5e/AIMORACases/examples/emt/inverter) | Completed | 4 |
| [`emt_line_models`](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f9376be2ce1535ce08f109f6118e5bb05a5e/AIMORACases/examples/emt/line_models) | Needs review | 0 |
| [`emt_machine_tacs_interface`](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f9376be2ce1535ce08f109f6118e5bb05a5e/AIMORACases/examples/emt/machine_tacs_interface) | Needs review | 0 |
| [`emt_nonlinear_characteristic_gallery`](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f9376be2ce1535ce08f109f6118e5bb05a5e/AIMORACases/examples/emt/nonlinear_characteristic_gallery) | Needs review | 0 |
| [`emt_realtime_cpu`](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f9376be2ce1535ce08f109f6118e5bb05a5e/AIMORACases/examples/emt/realtime_cpu) | Completed | 1 |
| [`emt_performance_execution_modes`](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f9376be2ce1535ce08f109f6118e5bb05a5e/AIMORACases/examples/emt/performance_execution_modes) | Completed | 2 |
| [`emt_realtime_loopback`](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f9376be2ce1535ce08f109f6118e5bb05a5e/AIMORACases/examples/emt/realtime_loopback) | Completed | 4 |
| [`emt_source_waveform_gallery`](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f9376be2ce1535ce08f109f6118e5bb05a5e/AIMORACases/examples/emt/source_waveform_gallery) | Needs review | 0 |
| [`emt_tabulated_and_analytic_sources`](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f9376be2ce1535ce08f109f6118e5bb05a5e/AIMORACases/examples/emt/tabulated_and_analytic_sources) | Needs review | 0 |
| [`transformer_parameters_multiphase_sequence_tests`](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f9376be2ce1535ce08f109f6118e5bb05a5e/AIMORACases/examples/transformer_parameters/multiphase_sequence_tests) | Completed | 4 |
| [`transformer_parameters_saturable_two_winding`](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f9376be2ce1535ce08f109f6118e5bb05a5e/AIMORACases/examples/transformer_parameters/saturable_two_winding) | Completed | 4 |
| [`transformer_parameters_two_winding_short_circuit`](https://github.com/AIMORA-dev/AIMORAResources/tree/f004f9376be2ce1535ce08f109f6118e5bb05a5e/AIMORACases/examples/transformer_parameters/two_winding_short_circuit) | Completed | 4 |

## Why six cases stopped

The six scripts failed at the import on line 8, before a result was written. In this [engine revision](https://github.com/AIMORA-dev/AIMORA.jl/blob/0f07e36/src/AIMORA.jl), the public package did not expose the requested module. Installing a license has not been shown to fix these imports.

| Requested module | Affected scripts |
| --- | --- |
| `EMTStudy` | Fault-equivalent fitting, line models and tabulated sources |
| `Companion` | Machine and TACS interface |
| `Nonlinear` | Nonlinear characteristic curves |
| `Sources` | Source waveform gallery |

The tabulated sources script also imports `Sources` after `EMTStudy`. A successful first import alone would not demonstrate that the script can finish. Until a new public run records its outputs, use the saved results for these six cases.

The [line arrival exercise](generated/wave-arrival.md) reads an existing CSV, so you can still complete that exercise. Executing the underlying network model is a separate task.

## What the waveforms represent

- The [adjustable circuit](generated/rlc-step.md) evaluates the analytical step response with the values shown on the page. It uses no stored voltage samples.
- The other eleven [guided examples](example-catalog.md) read saved case outputs. The scripts calculate quantities such as peaks and travel times from those records. The plots display recorded samples with lines joining them.
- The [transformer record](https://github.com/AIMORA-dev/.github/blob/1b9b77c/examples/transformers.md) documents a fresh public calculation and records the differences from the stored matrices.
- The website cover is decorative artwork. Its shape does not represent a measured voltage or a simulation result.

See [engineering records](benchmark-guide.md) for individual models, sampling intervals and outstanding limitations.
