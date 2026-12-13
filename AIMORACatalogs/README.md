# AIMORACatalogs

`AIMORACatalogs` provides open, versioned equipment data for AIMORA. Each asset has common nameplate data and separate study facets, allowing a GUI to show ETAP-style tabs without duplicating scientific definitions.

```julia
using AIMORACatalogs

transformer = asset(:generic_transformer_10mva)
study_tabs(transformer)
study_facet(transformer, :power_flow)
```

The included entries are explicitly synthetic examples. The generic switch-detailed two-level VSC entry pins units, exact case-input status, uncertainty treatment, fidelity, domain, control/filter arrangement, and unsupported phenomena without implying a measured product or certification. Manufacturer and commercial data may be added only when its provenance and redistribution licence are recorded. AIMORA must not imply manufacturer certification or silently substitute missing study parameters.

## Structure and checks

```text
catalogs/generic/      versioned synthetic equipment data
src/                   catalog and study-facet API
test/                  provenance and facet tests
examples/              public catalog example
check.jl               structure and publication-boundary check
Makefile               check, test, and example commands
```

Run `make check`, `make test`, and `make example` before publishing catalog changes.

## Equipment definitions and coverage

[Equipment models](equipment/models.toml) supplies versioned transformer drawing variants. `equipment_model_definitions()` expands the family fields and returns explicit terminal roles. Winding voltages are line-to-line RMS in kV, apparent powers are three-phase MVA per winding, and currents are positive into the winding. An omitted nameplate value is unknown. A connection designation does not establish a neutral path.

Local drawing end numbers and terminal sequences are independent. The Inspector previews CIM end ordering and terminal clocks relative to the highest-voltage winding using IEC 61970-301:2020 sections 6.4.60 and 6.4.92. Enter all CIM end numbers explicitly for equal voltages. A missing voltage or clock leaves the preview incomplete even with explicit end numbers. A change of reference preserves the winding associations. This preview supplies neither file exchange nor an Engine coil mapping.

Use `equipment_model_signature(model)` with SHA-256 to check the resolved definition saved as `model.definition_sha256`. The signature includes version, field requirements, engineering conventions and terminal associations sorted by role. Search aliases, symbol artwork and drawing order do not affect it. A study adapter must also validate the project revision, model ID, version, values, connectivity and supported realization. An unbound drawing supplies no study identity.

`equipment_symbol_conventions()` lists references checked against the IEC 60617 database snapshot of 2019-09-03. The original single-line variants cover two- and three-winding general forms S00841 and S00844, resistor S00555 and capacitor S00567. The Inspector changes the selected asset’s graphic for this session, including its sheet views. Reopening restores the AIMORA graphic. Current database editions and regional graphic equivalence remain unverified.

[Coverage](equipment/coverage.csv) separates mathematical variants, drawing declarations, family cards, assemblies, presets, study inputs, selector values, support types and source fingerprints. The rows overlap. Use each selector family as its own denominator. A type's stored fields can include derived values and runtime state. An unresolved constructor contract, missing binding or unverified benchmark remains a gap. Schema 2 includes explicit public constructor declarations, dated graphic references and resolved definition hashes where available. Constructor signatures describe positional arguments, keyword inputs and default expressions. Macro-generated or implicit constructors and constraints inside constructor bodies require separate review. Seven modern machine cases exercise five of six families. The single-cage and deep-bar cases both select cage induction. The multi-mass controls and wound-field examples both select wound-field synchronous machines. Wound-rotor induction has no named example among these seven. The generator inspects the Engine loaded by the Service environment and normalizes line endings for source hashes.

Check the inventory from the workspace root with the sibling Service environment configured.

```sh
julia --project=AIMORAPlatform/AIMORAService AIMORAResources/AIMORACatalogs/examples/model_coverage.jl --check
```

Omit `--check` to print the regenerated table for review. Review source changes, family classifications and input contracts before updating the tracked CSV.

## Licence

This repository's AIMORA-authored content is distributed under the PolyForm Noncommercial License 1.0.0. Research, education, personal study, public-interest noncommercial use, and other purposes permitted by that licence are free; commercial use requires a separate written agreement with Ahmed Elkholy <ahmed_elkholy@f-eng.tanta.edu.eg>. There is no licence key, activation, telemetry, or technical feature restriction. Clearly identified third-party material retains its own terms, and copies received under an earlier licence retain those prior grants.
