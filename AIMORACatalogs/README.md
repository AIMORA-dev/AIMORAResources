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

[Equipment models](equipment/models.toml) defines versioned drawing variants for busbars, transformers, breakers, disconnectors, synchronous generators, grid supplies, cables, static loads, induction motors, resistors, inductors, capacitors, step voltage sources and circuit references. `equipment_model_definitions()` expands the family fields and returns explicit terminal roles. Winding voltages are line-to-line RMS in kV, apparent powers are three-phase MVA per winding, and currents are positive into the winding. An omitted nameplate value is unknown. A connection designation does not establish a neutral path.

On a compact circuit or a three-phase drawing, **Busbar** places one terminal. Type **busbar span** to place a bar with five named taps. Each connected tap has its own port and lead on the same electrical node. The Inspector lists unused taps as open. Scaling changes the spacing on paper only. Place a new bar to change the contact layout. Neither form supplies a rating, impedance or short-circuit duty calculation.

On compact drawings the rated DC breaker accepts voltage in V and continuous current in A. The DC cable records physical length in m and optionally voltage between conductors in V. The rated DC static load records supply voltage in V and absorbed power in W. These drawing inputs establish neither a return path nor an executable study.

Search for **mains** on a three-phase AC drawing to place an AC grid supply. Its single terminal represents all three phases. The nominal model records line-to-line RMS voltage in kV and frequency in Hz. Both values are unknown until entered. No neutral, earth path, fault level or source impedance is implied. This supply does not drive a simulation. The compact step source retains its two terminals.

On a three-phase AC drawing, search for **isolator** to place an open disconnector or **alternator** to place a synchronous generator. The disconnector has distinct incoming and outgoing contacts. Only the stator of the generator accepts an electrical lead. Both start with unknown ratings. Select the nameplate model in the Inspector to enter line-to-line RMS voltage in kV, frequency in Hz and either continuous RMS line current in A for the disconnector or three-phase apparent output in MVA for the generator. These drawings do not verify isolation, interrupt faults or simulate machine dynamics.

The three-phase AC breaker, cable, static load and motor variants record drawing inputs only. The compact resistor, inductor and capacitor use constant resistance in ohms, inductance in H and capacitance in F. A supported series RLC circuit uses these three values. **Model** also offers variants with a power rating in W, continuous DC current rating in A or DC voltage rating in V respectively. These ratings document the equipment. They add no overload, saturation, leakage or breakdown calculation. The original combined R–L example retains its unbound capacitor and fixed caption.

In a compact series RLC circuit, **Step voltage source** applies an ideal positive voltage step from zero. The initial setting is 1 V. The instantaneous amplitude is measured from the positive terminal relative to the negative terminal. The solver accepts a positive decimal whose stored text fits the ten-character source field. **Circuit voltage reference** marks a node at zero volts. Wire it to the negative source node explicitly. This symbol supplies no physical earth path, resistance or protective grounding model. A source and reference alone cannot run a transient. The original combined R–L example retains its fixed source caption.

New cable, resistor, inductor and capacitor placements start at 100 m, 1.5811 ohm, 0.005 H and 0.000005 F respectively. These editable defaults are independent of any installed equipment. All other ratings require user input. Enter positive decimal values in the displayed units. Required inputs appear during placement. The Inspector also exposes optional fields after placement.

The two-winding test and three-winding drawing models at version 1.1.0 accept measured data in the Inspector. Earlier 1.0.0 bindings keep their saved schema. Choose 1.1.0 in **Model version** and apply that edit to enable measurements. Undo restores the previous binding. For each short-circuit test, identify both tap positions, tapped line voltages, test frequency, report reference, correction temperature and measured current on the first named side. The three-winding model provides primary–secondary, primary–tertiary and secondary–tertiary tests with the remaining winding open. Enter impedance magnitude as a fraction or append a percent sign, so `5%` and `0.05` represent the same value. Record reactance sign separately. Corrected load loss is in watts at the stated base current. With base power in MVA, loss divided by one million times base power cannot exceed impedance magnitude in per unit.

Keep winding resistance, corrected load loss and excitation loss separate. Enter excitation current in percent on its own MVA base. The measured excitation curve records line voltage in kV and current in A. It cannot supply a magnetic material curve or hysteresis model. Tap schedules record signed ratios by position. A control setting or neutral arrangement adds no automatic tap controller, neutral conductor or earth path. These inputs support drawing records only. Transformer execution would require verified coil incidence, sequence data, test conditions and a model-specific conversion.

Local drawing end numbers and terminal sequences are independent. The Inspector previews CIM end ordering and terminal clocks relative to the highest-voltage winding using IEC 61970-301:2020 sections 6.4.60 and 6.4.92. Enter all CIM end numbers explicitly for equal voltages. A missing voltage or clock leaves the preview incomplete even with explicit end numbers. A change of reference preserves the winding associations. This preview supplies neither file exchange nor an Engine coil mapping.

Use `equipment_model_signature(model)` with SHA-256 to check the resolved definition saved as `model.definition_sha256`. The signature includes version, field requirements, engineering conventions and terminal associations sorted by role. Search aliases, symbol artwork and drawing order do not affect it. A study adapter must also validate the project revision, model ID, version, values, connectivity and supported realization. An unbound drawing supplies no study identity.

`equipment_symbol_conventions()` lists references checked against the IEC 60617 database snapshot of 2019-09-03. The original single-line variants cover two- and three-winding general forms S00841 and S00844, resistor S00555 and capacitor S00567. The Inspector changes the selected asset’s graphic for this session, including its sheet views. Reopening restores the AIMORA graphic. Current database editions and regional graphic equivalence remain unverified.

[Coverage](equipment/coverage.csv) separates mathematical variants, drawing declarations, family cards, assemblies, presets, study inputs, selector values, support types and source fingerprints. The rows overlap. Use each selector family as its own denominator. A type's stored fields can include derived values and runtime state. An unresolved constructor contract, missing binding or unverified benchmark remains a gap. Schema 3 records the declaring file and its normalized SHA-256 for Engine types. The source set also covers literal includes within the declaring module. A single file uses its normalized digest. For multiple files, hash sorted lines of the form `path=sha256` joined with LF and no final newline. This identifies source changes within that module. Dependencies imported from other modules still require separate revision checks. Constructor signatures describe positional arguments, keyword inputs and default expressions. The generator reads explicit constructors and typed keyword fields and defaults from `@kwdef`. Other generated and implicit constructors and constraints inside constructor bodies require separate review. The seven synthetic measurement archives link their runner, shared implementation and summary to their measurement family. No measured trace or numerical tolerance is inferred. A tolerance of “not applicable” marks a source, selection or drawing record without a numerical comparison. “Unknown” means no tolerance has been qualified for that row. Seven modern machine cases exercise five of six families. The single-cage and deep-bar cases both select cage induction. The multi-mass controls and wound-field examples both select wound-field synchronous machines. Wound-rotor induction has no named example among these seven. The generator inspects the Engine loaded by the Service environment and normalizes line endings for source hashes.

Check the inventory from the workspace root with the sibling Service environment configured.

```sh
julia --project=AIMORAPlatform/AIMORAService AIMORAResources/AIMORACatalogs/examples/model_coverage.jl --check
```

Omit `--check` to print the regenerated table for review. Review source changes, family classifications and input contracts before updating the tracked CSV.

## Licence

This repository's AIMORA-authored content is distributed under the PolyForm Noncommercial License 1.0.0. Research, education, personal study, public-interest noncommercial use, and other purposes permitted by that licence are free; commercial use requires a separate written agreement with Ahmed Elkholy <ahmed_elkholy@f-eng.tanta.edu.eg>. There is no licence key, activation, telemetry, or technical feature restriction. Clearly identified third-party material retains its own terms, and copies received under an earlier licence retain those prior grants.
