# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
using AIMORAProject, AIMORACatalogs, AIMORASymbols, Dates, UUIDs, SHA

"""Balanced three-phase feeder with explicit series parameters and two load cases."""
function balanced_feeder(; fixed_line=false, calculations=false, length_locked::Union{Nothing,Bool}=nothing)
    !isnothing(length_locked) && (fixed_line || !calculations) &&
        throw(ArgumentError("Set the cable lock only on the 400 V calculator example."))
    id(s) = ObjectIdentity(ProjectId(s))
    dec(x) = parse_exact_decimal(string(x))
    point(x, y) = DrawingCoordinate(dec(x), dec(y))
    licence = LicenceIdentity("PolyForm-Noncommercial-1.0.0", "PolyForm Noncommercial 1.0.0")
    src = ProvenanceSource(ProjectId(fixed_line ? "source.c01" : "source.lv400"), "AIMORA synthetic balanced feeder",
        licence; source_version = "1.0.0")
    ns = NamespaceId("aimora")
    root = UUID("1867e578-e373-4a38-a813-9703fe6c30ba")
    registry = register_namespace(SemanticSchemaRegistry(), NamespaceRegistration(ns, root, licence, src))
    schema(kind) = SemanticSchemaIdentity(uuid5(root, kind), ns, ProjectId(kind), v"1.0.0")
    symbols = AIMORASymbols.load_library(pkgdir(AIMORASymbols)).symbols
    models = equipment_model_definitions()
    domain = electrical_ac_domain()
    carrier = CarrierIdentity(domain, ProjectId("carrier.three_phase"))
    units = balanced_feeder_units(; calculations=calculations || fixed_line)
    doc = ProjectId("drawing.feeder")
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
    function record(owner, kind, name, roles = ())
        fields = [CanonicalField("id",owner.id.value), CanonicalField("name",name)]
        for role in roles
            push!(fields,CanonicalField("terminal_" * role,owner.id.value * "." * role))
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
    pages = fixed_line ? (("overview","11 kV feeder","01   /   GRID TO LOAD"),) : (("overview", "Incoming supply and distribution", "01   /   GRID TO LV BOARD"),
            ("panel", "Panel LP-2 outgoing ways", "02   /   PANEL LP-2"))
    for (page,name,heading) in pages
        record(ObjectIdentity(semantic(page)), "view.schematic", name)
        paper = ProjectId("paper." * page)
        push!(views, DrawingView(ObjectIdentity(model(page)), doc, name * " · model", DrawingModelSpace, src;
            semantic_view = semantic(page)), DrawingView(ObjectIdentity(paper), doc, "Sheet · " * name,
            DrawingPaperSpace, src))
        sheet = id("sheet." * page)
        push!(sheets, DrawingSheet(sheet, doc, paper, name, dec(841), dec(594), src;
            frame = DrawingSheetFrame(dec(12), 8, 6),
            title = DrawingTitleBlock([DrawingSheetRevision("A", "Study issue", "AIMORA", "")])))
        push!(windows, DrawingViewport(id("window." * page), sheet.id, model(page), point(0,0),
            dec(809), dec(562), dec(1), dec(0), [layer, notes], src))
        label(page, "title", 30, 45, heading; style = "heading")
        # Bind the header to the local end of the continued cable in this view.
        label(page,"operating",430,45,"Choose Base or Peak and run";style="tag",
            owner=ProjectId(fixed_line ? "C-01.from" : page == "overview" ? "W21.from" : "W21.to"),field="operating_point")
        line(page, "top", (30,58), (810,58))
        line(page, "rail", (633,75), (633,530))
        label(page, "legend", 652, 98, "STUDY BASIS"; style = "tag")
        for (i, text) in enumerate(("ABC positive sequence", "Line voltages RMS",
                "Total three-phase kW", "Inductive kvar positive", "Series impedances only",
                "No shunt or core loss", fixed_line ? "Fixed R, unknown temp." : "Ideal all-pole breakers", "No protection study",
                "Dot   Joined conductors", "Arrow   Sheet / zone",
                "P and Q into equipment", "From   Sending end", "To   Receiving end"))
            label(page, "key$i", 652, 110 + 19i, text)
        end
    end
    for name in (fixed_line ? ("grid","load") : ("grid","lv","w21","lp2","w35","load35"))
        level = PhysicalValue(ScalarQuantity(dec(fixed_line || name == "grid" ? 11 : 0.4),UnitId("kV"),OrientationScalar),src)
        push!(nodes,GraphNode(id("bus." * name),domain,[carrier],src;nominal_level=level))
    end
    function device(tag, model_id, endpoints, inputs; demand = nothing)
        definition = models[model_id]
        spec = only(s for s in AIMORACatalogs.THREE_PHASE_AUTHORING if s.id == definition["catalog"])
        owner = id(tag)
        record(owner,spec.model,tag,spec.terminals)
        binding = CatalogBinding(ProjectReference(ReferenceCatalog,GlobalId(spec.id)),v"1.0.0",
            ContentDigest(bytes2hex(sha256(AIMORACatalogs.authoring_signature(spec)))),src)
        fingerprint = bytes2hex(sha256(equipment_model_signature(definition)))
        properties = AssetProperty[AssetProperty(FieldPath(path),value,src)
            for (path,value) in AIMORACatalogs.equipment_model_binding(definition,fingerprint)]
        for (path,value) in inputs
            data = value isa Tuple ? PhysicalValue(ScalarQuantity(dec(first(value)),
                UnitId(last(value)),last(value) == "Cel" ? OrientationAbsoluteTemperature : OrientationScalar),src) : value
            push!(properties,AssetProperty(FieldPath(path),data,src))
        end
        if model_id == "cable.length" && !isnothing(length_locked)
            push!(properties,AssetProperty(FieldPath("policy.length_locked"),length_locked,src))
        end
        states = StudyRealization[]
        if !isnothing(demand)
            push!(states,balanced_load_realization(owner.id,dec.(demand.Base),dec.(demand.Peak),src))
        end
        push!(assets,CanonicalAsset(owner,SemanticTypeId(ns,ProjectId(spec.model),v"1.0.0"),
            properties,states,src;catalog=binding))
        @assert Set(keys(endpoints)) == Set(Symbol.(spec.terminals))
        for (role,node) in pairs(endpoints)
            terminal = id(tag * "." * string(role))
            push!(ports,SemanticPort(terminal,owner.id,domain,PortBidirectional,[carrier],src))
            push!(wires,PhysicalConnection(id("connection." * terminal.id.value),terminal.id,
                ProjectId("bus." * node),[CarrierMapping(carrier,carrier)],src))
        end
        return nothing
    end
    device("GRID01","supply.nominal_grid",(terminal="grid",),(
        "nameplate.voltage"=>(11,"kV"), "nameplate.frequency"=>(50,"Hz"),
        "flow.base"=>(fixed_line ? 10 : 0.63,"MVA"), "flow.voltage_ratio"=>(1,"1"), "flow.angle_degrees"=>0,
        "flow.sequence"=>"ABC"))
    if fixed_line
        device("C-01","cable.length",(from="grid",to="load"),(
            "electrical.length"=>(4000,"m"), "flow.voltage"=>(11,"kV"),
            "flow.resistance"=>(0.20,"ohm/km"), "flow.reactance"=>(0.12,"ohm/km"),
            "flow.resistance_basis"=>"fixed_unknown_temperature","flow.closed"=>true,"policy.length_locked"=>false,
            "flow.circuits"=>1, "flow.ampacity"=>(200,"A"),"flow.model"=>"series_only"))
        device("L01","load.static",(supply="load",),(); demand=(Base=(3000,1500),Peak=(3750,1875)))
    else
        device("T01","transformer.two_winding_tests",(primary="grid",secondary="lv"),(
            "nameplate.primary.voltage"=>(11,"kV"), "nameplate.secondary.voltage"=>(0.4,"kV"),
            "nameplate.primary.rating"=>(0.63,"MVA"), "nameplate.secondary.rating"=>(0.63,"MVA"),
            "nameplate.primary.connection"=>"Y", "nameplate.secondary.connection"=>"Y",
            "nameplate.frequency"=>(50,"Hz"), "nameplate.secondary.displacement"=>0,
            "nameplate.test.pair"=>"primary-secondary", "nameplate.test.reference"=>(0.63,"MVA"),
            "nameplate.test.primary_tap"=>0, "nameplate.test.secondary_tap"=>0,
            "nameplate.test.impedance"=>("0.04609772228646444","1"),
            "nameplate.test.reactance_sign"=>"inductive", "nameplate.test.load_loss"=>(6300,"W"),
            "nameplate.test.temperature"=>(75,"Cel"), "nameplate.test.frequency"=>(50,"Hz"),
            "flow.tap_side"=>"primary", "flow.tap_ratio"=>(1,"1"), "flow.model"=>"series_only"))
        for (tag,top,bottom,current) in (("Q21","lv","w21",400),("Q35","lp2","w35",160))
            device(tag,"breaker.rated_closed",(incoming=top,outgoing=bottom),
                ("nameplate.voltage"=>(0.4,"kV"),"nameplate.current"=>(current,"A")))
        end
        for (tag,top,bottom,length_m,r,x,rating) in (("W21","w21","lp2",85,0.125,0.08,350),
                ("W35","w35","load35",35,0.32,0.085,145))
            device(tag,"cable.length",(from=top,to=bottom),("electrical.length"=>(length_m,"m"),
                "flow.voltage"=>(0.4,"kV"), "flow.resistance"=>(r,"ohm/km"),
                "flow.reactance"=>(x,"ohm/km"), "flow.temperature"=>(75,"Cel"),
                "flow.circuits"=>1, "flow.ampacity"=>(rating,"A"), "flow.model"=>"series_only"))
        end
        device("L21","load.static",(supply="lp2",),(); demand=(Base=(90,30),Peak=(125,45)))
        device("L35","load.static",(supply="load35",),(); demand=(Base=(35,15),Peak=(60,25)))

    end
    function place(page,tag,x,y,rotation,ends)
        owner = ProjectId(tag)
        asset = only(a for a in assets if a.identity.id == owner)
        model_id = only(p.value for p in asset.common if string(p.path) == "model.id")
        symbol = models[model_id]["symbol"]
        projection = id("projection.$page.$tag")
        push!(semantics,ViewProjection(projection,semantic(page),owner,src))
        bindings = DrawingTerminalBinding[]
        for (role,stop) in pairs(ends)
            port = ProjectId(tag * "." * string(role))
            connection = only(c for c in wires if c.port == port)
            push!(bindings,DrawingTerminalBinding(port,symbol,string(role)))
            offset = AIMORASymbols.symbol_terminal_anchor(symbols[symbol],string(role);
                rotation_degrees=rotation).position
            local a, b = x + Int(offset.x.value), y + Int(offset.y.value)
            path = [point(a,b)]
            a != stop[1] && b != stop[2] && push!(path,point(a,stop[2]))
            push!(path,point(stop...))
            push!(routes,DrawingRoute(id("wire.$page.$tag.$role"),model(page),layer,path,src;
                semantic_connection=connection.identity.id))
        end
        push!(placements,DrawingProjection(id("drawing.$page.$tag"),model(page),projection.id,
            layer,point(x,y),dec(rotation),dec(1),src;terminal_bindings=bindings))
    end
    function junction(page,bus,way,x,y)
        owner = ProjectId(bus)
        connection = id("projection.$page.$bus.$way")
        push!(semantics,ViewProjection(connection,semantic(page),owner,src))
        push!(placements,DrawingProjection(id("drawing.$page.$bus.$way"),model(page),
            connection.id,layer,point(x,y),dec(0),dec(1),src))
    end
    a, b = "overview","panel"
    if fixed_line
        place(a,"GRID01",350,105,0,(terminal=(350,175),))
        place(a,"C-01",350,260,90,(from=(350,175),to=(350,360)))
        place(a,"L01",350,445,180,(supply=(350,360),))
    else
        junction(a,"bus.lv","Q21",350,275)
        for (way,x) in (("L21",150),("W21",350),("Q35",450))
            junction(b,"bus.lp2",way,x,225)
        end
        place(a,"GRID01",350,105,0,(terminal=(350,155),))
        place(a,"T01",350,200,90,(primary=(350,155),secondary=(350,275)))
        line(a,"lv",(130,275),(540,275);style="bus")
        label(a,"lv",130,258,"LV-1";style="tag")
        place(a,"Q21",350,330,90,(incoming=(350,275),outgoing=(350,375)))
        place(a,"W21",350,419,90,(from=(350,375),to=(350,510)))
        place(b,"W21",350,140,90,(from=(350,85),to=(350,225)))
        line(b,"lp2",(100,225),(550,225);style="bus")
        label(b,"lp2",100,207,"LP-2";style="tag")
        place(b,"L21",150,360,180,(supply=(150,225),))
        place(b,"Q35",450,280,90,(incoming=(450,225),outgoing=(450,320)))
        place(b,"W35",450,380,90,(from=(450,320),to=(450,435)))
        place(b,"L35",450,485,180,(supply=(450,435),))
        for (page,y,target) in ((a,510,"TO LP-2    02 / A4"),(b,85,"FROM LV-1    01 / F4"))
            line(page,"left",(345,y-7),(350,y))
            line(page,"right",(355,y-7),(350,y))
            label(page,"destination",367,y,target;style="tag")
            label(page,"continuation",275,y,"";style="tag",owner=ProjectId("W21"),field="continuation")
        end
    end
    document = DrawingDocument(ObjectIdentity(doc), "Balanced feeder", [v.identity.id for v in views],
        [sheet.identity.id for sheet in sheets], src)
    workspace = DrawingWorkspace(; documents = [document], views, sheets, viewports = windows, layers,
        styles, projections = placements, routes, labels, entities)
    graphs = SemanticGraphs(; nodes, ports, physical_connections = wires, view_projections = semantics)
    metadata = ProjectMetadata(id(fixed_line ? "feeder.c01.v1" : "industrial.lv400.v1"), fixed_line ? "11 kV feeder" : "Balanced feeder   /   400 V",
        ns, v"1.0.0", DateTime(2026,12,15), src)
    return CanonicalProject(metadata, registry, units, records, graphs, AssetLibrary(; assets),
        HierarchyModel(), ControlSystem(), EventScenarioModel(), OrchestrationModel(), workspace)
end

if abspath(PROGRAM_FILE) == @__FILE__
    path, project = if length(ARGS) == 1
        only(ARGS), balanced_feeder()
    elseif length(ARGS) == 2 && first(ARGS) == "--series"
        last(ARGS), balanced_feeder(; calculations=true, length_locked=false)
    elseif length(ARGS) == 2 && first(ARGS) == "--fixed-line"
        last(ARGS), balanced_feeder(; fixed_line=true)
    else
        error("Use build.jl [--series|--fixed-line] OUTPUT")
    end
    result = save_project(path, project)
    isnothing(result.value) && error(string(result.diagnostics))
end
