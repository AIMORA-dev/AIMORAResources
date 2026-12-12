# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
using AIMORAProject, Dates, UUIDs

function build_series_rlc_studio_project()
    lic = LicenceIdentity("MIT", "MIT License";
        uri = GlobalId("https://opensource.org/license/mit"))
    source = ProvenanceSource(ProjectId("source.classic_series_rlc"),
        "Classic EMTP case 0001, series RLC step; see adjacent SOURCE.md", lic;
        source_version = "ca4339d3f6f5d9f3dde377b4c96caeb21e466d00")
    ns = NamespaceId("aimora")
    id(text) = ObjectIdentity(ProjectId(text))
    point(x, y) = DrawingCoordinate(parse_exact_decimal(string(x)), parse_exact_decimal(string(y)))
    physical(text, unit; orientation = OrientationScalar) =
        PhysicalValue(ScalarQuantity(parse_exact_decimal(text), UnitId(unit), orientation), source)
    units = si_unit_registry()
    units = register_unit(units, UnitDefinition(UnitId("H"),
        DimensionVector((2, 1, -2, -2, 0, 0, 0)), ExactRational(1)))
    units = register_unit(units, UnitDefinition(UnitId("F"),
        DimensionVector((-2, -1, 4, 2, 0, 0, 0)), ExactRational(1)))

    registry = register_namespace(SemanticSchemaRegistry(), NamespaceRegistration(ns,
        UUID("1867e578-e373-4a38-a813-9703fe6c30ba"), lic, source))
    view = ProjectId("drawing.view.series_rlc")
    semantic_view = id("view.series_rlc")
    layer = ProjectId("drawing.layer.circuit")
    document = ProjectId("drawing.document.series_rlc")
    domain = electrical_dc_domain()
    carrier = CarrierIdentity(domain, ProjectId("carrier.circuit"))
    nodes = [GraphNode(id("node." * name), domain, [carrier], source)
        for name in ("source", "capacitor", "reference")]
    records, assets, ports = CanonicalRecord[], CanonicalAsset[], SemanticPort[]
    connections, semantic, projections = PhysicalConnection[], ViewProjection[], DrawingProjection[]
    routes, labels = DrawingRoute[], DrawingLabel[]
    view_schema = SemanticSchemaIdentity(UUID("e0448570-f937-4a81-887a-16824568f9b9"),
        ns, ProjectId("view.schematic"), v"1.0.0")
    registry = register_schema(registry, SemanticSchema(view_schema,
        [SchemaField("id", SchemaString; required = true)], source))
    push!(records, CanonicalRecord(semantic_view, view_schema,
        [CanonicalField("id", semantic_view.id.value)], source))
    function add_device(name, model, uuid, symbol, position, caption, caption_at, properties, terminals;
        show_values = false)
        owner = id("device." * name)
        type = SemanticTypeId(ns, ProjectId(model), v"1.0.0")
        schema = SemanticSchemaIdentity(UUID(uuid), ns, type.name, type.version)
        registry = register_schema(registry,
            SemanticSchema(schema, [SchemaField("id", SchemaString; required = true)], source))
        push!(records, CanonicalRecord(owner, schema, [CanonicalField("id", owner.id.value)], source))
        push!(assets, CanonicalAsset(owner, type, properties, StudyRealization[], source))
        projection = id("projection." * name)
        push!(semantic, ViewProjection(projection, semantic_view.id, owner.id, source))
        bindings = DrawingTerminalBinding[]
        for (role, node, geometry) in terminals
            terminal = id(owner.id.value * "." * role)
            connection = id("connection." * name * "." * role)
            push!(bindings, DrawingTerminalBinding(terminal.id, symbol, role))
            push!(ports, SemanticPort(terminal, owner.id, domain, PortBidirectional, [carrier], source))
            push!(connections, PhysicalConnection(connection, terminal.id, ProjectId("node." * node),
                [CarrierMapping(carrier, carrier)], source))
            push!(routes, DrawingRoute(id("route." * name * "." * role), view, layer,
                [point(coords...) for coords in geometry], source; semantic_connection = connection.id))
        end
        push!(projections, DrawingProjection(id("drawing." * name), view, projection.id,
            layer, point(position...), parse_exact_decimal("0"), parse_exact_decimal("1"), source;
            terminal_bindings = bindings))
        push!(labels, DrawingLabel(id("label." * name), view, layer, point(caption_at...), caption, source;
            bound_owner = show_values ? owner.id : nothing,
            bound_field = show_values ? "electrical_values" : nothing))
    end
    property(name, value) = AssetProperty(FieldPath("electrical." * name), value, source)
    add_device("source", "asset.step_voltage_source", "239609aa-e998-4bdb-9892-39658ac65bfb",
        "power.step_voltage_source", (0, 0), "1 V step", (12, 4),
        [property("step_voltage", physical("1", "V"; orientation = OrientationInstantaneous))],
        [("positive", "source", [(0, 10), (0, 35)]),
         ("negative", "reference", [(0, -10), (0, -35), (50, -35)])])
    add_device("series", "asset.series_rl_branch", "5a722051-757a-49e2-ade9-642d36beb69c",
        "passive.series_rl_branch", (50, 35), "Series R–L", (32, 57),
        [property("resistance", physical("1.5811", "ohm")), property("inductance", physical("0.005", "H"))],
        [("in", "source", [(30, 35), (0, 35)]), ("out", "capacitor", [(70, 35), (100, 35)])];
        show_values = true)
    add_device("capacitor", "asset.shunt_capacitor", "605aa3ce-af5d-4ed7-9f31-cf62b8288788",
        "passive.shunt_capacitor", (100, 0), "5 µF capacitor", (112, 4),
        [property("capacitance", physical("0.000005", "F"))],
        [("bus", "capacitor", [(100, 10), (100, 35)]),
         ("return", "reference", [(100, -10), (100, -35), (50, -35)])])
    push!(labels, DrawingLabel(id("label.reference"), view, layer, point(34, -42), "0 V reference", source))

    study_schema = SemanticSchemaIdentity(UUID("ae90f5e1-c8c4-498a-bce1-ed44a321c062"),
        ns, ProjectId("study.series_rlc_step"), v"1.0.0")
    seconds = QuantityConstraint(lookup_unit(units, UnitId("s")).dimension, [OrientationScalar])
    registry = register_schema(registry, SemanticSchema(study_schema,
        [SchemaField(name, SchemaQuantity; required = true, constraints = [seconds])
            for name in ("timestep", "duration")], source))
    push!(records, CanonicalRecord(id("study.transient"), study_schema,
        [CanonicalField("timestep", physical("0.00001", "s")),
         CanonicalField("duration", physical("0.01", "s"))], source))
    graphs = SemanticGraphs(; nodes, ports, physical_connections = connections, view_projections = semantic)
    drawings = DrawingWorkspace(;
        documents = [DrawingDocument(ObjectIdentity(document), "Series RLC step", [view], ProjectId[], source)],
        views = [DrawingView(ObjectIdentity(view), document, "Circuit", DrawingModelSpace, source;
            semantic_view = semantic_view.id)],
        layers = [DrawingLayer(ObjectIdentity(layer), document, "Circuit", source)],
        projections, routes, labels)
    metadata = ProjectMetadata(id("project.classic_series_rlc"), "Series RLC step", ns,
        v"1.0.0", DateTime(2026, 12, 4), source)
    return CanonicalProject(metadata, registry, units, records, graphs, AssetLibrary(; assets),
        HierarchyModel(), ControlSystem(), EventScenarioModel(), OrchestrationModel(), drawings)
end

if abspath(PROGRAM_FILE) == @__FILE__
    path = only(ARGS)
    project = build_series_rlc_studio_project()
    series_rlc_study_input(project)
    result = save_project(path, project)
    result.value === nothing && error("Could not save the series RLC Studio project: $(result.diagnostics)")
end
