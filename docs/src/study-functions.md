# `studies_by_domain`

Find the study types that belong to an engineering domain.

## Syntax

```julia
studies = AIMORA.StudyCatalog.studies_by_domain(domain)
```

## Description

The function returns the study definitions for one domain. Each definition includes a short identifier, a descriptive name and an implementation status. Calling this function does not start a simulation.

## Examples

### Find calculations for lines and cables

Load the [engineering package](api.md). Select the lines domain, keep the implemented entries and display their identifiers in alphabetical order.

```julia
using AIMORA
studies = AIMORA.StudyCatalog.studies_by_domain(:lines)
ids = [string(s.id) for s in studies if s.status == :implemented]
println(join(sort(ids), ", "))
```

**Output**

```text
cable_constants, line_constants
```

Use `cable_constants` for buried cable geometry and `line_constants` for overhead lines. To see the output of a cable calculation, [read a cable impedance scan](generated/cable-scan.md).

### List all implemented studies

```julia
for s in AIMORA.StudyCatalog.implemented_studies()
    println(s.id)
end
```

**Output for this revision**

```text
emt
line_constants
cable_constants
transformer_parameters
```

The list describes the installed package. The operations available in your session also depend on the active solver.

## Input argument

### domain

A Julia `Symbol` such as `:lines`, `:static` or `:dynamic`. Use the colon when entering a symbol. An unrecognized symbol returns an empty list.

## Output argument

### studies

A vector of study definitions. Read `s.id` for the identifier, `s.name` for the display name, `s.domain` for the domain and `s.status` for the implementation status.

## Related functions

| Call | Result |
| --- | --- |
| `AIMORA.StudyCatalog.available_studies()` | All study definitions, including planned studies. |
| `AIMORA.StudyCatalog.implemented_studies()` | The entries marked implemented. |
| `AIMORA.StudyCatalog.studies_by_status(:planned)` | Definitions reserved for future calculations. |

## See also

[Study index](generated/study-catalog.md) · [`solver_status`](solver-functions.md) · [Line and cable parameters](wideband-line-parameters.md)
