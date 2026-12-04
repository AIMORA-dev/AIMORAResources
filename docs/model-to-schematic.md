# Generate an editable schematic from Julia

The development workflow executes a trusted Julia file that returns canonical AIMORA objects, validates those objects, and calls the same Julia-owned layout engine used by the native service. It does not parse source text or infer connectivity from variable names. Do not execute model files from untrusted sources.

From the AIMORA workspace, run:

```text
julia bin/aimora.jl schematic network.jl MyProject
julia bin/aimora.jl schematic network.jl MyProject --open
```

Directory output uses `MyProject/project.aimora.yaml`. A compact output path ending in `.aimora.yaml` is also supported. An existing output project is not overwritten. Optional `--open` uses the existing Studio launcher after saving; omit it for headless generation.

## Recover a published project after interrupted output

If generation stops before you see its completion message, check the destination you supplied. For directory output, the saved project is `MyProject/project.aimora.yaml`. Open that file through Studio’s File menu or run `julia bin/aimora.jl studio MyProject/project.aimora.yaml`. Studio validates the root and its included sections as ordinary project data. Keep the directory together.

If a retry reports `Refusing to overwrite an existing project`, use the exact project path printed in the error. After checking that it is the intended project, open it directly. Use a new destination when you want a separate generation. A destination without a saved project root can be retried if the destination directory itself is absent.

## Trusted model contract

The model file must define this contract:

```julia
using AIMORAProject, AIMORALayout

function studio_model()
    # Build or load a fully valid canonical project with supported semantic views.
    project = open_project("source/project.aimora.yaml").value.project
    view = only(project.drawings.views)
    layer = only(project.drawings.layers)
    request = LayoutRequest(view.identity.id, layer.identity.id, view.provenance)
    return (project = project, request = request)
end
```

For projects with multiple views or layers, select their explicit stable canonical identities instead of `only`. Existing layout modes include initial, full, local and incremental arrangement. Requests can carry node dimensions, labels, manual record identities, repeated bays and rank hints. Choose the appropriate supported mode and constraints explicitly; do not assume a complete reset preserves all manual positioning.

Generated output contains canonical editable drawing records rather than an exported picture. Layout checks that the physical model hash is unchanged. Visual routes do not create connections, alter cable parameters, merge buses or derive topology from crossings. Model validation remains mandatory before generation and after layout.

A trusted model can name a registered visual port explicitly when the author knows which canonical terminal it represents. With the registered bus example’s `view` and `layer`, the following request sends `port.demo` to the right visual port of the busbar.

```julia
binding = DrawingTerminalBinding(ProjectId("port.demo"), "power.busbar", "right")
request = LayoutRequest(view.identity.id, layer.identity.id, view.provenance;
    terminal_bindings = [binding])
```

The projection stores the explicit canonical terminal, registered symbol and visual port. On regeneration Layout uses the registered symbol and the saved projection’s rotation and scale to place the connected route endpoint, even if the request omits the original declaration. Conflicting visual-port declarations and unknown terminals are rejected. Numeric `terminal_anchors` remain available for trusted models that supply exact drawing offsets.

Standard AC and DC graph nodes use the registered neutral electrical terminal representation. The drawing symbol preserves the node’s graph identity and does not establish additional equipment or connectivity.

## Current boundary

The generator derives the admitted component inventory from canonical records/assets and typed graphs and creates missing view projections; manually positioned drawing projections are not required. Registered symbols are resolved from explicit catalogue bindings. An explicit `LayoutRequest` and supported semantic-view owner are still required. Missing symbol support and unverified terminal mappings remain bounded diagnostics, not evidence that every electrical device is integrated. Do not interpret successful saving as qualification of a numerical model or study.

The repository includes a structural registered-bus example with one existing typed connection and no manually placed projections. Generate a new project directory with `julia bin/aimora.jl schematic AIMORAResources/docs/examples/registered_bus_schematic.jl MyBusProject`; add `--open` to launch its saved view. The registered bus symbol and the neutral graph-node terminal have distinct identities. Automatic terminal assignment and the example’s numerical study journey remain outside this workflow. The example reuses public canonical-contract examples, not a private playground or numerical solve.

The CLI does not yet provide persistent algorithm-recipe metadata, cancellation, complete obstacle-aware routing metrics or an integrated one-operation desktop undo journey. Native manual editing, installed application behavior and cross-platform regeneration require their own qualification. No mathematical global-optimality or full electrical-model coverage claim is made.

Authoritative model and view documents remain separate from derived `results/` and `.aimora-cache/` content. The generator uses AIMORA's existing project format rather than a second schematic format.
