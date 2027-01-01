# Solver access and calculation settings

Install the [engineering package](api.md) to work with model definitions and project data. For network execution, use the access instructions supplied with your distribution. [Research and industry access](https://github.com/AIMORA-dev/.github/blob/main/ACCESS.md) is arranged through AIMORA.

## Check your installation

`AIMORA.jl` owns the public backend interface. A backend reports metadata and a typed capability inventory, prepares a study, executes it, and supports state snapshot/restore when the capability requires restart or rollback.

The public engine must load without the production backend. This allows schemas, project data, catalogues, open models, validation helpers, and planned interfaces to remain usable in public or teaching installations.

## Production activation

The public package can always inspect backend availability explicitly:

```julia
using AIMORA
AIMORA.solver_status()
```

Loading a backend selects a calculation engine for the current process. The selection leaves project data unchanged. A backend can be present even when your license has expired.

### Activate a Windows device

The desktop runtime is in private testing. There is no public installer. [Request access](getting-started.md#Apply-for-a-license) through AIMORA Center. The following Windows instructions apply only if you already have an authorized installation. Use the same account in Center and Studio.

### First study with browser activation

1. Choose **Activate AIMORA** in Studio or start a study from an interactive Windows terminal. The Windows assistant opens Center.
2. Sign in with the approved account. Check that the eight characters in Center match the code on the computer. Cancel if they differ.
3. Review the device, duration and agreement. Accept the terms to start your license. Keep the assistant open until it confirms installation.

The assistant verifies the signed license before replacing any installed file. A script started through OpenWorkspace continues after successful activation. Studio and scripts reuse the same activation in your Windows profile.

### Launch a licensed study from Julia

You can import the public package, inspect the study catalog and prepare inputs before activating a license. Install the authorized Windows runtime separately and open a new Julia session so that it can find the installation.

```julia
using AIMORA
AIMORA.activate_license!()
AIMORA.run_licensed("study.jl")
```

The first call opens Center. To use a signed file instead, replace the activation call with `AIMORA.activate_license!(file="aimora.lic")`. Subsequent studies need only the launch call while the license remains valid. Keep activation outside the study script.

The launcher starts a separate process with the verified runtime. It uses the installation project and Julia standard libraries. Write results to a file if your plotting or analysis packages are installed only in the calling environment. The script runs only after access checks pass. The original Julia session stays in public mode. A call to `AIMORA.solver_status()` in that session reports its own backend. Check the runtime from inside the study with `AIMORA.require_solver()`. A missing or invalid license stops the study before its first instruction.

### Renew or change computers

Accept the renewal in Center and choose **License → Install renewal** in Studio or run `aimora-open renew`. A remembered sign-in does not extend the license. Batch jobs need prior activation.

For a replacement computer, run `Activate.cmd -DeviceCode` on the new PC. Submit its code in **My licenses** and wait for owner approval. If the device has no usable TPM, request a software exception through Messages. Use `Activate.cmd -Software` after approval.

### Manual installation

For installations without browser activation, use the device code to accept the agreement in Center. Download the file and run `Activate.cmd -LicensePath "C:\Downloads\aimora.lic"` with its actual path. Use `AIMORA.cmd license-example.jl` in the installation folder to check access. If Windows reports a clock error, synchronize the system time before retrying.

## Calculation capabilities

At the pinned solver revision the backend advertises typed capabilities for:

- time-domain EMT execution;
- EMT state snapshots;
- coupled-line frequency-domain fitting;
- coupled frequency-dependent line runtime;
- transformer/reactor apparatus execution;
- modern phase-domain electromechanical machine families.

The capability list is authoritative for admission. A study request that needs an absent capability must fail before execution.

## Numerical ownership

The activated backend owns:

- companion-form kernels;
- nodal/MNA assembly and solve;
- scaled nonlinear residual/Jacobian solve;
- topology and switching updates;
- timestep orchestration;
- rollback and checkpoint state;
- performance/accelerator integration.

Public equipment models own engineering identity, parameters, units, state semantics, readiness, and public results. Private storage layout is not part of the project or report schema.

## Fixed-step EMT execution

A typical step is:

1. establish the exact next boundary from timestep, event, and sampled-task schedules;
2. stamp linear companions and sources;
3. assemble nonlinear residual/Jacobian contributions;
4. solve nodal/MNA equations using declared scaling and tolerances;
5. localize or refine discontinuities when required;
6. accept component, control, machine, line-history, and measurement state;
7. emit typed outputs;
8. retain rollback/checkpoint information.

Rejected trials restore all continuous, discrete, history, event, task, and output state. Partial state acceptance is prohibited.

## Nonlinear convergence diagnostics

A nonlinear solve reports at least:

- iteration count;
- scaled residual norm;
- update norm;
- active constraints/limits;
- discontinuity or event context;
- failure component/node when available;
- timestep/refinement action;
- whether rollback was exact.

Failure does not produce a plausible-looking trace. The typed result records the failure boundary and admitted partial products, if any.

## Snapshot and restart

A valid snapshot includes every state required to reproduce continuation:

- component history sources;
- nonlinear internal state;
- line/cable delay and rational states;
- machine electrical/mechanical/control state;
- switch and event state;
- sampled-task clocks and held values;
- measurement/filter/channel state;
- output cursor and requested accumulators;
- solver/backend schema and revision identity.

Restoring an incompatible snapshot is refused. Exact split-run replay is a qualification requirement for capabilities that claim deterministic restart.

## CPU and accelerator behavior

CPU is the portable baseline. Optional acceleration is selected explicitly and must preserve the same declared fidelity, tolerances, result semantics, and deterministic-reduction contract. Hardware absence is not counted as a passing accelerator test. Crossover points are measured rather than assumed.

## Solver diagnostics

From a public contributor checkout:

```bash
julia --startup-file=no --project=AIMORA.jl -e 'using AIMORA; @show AIMORA.solver_status()'
julia --startup-file=no --project=AIMORA.jl -e 'using Pkg; Pkg.test()'
```

Common states:

| State | Meaning | Action |
| --- | --- | --- |
| public engine loaded; no backend | schemas and public APIs are available, production solve is unavailable | initialize/authorize the solver and activate it explicitly |
| backend activated; capability absent | installed backend does not implement the requested study/fidelity | select an admitted capability or stop; do not downgrade silently |
| source/runtime incomplete | a required public package or authorized backend component is missing | restore the exact supported distribution revisions |
| result nonconverged | numerical admission succeeded but solve criteria failed | inspect readiness, scaling, events, model domain, and timestep |
| snapshot incompatible | schema/revision/state inventory differs | restart from a compatible snapshot or initial state |

## Public safety boundary

Documentation describes solver behavior, interfaces, diagnostics, and acceptance criteria. It does not publish proprietary numerical source or private qualification data. Reports consume public typed results and metadata, never private arrays.
