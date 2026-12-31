# AIMORACases

Use the [case catalog](examples/catalog.toml) to select a network and locate its equipment data, event sequence and recording settings. The [study guide](../docs/src/getting-started.md) explains how to prepare a case.

## Organization

```text
examples/
  catalog.toml
  emt/                    EMT scripts, input decks and saved results
  line_constants/         line studies and their input decks
  cable_constants/        cable studies and their input decks
  transformer_parameters/
  support/
src/                      catalog API
test/                     catalog contract tests
check.jl                  structure and publication-boundary check
Makefile                  check, test, and example commands
```

Every catalog row declares its study, description, solver requirement, and compiled-reference compatibility. Each input deck lives beside the Julia `run.jl` that consumes it, so there is no second `cases/` copy to keep in sync. Future power-flow, fault, protection, dynamic, and optimization examples should be added only with an executable study consumer.

The source-to-example inclusion and exclusion audit is documented in [`examples/SOURCE_COVERAGE.md`](examples/SOURCE_COVERAGE.md) and enforced from the machine-readable `examples/source_coverage.toml` inventory.

```julia
using AIMORACases

AIMORACases.available_cases()
AIMORACases.case_path(:emt_rlc_energization)
```

Run `make check` and `make test` from the package directory to inspect the catalog and run the package tests. The full `make example` target invokes the release suite and can require production access. Check the [public execution record](https://aimora-dev.github.io/AIMORAResources/public-case-run/) for known import failures.

To repeat the RLC network study with production EMT access, use a working copy. Running the case can replace saved output files.

```bash
cd examples/emt/rlc_energization
make run
```

AIMORA parses input decks into network models. An example adapted from another source must add its own provenance and redistribution licence before publication.

## Licence

This repository's AIMORA-authored content is distributed under the PolyForm Noncommercial License 1.0.0. Research, education, personal study, public-interest noncommercial use, and other purposes permitted by that licence are free; commercial use requires a separate written agreement with Ahmed Elkholy. Contact AIMORA at https://aimora-access.ahmed-elkholy.workers.dev/contact. There is no licence key, activation, telemetry, or technical feature restriction. Clearly identified third-party material retains its own terms, and copies received under an earlier licence retain those prior grants.
