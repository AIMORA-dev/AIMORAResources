# Troubleshooting

| What you see | Likely cause | What to do |
| --- | --- | --- |
| The browser displays Julia code | It opened the script as text. | [Save the file with its .jl extension](#The-browser-shows-code-instead-of-downloading-a-file). |
| Julia cannot find AIMORA | The project environment is missing or inactive. | [Open the installed project](#Julia-cannot-find-AIMORA). |
| The transformer calculation rejects a measurement | The loss, units or excitation may be inconsistent. | [Check the test values](getting-started.md#Correct-invalid-inputs). |
| The plot still shows the original curve | The documentation image is a fixed example. | [Open the new SVG from your folder](#The-plot-has-not-changed). |
| `solver_status()` shows `:open_core` | This is normal in a public session. Check the source field for the reason. | [Check which process is running](#A-network-calculation-reports-no-active-solver). |

## Worked examples

### The browser shows code instead of downloading a file

Save the Julia script using the file name on the example page. Check that the name ends in `.jl`. Open a terminal in the folder where you saved it. For the [series RLC example](generated/rlc-step.md), run

```bash
julia rlc-step.jl
```

Open `rlc-step.svg` from the same folder to see the plot. The script prints the peak voltage and time in the terminal.

### The data download fails

For an example based on recorded results, select **Download data** and save the CSV next to the script. Keep the original file name and run the script again. If a browser added a suffix such as `(1)`, restore the name in the script.

### The plot has not changed

Run the script after editing a parameter, then refresh the SVG in the browser. The script replaces the plot in its own folder. The figure on the documentation page always shows the original settings.

## Package setup

### Julia cannot find AIMORA

Open Julia in the directory that contains the `aimora-study` folder created during [installation](api.md). Activate that environment before loading the package.

```julia
using Pkg
Pkg.activate("aimora-study")
Pkg.instantiate()
using AIMORA
```

If the folder does not contain a project file, return to the [installation instructions](api.md). The [analytical RLC script](generated/rlc-step.md) requires only Julia. The [transformer calculation](getting-started.md#Calculate-transformer-parameters) requires the AIMORA package.

### A network calculation reports no active solver

Run `state = AIMORA.solver_status()` in the Julia session where you saw the message. If `state.mode` is `:open_core`, inspect `state.source` before changing the installation.

| Source | Meaning | Next step |
| --- | --- | --- |
| `:not_installed` | This session has no loaded solver. A licensed runtime may still be installed on the computer. | With an authorized installation, [launch your study from Julia](solver-reference.md#Launch-a-licensed-study-from-Julia). Otherwise [review pilot access](getting-started.md#Apply-for-a-license). |
| `:access_denied` | The loaded solver failed its access check. Several errors can cause this status. | Run `AIMORA.require_solver()` in the same session and follow the specific diagnostic. |

A study launched with `AIMORA.run_licensed("study.jl")` runs in a separate process. The original Julia session can stay in public mode after a successful study.

### A study is unavailable

Look up the study in the [index](generated/study-catalog.md). A planned study cannot run as a production calculation in this revision. For an implemented study, check the selected equipment models and [solver settings](solver-reference.md).

## Contributor workspace

If a component folder is empty, run the following commands from the root of [AIMORAOpenWorkspace](https://github.com/AIMORA-dev/AIMORAOpenWorkspace).

```bash
bin/aimora-open init
bin/aimora-open doctor
```

On Windows use `bin/aimora-open.ps1`. The workspace downloads public packages at specific revisions. A detached revision is expected for a pinned component.

## Parsing and readiness

### Unknown card

Confirm the active syntax profile, card family, spelling, field widths, and section. An unknown card is never interpreted by similarity.

### Continuation rejected

A continuation must immediately follow a compatible owner record and satisfy its field schema. Check accidental blank records, comments, and case boundaries.

### Node or component reference missing

Resolve the exact identifier and phase/terminal mapping. Fixed-field whitespace and case may be significant.

### Missing unit or base

State the engineering unit and per-unit base explicitly. Do not insert a guessed base to make the parser pass.

## Initialization failures

### Large initial residual

Check:

- contradictory initial voltages/currents/fluxes;
- infeasible switch state;
- machine operating point and mechanical torque;
- residual transformer flux;
- control integrator/limiter state;
- line/cable history initialization;
- source phase and reference convention.

A study may admit a declared startup transient, but it must not label an inconsistent state as steady initialization.

## Linear solve failures

### Singular nodal matrix

Common causes:

- island without reference;
- ideal voltage-source/constraint conflict;
- duplicate ideal constraints;
- all-open topology;
- zero impedance where an explicit ideal constraint is required;
- incorrect terminal numbering.

Inspect the reported node/component context before adding artificial conductance.

### Poor conditioning

Check units, extreme parameter ratios, scaling, and topology. Artificial damping changes the model and must not be introduced silently.

## Nonlinear convergence

### Residual does not decrease

Check device domain, Jacobian/residual consistency, scaling, limit transitions, event location, initial guess, and timestep. Review the component-level diagnostic rather than increasing iteration limits first.

### Chatter around a discontinuity

Confirm event hysteresis/debounce, exact priority, zero-crossing rule, and rollback. The solver should localize the event or issue a bounded warning; it must not loop indefinitely.

## EMT result problems

### Peak disappears from the figure

Use event-preserving downsampling and verify the CSV/full-resolution trace. The report renderer preserves declared events and local extrema; a third-party plot may not.

### KCL or energy residual spikes

Short spikes may coincide with ideal events, but their interpretation must follow the model contract. Persistent residuals suggest incorrect stamping, state acceptance, sign convention, or output reconstruction.

### Restart differs from uninterrupted run

Verify snapshot schema/revision, all model/control/event/history states, output cursor, and exact split boundary. Any omitted state invalidates deterministic replay.

## Line/cable constants

### Nonphysical matrix or negative/passivity result

Check conductor ordering, geometry, material data, earth return, sheath/bonding, unit conversions, and frequency. Inspect conditioning before applying a transformation.

### Fitted line unstable outside the sample band

A fit is valid only over its declared band and extrapolation policy. Review poles, delays, passivity certificate/enforcement, weighting, and uncertainty. Do not use out-of-band behavior as an engineering result.

## Transformer parameters

### Test reconstruction does not match

Check winding order, connection, base MVA/voltage, referred side, test temperature, loss convention, and whether the supplied tests are mutually sufficient. Non-identifiable parameters must remain reported as such.

## Reporting

### Report provider missing

The study may be planned or its provider has not been accepted. Do not substitute a generic template that invents claims. Register a provider only with a typed result and minimum useful report matrix.

### QA blocks publication

Read each issue code. Typical blockers are invalid result hashes, missing mandatory sections, malformed table shape/type, NaN/Inf, invalid log axes, missing figure accessibility text, dependency cycles, unresolved review comments, or stale approval.

### PDF unavailable

Portable TeX and other outputs can still be generated. Install and lock the admitted Tectonic profile only when PDF is required. Missing TeX is a toolchain diagnostic, not a reason to alter report semantics.

### Frozen report changed

A frozen report is immutable. Create a new revision with `supersedes`, review it, approve it, and freeze it. Do not overwrite the prior manifest or PDF.

## Documentation checks

```bash
julia --startup-file=no AIMORAResources/docs/check_content.jl
make -C AIMORAResources/docs build
```

Failures identify missing manual pages, uncovered cases, missing templates, broken local links, or documentation claims that exceed the implemented study catalogue.

## What to include in an issue

Provide:

- exact repository and commit revisions;
- operating system and Julia version;
- public case ID or minimal redistributable input;
- full typed diagnostic, not only a screenshot;
- command used;
- expected and actual behavior;
- whether the solver was active;
- result/report manifest hashes;
- any private/restricted material removed or replaced with a lawful fixture.
