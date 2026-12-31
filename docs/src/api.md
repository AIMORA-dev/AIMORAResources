# Programming interface

Use the AIMORA package to inspect study definitions and prepare input data. Production network execution requires a compatible solver.

## Install the package

Open Julia 1.10 or later in a writable directory. Use a separate environment for each project.

```julia
using Pkg
Pkg.activate("aimora-study")
Pkg.add(url="https://github.com/AIMORA-dev/AIMORA.jl")
using AIMORA
```

Keep the project and manifest files to record the installed revision.

## List study identifiers

```julia
for study in AIMORA.StudyCatalog.available_studies()
    println(study.id)
end
```

Use the identifier to locate a study in the [study index](generated/study-catalog.md). Check the model requirements before preparing a run.

## Engine availability

```@docs
AIMORA.solver_available
AIMORA.solver_status
AIMORA.require_solver
```
