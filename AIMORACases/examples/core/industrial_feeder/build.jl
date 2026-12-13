# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
using AIMORAProject, AIMORACatalogs, AIMORASymbols, Dates, UUIDs, SHA

"""Build an original, de-energized industrial distribution drawing. No study realization."""
function industrial_feeder()
    id(s) = ObjectIdentity(ProjectId(s))
    dec(x) = parse_exact_decimal(string(x))
    point(x, y) = DrawingCoordinate(dec(x), dec(y))
    licence = LicenceIdentity("PolyForm-Noncommercial-1.0.0", "PolyForm Noncommercial 1.0.0")
    src = ProvenanceSource(ProjectId("source.pump_station"), "AIMORA original training drawing",
        licence; source_version = "1.0.0")
    ns = NamespaceId("aimora")
    root = UUID("1867e578-e373-4a38-a813-9703fe6c30ba")
    registry = register_namespace(SemanticSchemaRegistry(), NamespaceRegistration(ns, root, licence, src))
    schema(kind) = SemanticSchemaIdentity(uuid5(root, kind), ns, ProjectId(kind), v"1.0.0")
    catalog = Dict(entry.symbol_id => entry.catalogue_id for entry in equipment_terminal_inventory())
    digest = ContentDigest(bytes2hex(sha256(read(joinpath(pkgdir(AIMORACatalogs), "equipment", "system.toml")))))
    symbols = AIMORASymbols.load_library(pkgdir(AIMORASymbols)).symbols
    motor_spec = only(s for s in AIMORACatalogs.THREE_PHASE_AUTHORING if s.symbol == "machine.induction_motor")
    catalog[motor_spec.symbol] = motor_spec.id
    transformer = equipment_model_definitions()["transformer.two_winding"]
    domain = electrical_ac_domain()
    carrier = CarrierIdentity(domain, ProjectId("carrier.three_phase"))
    units = si_unit_registry()
    doc = ProjectId("drawing.station")
    layer = ProjectId("layer.power")
    notes = ProjectId("layer.annotations")
    layers = [DrawingLayer(ObjectIdentity(layer), doc, "Power", src),
        DrawingLayer(ObjectIdentity(notes), doc, "Annotations", src)]
    styles = DrawingStyle[]
    prop(key, value) = DrawingStyleProperty(ProjectId("property." * key), value)
    for (key, size, bold) in (("tag", 9, true), ("note", 8, false), ("heading", 13, true))
        push!(styles, DrawingStyle(id("style." * key), doc, key, DrawingTextStyle,
            [prop("font_point_size", dec(size)), prop("font_bold", bold)], src))
    end
    for (key, width) in (("bus", 2), ("rule", 0.4))
        push!(styles, DrawingStyle(id("style." * key), doc, key, DrawingLineStyle,
            [prop("stroke_width", dec(width)), prop("plot_lineweight", dec(width))], src))
    end
    records, assets = CanonicalRecord[], CanonicalAsset[]
    nodes, ports, wires = GraphNode[], SemanticPort[], PhysicalConnection[]
    semantics, placements, routes = ViewProjection[], DrawingProjection[], DrawingRoute[]
    labels, entities = DrawingLabel[], DrawingEntity[]
    views, sheets, windows = DrawingView[], DrawingSheet[], DrawingViewport[]
    kinds = Set{String}()
    function record(owner, kind, name, nameplate = "")
        fields = [CanonicalField("id", owner.id.value), CanonicalField("name", name)]
        if kind == motor_spec.model
            for role in motor_spec.terminals
                push!(fields, CanonicalField("terminal_" * role, owner.id.value * "." * role))
            end
            push!(fields, CanonicalField("display_name", motor_spec.label))
        else
            push!(fields, CanonicalField("nameplate", nameplate))
        end
        if !(kind in kinds)
            registry = register_schema(registry, SemanticSchema(schema(kind),
                [SchemaField(field.name, SchemaString; required = true) for field in fields], src))
            push!(kinds, kind)
        end
        push!(records, CanonicalRecord(owner, schema(kind), fields, src))
    end
    model(page) = ProjectId("model." * page)
    semantic(page) = ProjectId("view." * page)
    function label(page, key, x, y, text; style = "note", owner = nothing, field = "designator")
        push!(labels, DrawingLabel(id("text.$page.$key"), model(page), notes, point(x,y), text, src;
            style = ProjectId("style." * style), bound_owner = owner,
            bound_field = isnothing(owner) ? nothing : field))
    end
    function line(page, key, a, b; style = "rule")
        push!(entities, DrawingEntity(id("line.$page.$key"), model(page), notes,
            ProjectId("entity.line"), [point(a...), point(b...)], src; style = ProjectId("style." * style)))
    end
    for (page, name, heading) in (("overview", "Incoming supply and distribution", "01   /   POWER DISTRIBUTION"),
            ("panel", "Panel LP-2 outgoing ways", "02   /   PANEL LP-2"))
        record(ObjectIdentity(semantic(page)), "view.schematic", name)
        paper = ProjectId("paper." * page)
        push!(views, DrawingView(ObjectIdentity(model(page)), doc, name * " · model", DrawingModelSpace, src;
            semantic_view = semantic(page)), DrawingView(ObjectIdentity(paper), doc, "Sheet · " * name,
            DrawingPaperSpace, src))
        sheet = id("sheet." * page)
        push!(sheets, DrawingSheet(sheet, doc, paper, name, dec(841), dec(594), src;
            frame = DrawingSheetFrame(dec(12), 8, 6),
            title = DrawingTitleBlock([DrawingSheetRevision("A", "Training issue", "AIMORA", "")])))
        push!(windows, DrawingViewport(id("window." * page), sheet.id, model(page), point(0,0),
            dec(809), dec(562), dec(1), dec(0), [layer, notes], src))
        label(page, "title", 30, 45, heading; style = "heading")
        line(page, "top", (30,58), (810,58))
        line(page, "rail", (633,75), (633,530))
        label(page, "legend", 652, 98, "READING KEY"; style = "tag")
        for (i, text) in enumerate(("Q    Circuit breaker", "T    Transformer", "W    Power cable",
                "M    Motor symbol", "LP   Distribution panel", "Dot   Joined conductors",
                "Arrow   Sheet / zone", "One stroke per 3-phase path"))
            label(page, "key$i", 652, 110 + 19i, text)
        end
        line(page, "key", (652,285), (810,285))
        label(page, "state", 652, 315, "ISOLATED"; style = "tag")
        for (i, text) in enumerate(("All breakers shown open.", "Visual-only equipment.", "No study assigned.",
                "Cable lengths are specified", "independently of geometry."))
            label(page, "limit$i", 652, 330 + 19i, text)
        end
    end
    function node(name, x, y)
        identity = id("node." * name)
        any(n -> n.identity == identity, nodes) || push!(nodes, GraphNode(identity, domain, [carrier], src))
        return (identity.id, (x,y))
    end
    function device(page, tag, symbol, x, y, rotation, pins; length_m = nothing, caption = nothing)
        owner = id("asset." * lowercase(tag))
        kind = symbol == motor_spec.symbol ? motor_spec.model : "equipment." * symbol
        exists = any(a -> a.identity.id == owner.id, assets)
        if !exists
            record(owner, kind, tag, something(caption, ""))
            hash = symbol == motor_spec.symbol ?
                ContentDigest(bytes2hex(sha256(AIMORACatalogs.authoring_signature(motor_spec)))) : digest
            binding = CatalogBinding(ProjectReference(ReferenceCatalog, GlobalId(catalog[symbol])), v"1.0.0", hash, src)
            properties = AssetProperty[]
            rating(path, number, unit) = push!(properties, AssetProperty(FieldPath(path),
                PhysicalValue(ScalarQuantity(dec(number), UnitId(unit), OrientationScalar), src), src))
            if symbol == transformer["symbol"]
                for key in ("id", "version")
                    push!(properties, AssetProperty(FieldPath("model.$key"), transformer[key], src))
                end
                fingerprint = bytes2hex(sha256(equipment_model_signature(transformer)))
                push!(properties, AssetProperty(FieldPath("model.definition_sha256"), fingerprint, src))
                for port in transformer["ports"]
                    role = port["role"]
                    for (field, value) in (("phases", join(port["phases"])), ("sequence", port["sequence"]),
                            ("end_number", port["end_number"]))
                        push!(properties, AssetProperty(FieldPath("terminal.$role.$field"), value, src))
                    end
                end
                rating("nameplate.primary.voltage", "11", "kV")
                rating("nameplate.secondary.voltage", "0.4", "kV")
                rating("nameplate.primary.rating", "0.630", "MVA")
                rating("nameplate.secondary.rating", "0.630", "MVA")
            elseif symbol == motor_spec.symbol
                rating("nameplate.output", "30000", "W")
            end
            if !isnothing(length_m)
                value = PhysicalValue(ScalarQuantity(dec(length_m), UnitId("m"), OrientationScalar), src)
                push!(properties, AssetProperty(FieldPath("electrical.length"), value, src))
            end
            push!(assets, CanonicalAsset(owner, SemanticTypeId(ns, ProjectId(kind), v"1.0.0"),
                properties, StudyRealization[], src; catalog = binding))
        end
        projection = id("projection.$page.$tag")
        push!(semantics, ViewProjection(projection, semantic(page), owner.id, src))
        bindings = DrawingTerminalBinding[]
        for (role, destination) in pins
            terminal = id(owner.id.value * "." * role)
            push!(bindings, DrawingTerminalBinding(terminal.id, symbol, role))
            exists || push!(ports, SemanticPort(terminal, owner.id, domain, PortBidirectional, [carrier], src))
            isnothing(destination) && continue
            net, stop = destination
            # Each drop meets the shared bus directly at its own tap.
            isnothing(stop[1]) && (stop = (x, stop[2]))
            connection = id("connection.$tag.$role")
            if !exists
                push!(wires, PhysicalConnection(connection, terminal.id, net, [CarrierMapping(carrier, carrier)], src))
            else
                @assert only(filter(w -> w.identity == connection, wires)).node == net
            end
            offset = AIMORASymbols.symbol_terminal_anchor(symbols[symbol], role; rotation_degrees = rotation).position
            local a, b = x + Int(offset.x.value), y + Int(offset.y.value)
            path = [point(a,b)]
            a != stop[1] && b != stop[2] && push!(path, point(a,stop[2]))
            push!(path, point(stop...))
            push!(routes, DrawingRoute(id("wire.$page.$tag.$role"), model(page), layer, path, src;
                semantic_connection = connection.id))
        end
        push!(placements, DrawingProjection(id("drawing.$page.$tag"), model(page), projection.id,
            layer, point(x,y), dec(rotation), dec(1), src; terminal_bindings = bindings))
        symbol == motor_spec.symbol && return
        label(page, tag, x+17, y-2, ""; style = "tag", owner = owner.id)
        if symbol == transformer["symbol"]
            label(page, "$tag.info", x+17, y+17, ""; owner = owner.id, field = "nameplate")
        end
        if !isnothing(length_m)
            label(page, "$tag.length", x+17, y+17, ""; owner = owner.id, field = "electrical_values")
        elseif !isnothing(caption)
            label(page, "$tag.info", x+17, y+17, ""; owner = owner.id, field = "nameplate")
        end
    end
    breaker(page, tag, x, y, top, bottom) = device(page, tag, "switching.circuit_breaker",
        x, y, 90, [("incoming", top), ("outgoing", bottom)]; caption = "OPEN")
    function bus(page, key, text, y, xs)
        line(page, key, (first(xs)-18,y), (last(xs)+18,y); style = "bus")
        label(page, key, first(xs)+12, y-12, text; style = "tag")
        for x in xs
            push!(entities, DrawingEntity(id("tap.$page.$key.x$x"), model(page), notes,
                ProjectId("entity.circle"), [point(x,y), point(x+2,y)], src; style = ProjectId("style.bus")))
        end
        return node(key, nothing, y)
    end
    function arrow(page, x, y, target)
        line(page, "arrowleft", (x-5,y-7), (x,y))
        line(page, "arrowright", (x+5,y-7), (x,y))
        label(page, "destination", x+17, y, target; style = "tag")
        label(page, "continuation", x-75, y, ""; style = "tag",
            owner = ProjectId("asset.w21"), field = "continuation")
    end
    a, b = "overview", "panel"
    supply = node("supply", 350, 110)
    device(a, "G01", "power.source", 350, 85, 0, [("positive", supply), ("negative", nothing)]; caption = "11 kV / 50 Hz")
    mv = bus(a, "mv", "MV-1   /   11 kV", 175, [110,350,530])
    breaker(a, "Q01", 350, 135, supply, mv)
    primary = node("primary", 110, 250)
    breaker(a, "Q11", 110, 215, mv, primary)
    lv = bus(a, "lv", "LV-1   /   400 V", 335, [110,350])
    device(a, "T01", "transformer.two_winding", 110, 278, 90,
        [("primary", primary), ("secondary", lv)])
    remote = node("remote", 350, 250)
    breaker(a, "Q12", 350, 215, mv, remote)
    device(a, "L12", "load.static", 350, 278, 180, [("supply", remote)]; caption = "North plant")
    breaker(a, "Q13", 530, 215, mv, nothing)
    label(a, "spare", 510, 255, "SPARE"; style = "tag")
    motor = node("motor", 110, 454)
    breaker(a, "Q21", 110, 382, lv, motor)
    device(a, "M01", motor_spec.symbol, 110, 468, 90, [("terminal", motor)]; caption = "Pump")
    feed = node("feed", 350, 410)
    breaker(a, "Q22", 350, 382, lv, feed)
    panel = node("panel", 350, 510)
    device(a, "W21", "network.cable", 350, 455, 90, [("from", feed), ("to", panel)]; length_m = 85)
    arrow(a, 350, 510, "TO LP-2    02 / A4")
    arrow(b, 350, 85, "FROM LV-1    01 / F4")
    device(b, "W21", "network.cable", 350, 125, 90,
        [("from", node("feed",350,85)), ("to", node("panel",350,155))]; length_m = 85)
    local_bus = bus(b, "distribution", "LP-2   /   400 V", 223, [75,210,350,465,575])
    breaker(b, "Q30", 350, 183, node("panel",350,155), local_bus)
    for (i, (x, destination, distance)) in enumerate(((75,"Lighting",35), (210,"Ventilation",48),
            (350,"Instruments",26), (465,"Workshop",72)))
        outgoing = node("out$i", x, 305)
        load = node("load$i", x, 400)
        breaker(b, "Q3$i", x, 266, local_bus, outgoing)
        device(b, "W3$i", "network.cable", x, 350, 90, [("from", outgoing), ("to", load)]; length_m = distance)
        device(b, "L3$i", "load.static", x, 435, 180, [("supply", load)]; caption = destination)
    end
    breaker(b, "Q35", 575, 266, local_bus, nothing)
    label(b, "spare", 555, 315, "SPARE"; style = "tag")
    document = DrawingDocument(ObjectIdentity(doc), "Pump station", [v.identity.id for v in views],
        [sheet.identity.id for sheet in sheets], src)
    workspace = DrawingWorkspace(; documents = [document], views, sheets, viewports = windows, layers,
        styles, projections = placements, routes, labels, entities)
    graphs = SemanticGraphs(; nodes, ports, physical_connections = wires, view_projections = semantics)
    metadata = ProjectMetadata(id("project.pump_station"), "Pump station   /   Electrical distribution",
        ns, v"1.0.0", DateTime(2026,12,12), src)
    return CanonicalProject(metadata, registry, units, records, graphs, AssetLibrary(; assets),
        HierarchyModel(), ControlSystem(), EventScenarioModel(), OrchestrationModel(), workspace)
end

if abspath(PROGRAM_FILE) == @__FILE__
    result = save_project(only(ARGS), industrial_feeder())
    isnothing(result.value) && error(string(result.diagnostics))
end
