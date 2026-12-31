# AIMORA resources

[![Resources CI](https://github.com/AIMORA-dev/AIMORAResources/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/AIMORA-dev/AIMORAResources/actions/workflows/ci.yml)
[AIMORA website](https://aimora-dev.github.io/) · [Engineering manual](https://aimora-dev.github.io/AIMORAResources/) · [Case gallery](GALLERY.md) · [Study availability](docs/src/study-reference.md) · [Licensing](licensing.toml)

Explore how power systems respond to switching, faults and control changes. Each worked case connects an engineering question to its inputs, assumptions and recorded outputs.

## Start with a waveform

![Inverter active power rises past 0.85 pu and settles after a change in the power command](https://raw.githubusercontent.com/AIMORA-dev/.github/main/profile/response.svg)

The [public inverter example](AIMORACases/examples/emt/inverter/) reaches 0.86531 pu at 51.30 ms. [Repeat the calculation](docs/src/getting-started.md), inspect the [recorded samples](AIMORACases/examples/emt/inverter/outputs/inverter_timeseries.csv) or compare [five control settings](https://github.com/AIMORA-dev/AIMORA.jl/blob/main/VERIFICATION.md) against an analytical response.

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

## Reproduce a case

Place [AIMORA.jl](https://github.com/AIMORA-dev/AIMORA.jl) beside this repository. From the repository root, use a fresh destination for the example output.

```sh
julia --startup-file=no AIMORACases/examples/emt/inverter/run.jl inverter-output
```

This writes a CSV, two plots and a summary. For network cases, confirm the required capabilities in the [solver guide](docs/src/solver-reference.md). Recorded results are available even when a calculation requires a production license.

## Contribute and cite

Follow the [documentation build guide](docs/), [contribution terms](CONTRIBUTING.md) and [citation metadata](CITATION.cff). Include the case path, input revision, time step, analysis window and the version of the engine you used.

## Scientific and rights boundary

- Public cases and references must be lawfully redistributable.
- Restricted source material remains outside the tracked public tree and is integrity-pinned where permitted.
- Examples use AIMORA Julia APIs; compiled historical programs and private oracle data are not runtime dependencies.
- A public example demonstrates a declared case, not universal compatibility or certification.
- Publisher-, standard-, client-, manufacturer-, logo-, font-, and artwork-specific templates require exact rights and compatibility evidence.

## Licence

AIMORA-authored content is distributed under the PolyForm Noncommercial License 1.0.0 unless a path identifies different terms. Research, education, personal study, public-interest noncommercial use, and other purposes permitted by that licence are free. Commercial use requires a separate written agreement with Ahmed Elkholy <ahmed_elkholy@f-eng.tanta.edu.eg>. Third-party material retains its own terms.
