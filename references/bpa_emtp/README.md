# BPAEMTPReference.jl

[Classic cases](../../AIMORACases/examples/classic_emtp/) · [Comparison methodology](../../docs/src/validation.md)

`BPAEMTPReference.jl` packages the historical Bonneville Power Administration Electromagnetic Transients Program as an external compiled reference for AIMORA. It is not part of AIMORA's production Julia simulation loop.

The repository contains:

- the preserved fixed-form Fortran sources;
- a portability preprocessor and reproducible `gfortran` build;
- a small Julia wrapper for building and running reference decks;
- runnable reference examples;
- an executable package/provenance check.

```text
src/fortran/                         preserved historical sources
src/julia/                           portability preprocessing
src/BPAEMTPReference.jl              public Julia wrapper
scripts/                             reproducible reference build
examples/emt/rlc_energization/       compiled-Fortran reference example
test/                                wrapper and optional compiled tests
check.jl                             source, provenance, and package checks
Makefile                             check, build, test, and example commands
```

## Build and run

```julia
using BPAEMTPReference

BPAEMTPReference.build_reference()
result = BPAEMTPReference.run_deck(
    read("examples/emt/rlc_energization/rlc_energization.deck", String);
    output_dir = "examples/outputs",
)
```

The build requires Julia, Bash, and `gfortran`. The wrapper uses the instrumented `-O0` reference build because the historical source relies on legacy storage and evaluation behavior that is not safe under modern compiler optimization.

Equivalent shell commands are available through `make check`, `make build`, `make test`, and `make example`.

## Production boundary

This package is an oracle. `AIMORA.jl` must never call it from a production study, solver, timestep, or report path.

### Historical STATISTICS table

BPA fixed-card STATISTICS cases with negative `XMAXMX` can use the historical SANDNM table explicitly. The application reads the 100 default-real constants from the preserved `MAIN00.FOR` source and supplies the values to the Julia ensemble. The engine verifies their identity and performs the schedule and solve in Julia.

```julia
using AIMORA, BPAEMTPReference
# Activate the intended AIMORA solver before preparing the case.
deck = AIMORA.DeckParser.parse_deck_file("historical-statistics.deck")
table = BPAEMTPReference.sandnm_uniform_table()
result = AIMORA.EMTStudy.run_deck_emt_ensemble(deck; bpa_sandnm_table = table)
```

This option supports independent type-0 statistical closes with no other users of the random stream. Each energization discards the first draw in its switch-count stride. With `ITEST=0`, the phase angle delays the requested close time and appears as `reference_angle_deg` in the schedule. Random phase consumes a table value before the switch draws. For independent type-0 closes with uniform SANDNM, `ITEST=2` adds that delay to the closing command and `ITEST=3` consumes and reports the same phase with zero delay on close. The `LINEAR BIAS USAGE` request selects a deterministic phase ramp and leaves the first switch draw unchanged. Direct-machine frequency selection is outside this compatibility path. Supply the table only when generating a historical schedule. Ordinary operation and replay of an explicit schedule do not need the reference package or its data.

### Dependent statistical closes

For uniform historical SANDNM closes with `ITEST=1`, columns 65–76 may name the ordered endpoint pair of an earlier type-0 STATISTICS closing switch. The nominal case adds the child’s declared offset to the parent’s nominal command. In sampled realizations, the child draws its own deviation in card order and adds its sampled offset to the parent’s sampled command. Each switch still reaches the electrical solver on the fixed timestep grid. The scheduler rejects missing, reversed or ambiguous endpoint references. If a sampled dependent command is below one timestep, the historical mode records a zero closing command and resets that realization’s table position. A fresh first realization can detect that command at time zero. A restored realization first checks it at the first positive timestep. The waveform records the electrical result on the following row.

For generated uniform historical schedules with multiple energizations, at least one switch must have a lower support bound strictly earlier than the requested stop time minus half a step. For dependent closes, the support calculation sums the parent chain’s centers and combines its spreads by root-sum-square. The check uses the timing distribution before phase delay. A single energization may run with all closes outside the horizon.

### Shared statistical target

In the same uniform historical mode, `TARGET` in columns 65–70 selects an independent statistical closing switch as the shared nominal clock. If more than one card marks a target, the last card supplies the clock. Independent switches use the shared clock in the nominal case and add their own spread in sampled realizations. A dependent close adds its local offset to its parent’s command in both cases and samples its own spread. Sampled switches consume the historical table in card order.

### Declared margin for a statistical opening

The historical table path also admits one independent, initially closed type-0 STATISTICS switch with `ITEST=1`, opening selector `3333` and a positive current margin. The mean opening time and spread are in seconds. The current margin is in amperes and applies to the absolute signed branch current. The switch stays closed until the requested time is reached and the current crosses zero or lies strictly below the margin in magnitude.

The Julia ensemble uses the declared margin on every realization. Some compiled BPA runs restore the opening mean into the current threshold slot and skip reloading the declared margin when restart begins after step zero. As a result, a compiled restored run may stay closed even when the current satisfies the declared margin. Replay of an explicit Julia schedule preserves the requested clocks and uses the same declared margin.

A fixed statistics output request can continue onto another card. Put the six-character ` CONT.` field in columns 75–80 on each card except the last. Continuations add output names in card order. The option and base come from the first card. A blank or zero base selects one physical unit for the requested quantity, independently of other report requests. An explicit node-voltage request with no node names produces no distribution.

In a fixed SYSTEMATIC report, a negative `AINCR` selects an adaptive histogram. Its magnitude gives the bin count, with fractional counts truncated. Each distribution uses its smallest positive peak magnitude as the base. Dividing the largest magnitude by that base and by the bin count minus one gives the per-unit bin width. A combined report uses bounds across all its constituent channels. Adaptive reports require at least two bins and a strictly positive minimum magnitude across the samples.

A blank statistics-output terminator with no report requests uses the recorded node and branch channels. Julia keeps the recorded physical quantities and groups only channels with the same units and base. The historical default printed all branch slots as voltage and could combine voltage and current peaks in one maximum. The Julia report keeps separate distributions for those quantities.

### Statistical branch-current report

The fixed output card selector `-2` requests peak current distributions for oriented branch and switch endpoint pairs with a current waveform output. The card’s base is in amperes and defaults to 1 A. The Julia report retains each realization’s signed peak in amperes and groups the magnitudes in per unit. A card with several pairs also reports the largest-magnitude peak across those pairs in each realization. Bins use the full-precision Julia samples. Samples near a bin edge can land on opposite sides in Julia and compiled BPA.

### Statistical branch-voltage report

The fixed output card selector `-1` requests peak voltage distributions for oriented endpoint pairs with a branch or switch voltage waveform output. The voltage base defaults to 1 V. Report entries identify the endpoint pairs and retain signed samples in volts. A request for several pairs also reports the largest-magnitude peak across those pairs in each realization.

### Statistical branch power and energy

Fixed output selectors `-3` and `-4` request peak power and energy for oriented endpoint pairs with the corresponding waveform output. Use watts and joules for the respective bases. Ordinary branch power uses voltage drop times oriented current. Switch power uses sending-node voltage times oriented current and represents flow. The energy channel integrates the corresponding signed power.

Julia reports identify these waveforms as power (W) and energy (J). The raw PL4 layout uses the historical voltage and current storage slots for these quantities. For a typed read, use `AIMORA.ReportArtifacts.read_deck_binary_plot` with the generated `.channels.toml` companion alongside the PL4. The companion identifies each channel by ordinal, endpoints, quantity, and units and binds to the exact PL4 bytes. For independent schema verification, supply the originating bundle metadata. A bare historical file exposes raw storage slots. Trusted Julia checkpoints retain the original deck, which supplies the mode needed to migrate earlier waveform labels without changing stored values.

### Unit bases for coupled R–L and phase-π cards

For direct coupled R–L card groups, the first phase row selects the reactance frequency from the active `$UNITS` directive or case defaults. A positive frequency interprets the entered values as reactance in ohms. Zero interprets them as inductance in millihenries. The same conversion applies to initial phasors and timestepping. A directive encountered later in the group applies to subsequent owners. A coupled R–L COPY reuses the original group’s reactance base even when a different directive is active at the COPY card.

A fixed phase-π group takes both frequencies from its first phase row. With positive capacitance frequency, divide the entered shunt susceptance in microsiemens by angular frequency to obtain microfarads. With zero capacitance frequency, the card already gives microfarads. COPY reuses the original group’s converted series and shunt matrices.

For complete fixed-card transposed distributed lines with modal R/L/C data, each numeric mode row uses the directive active at that row. A directive between rows can change the positive-sequence parameters while retaining the earlier zero-sequence parameters. The model stores the converted values in the first row’s common base, and COPY carries over the converted modes.

For a fixed single-phase distributed card with the ordinary loss selector, ILINE in columns 51–52 chooses the parameter form. Blank or zero supplies per-length R/L/C in the active units. A value of 1 supplies characteristic impedance and propagation speed, and 2 supplies impedance and one-way travel time in seconds. The latter two forms use those physical parameters directly.

A case with one detailed Type 59 machine and no other generated branch owners can use a directive when the same basis is active at machine input termination and at source-section termination. The Julia machine uses physical leakage, inertia, and shaft stiffness throughout. A change in basis between the two sites is rejected.

### Checkpointing a detailed Type 59 horizon

With the Solver available, prepare a single detailed Type 59 machine with `AIMORA.EMTStudy.prepare_deck_synchronous_machine_horizon`. Advance with `evaluate_emt_study!(workspace; through_step=step)` to an accepted positive step, then write that workspace with `write_emt_checkpoint`. In a fresh process, `read_emt_checkpoint(path, expected_deck)` verifies the original decoded deck as well as the checkpoint. Continue with `evaluate_emt_study!` or use `restart_emt_checkpoint` with a mutation-free `START AGAIN` request and the time remaining in the prepared horizon.

The restored machine continues with its accepted network histories, held control values, clock, and recorder position. The result contains the entire recorded trajectory, including the prefix. The recorder schedule is set at preparation. This checkpoint uses the Julia machine workspace schema and requires the matching Julia version and architecture.

## Licensing and provenance

The AIMORA-authored Julia wrapper, portability, build, test, and documentation files are distributed under the PolyForm Noncommercial License 1.0.0. Research, education, personal study, public-interest noncommercial use, and other purposes permitted by that licence are free; commercial use requires a separate written agreement with Ahmed Elkholy. Contact AIMORA at https://aimora-access.ahmed-elkholy.workers.dev/contact. Copies received under the earlier MIT licence retain those prior grants.

The historical BPA source retains its original notices. `MAIN00.FOR` states that BPA disseminated the program materials freely under its long-standing policy and the Freedom of Information Act, without warranty. See `LEGACY-NOTICE.md`; the AIMORA wrapper licence does not replace those historical notices.
