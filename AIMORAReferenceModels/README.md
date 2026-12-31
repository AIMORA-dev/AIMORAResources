# AIMORAReferenceModels

Use independent calculations to check a model before interpreting a network result. Each comparison needs matching inputs, units, initialization and sampling times.

| Check | Formulation | Test |
| --- | --- | --- |
| DC power flow | [Network equations](src/dc_power_flow_reference.jl) | [Cases](test/dc_power_flow.jl) |
| Balanced AC power flow | [Bus equations](src/balanced_power_flow_reference.jl) | [Cases](test/balanced_power_flow.jl) |
| Transformer behavior | [Apparatus reference](src/transformer_apparatus.jl) | [Cases](test/transformer_apparatus.jl) |
| Surge response | [Insulation reference](src/surge_insulation.jl) | [Cases](test/surge_insulation.jl) |

From this directory, run `julia --project=. -e "using Pkg; Pkg.test()"`. A passing test applies to the specific formulation and input range described in that test. See the [case gallery](../GALLERY.md) for recorded study outputs.

## Licence

This repository's AIMORA-authored content is distributed under the PolyForm Noncommercial License 1.0.0. Research, education, personal study, public-interest noncommercial use, and other purposes permitted by that licence are free; commercial use requires a separate written agreement with Ahmed Elkholy. Contact AIMORA at https://aimora-access.ahmed-elkholy.workers.dev/contact. There is no licence key, activation, telemetry, or technical feature restriction. Clearly identified third-party material retains its own terms, and copies received under an earlier licence retain those prior grants.
