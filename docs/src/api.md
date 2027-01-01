# Function reference

Use the study functions to find a calculation by name or application. Use the solver functions to check whether the current Julia session can run a licensed network study.

| Function | Description |
| --- | --- |
| [`available_studies`](study-functions.md) | List all study definitions. |
| [`implemented_studies`](study-functions.md) | List the study types with an execution path. |
| [`studies_by_domain`](study-functions.md) | Select studies for a particular engineering domain. |
| [`studies_by_status`](study-functions.md) | Select studies by implementation status. |
| [`solver_available`](solver-functions.md) | Check whether a solver is active. |
| [`solver_status`](solver-functions.md) | Get the current operating mode and solver information. |
| [`require_solver`](solver-functions.md) | Stop a script if a solver is required and none is active. |

## Install the engineering package

Start Julia 1.10 or later in a writable folder. Run the following commands once to create an environment named `aimora-study` and install the public package.

```julia
using Pkg
Pkg.activate("aimora-study")
Pkg.add(url="https://github.com/AIMORA-dev/AIMORA.jl")
using AIMORA
```

## Reopen a project

Start Julia in the same folder and activate the environment. The project and manifest files record which packages were installed.

```julia
using Pkg
Pkg.activate("aimora-study")
using AIMORA
```

## See also

[Find a study](study-functions.md) · [Examples](example-catalog.md) · [Troubleshooting](troubleshooting.md)
