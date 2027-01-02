# AIMORA resources

[![Resources CI](https://github.com/AIMORA-dev/AIMORAResources/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/AIMORA-dev/AIMORAResources/actions/workflows/ci.yml)
[AIMORA website](https://aimora-dev.github.io/) · [Engineering manual](https://aimora-dev.github.io/AIMORAResources/) · [Case library](https://aimora-dev.github.io/AIMORAResources/generated/case-library/) · [Engineering records](https://aimora-dev.github.io/AIMORAResources/benchmark-guide/) · [Study availability](https://aimora-dev.github.io/AIMORAResources/generated/availability/) · [Licensing](licensing.toml)

AIMORA Resources brings together the engineering manual, network cases, equipment data and reference calculations for the AIMORA power system simulation platform.

## Explore a study

[Use an AI assistant](https://github.com/AIMORA-dev/AIMORASkills) to search the case library and inspect recorded samples.

- [Capacitor bank switching](https://aimora-dev.github.io/switching/) — Select a breaker pole and replay 50 ms of archived voltages in your browser.
- [Lightning on a 230 kV line](https://aimora-dev.github.io/AIMORAResources/generated/tower-surge/) — Calculate the voltage across a tower insulator from two recorded channels.
- [Transformer parameters](https://aimora-dev.github.io/AIMORAResources/getting-started/#Calculate-transformer-parameters) — Use AIMORA to convert short-circuit test data into winding matrices.

[Download the examples](https://aimora-dev.github.io/AIMORAResources/generated/aimora-examples.zip) for the AIMORA transformer calculation and eleven archived studies. The CSV files contain saved outputs. Check the [public run report](https://aimora-dev.github.io/AIMORAResources/public-case-run/) before running a network case.

## Find engineering material

| Task | Resource |
| --- | --- |
| Select a study and check solver requirements | [Case catalog](AIMORACases/examples/catalog.toml) · [Examples](AIMORACases/examples/) |
| Look up equipment ratings and study parameters | [Equipment catalogs](AIMORACatalogs/) |
| Check a formulation independently | [Reference models](AIMORAReferenceModels/) |
| Inspect historical comparisons | [BPA EMTP reference](references/bpa_emtp/) |
| Build an engineering report | [Report profiles](report-templates/) · [Worked report](examples/reporting/complete_report/) |
| Prepare a laboratory exercise | [Teaching material](teaching/) |
| Trace data sources and permissions | [Provenance](provenance/) · [Licenses by path](licensing.toml) |

## Prepare a case

Select the study in the [case catalog](AIMORACases/examples/catalog.toml). Open the README beside its input files for the units, initial conditions, execution requirements and output channels. For a switching study, follow the [network setup guide](docs/src/getting-started.md) and [results guide](docs/src/results-and-reporting.md).

## Contribute and cite

Follow the [documentation build guide](docs/), [contribution terms](CONTRIBUTING.md) and [citation metadata](CITATION.cff). Include the case path, input revision, time step, analysis window and the version of the engine you used.

## Scientific and rights boundary

- Public cases and references must be lawfully redistributable.
- Restricted source material remains outside the tracked public tree and is integrity-pinned where permitted.
- Examples use AIMORA Julia APIs; compiled historical programs and private oracle data are not runtime dependencies.
- A public example demonstrates a declared case, not universal compatibility or certification.
- Publisher-, standard-, client-, manufacturer-, logo-, font-, and artwork-specific templates require exact rights and compatibility evidence.

## Using AI tools

AI tools and agents may help you learn AIMORA, run studies and build noncommercial projects. Commercial use, including commercial AI training, needs written permission. Keep license and attribution notices, and do not use AI to bypass activation or obtain the private solver. See the [AI use policy](https://github.com/AIMORA-dev/.github/blob/main/AI-USE.md).

## Licence

AIMORA-authored content is distributed under the PolyForm Noncommercial License 1.0.0 unless a path identifies different terms. Research, education, personal study, public-interest noncommercial use, and other purposes permitted by that licence are free. Commercial use requires a separate written agreement with Ahmed Elkholy. Contact AIMORA at https://aimora-access.ahmelkholy.workers.dev/contact. Third-party material retains its own terms.
