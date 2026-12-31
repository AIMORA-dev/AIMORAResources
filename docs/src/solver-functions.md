# solver_status

Get the solver state for the current Julia session.

## Syntax

```julia
state = AIMORA.solver_status()
active = AIMORA.solver_available()
AIMORA.require_solver()
```

## Description

Use `solver_status()` when you need the operating mode or solver identity. Use `solver_available()` for a yes or no test. Call `require_solver()` at the start of a script that cannot continue without an active solver. These functions take no arguments.

## Example

### Check the current session

After [loading the package](api.md), read the status once and print the operating mode.

```julia
using AIMORA
state = AIMORA.solver_status()
println(state.mode)
```

**Output in a public session without an active solver**

```text
open_core
```

You can still inspect the [study definitions](study-functions.md) and work with the [recorded examples](example-catalog.md). For a production network run, follow the activation instructions supplied with your distribution.

## Output arguments

| Field | Meaning |
| --- | --- |
| `state.available` | `true` when a solver is active and `false` otherwise. |
| `state.mode` | `:open_core` or `:full_engine`. |
| `state.source` | The source reported by the current session. |
| `state.backend` | Solver metadata, or `nothing` when no solver is active. |

## Errors

`require_solver()` raises an error when the session has no active solver. With an active solver it returns `nothing`. Check the individual study requirements before running the case.

## See also

[Solver settings](solver-reference.md) · [Study availability](study-reference.md) · [Troubleshooting](troubleshooting.md)

## API details

```@docs
AIMORA.solver_available
AIMORA.solver_status
AIMORA.require_solver
```
