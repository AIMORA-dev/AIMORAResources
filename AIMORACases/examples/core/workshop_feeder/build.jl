# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
using AIMORAProject, AIMORASymbols, Dates, UUIDs

"""Synthetic four-wire workshop with an isolated receiving neutral and unequal AC loads."""
function workshop_feeder()
    id(s) = ObjectIdentity(ProjectId(s))
    dec(x) = parse_exact_decimal(string(x))
    point(x,y) = DrawingCoordinate(dec(x),dec(y))
    licence = LicenceIdentity("PolyForm-Noncommercial-1.0.0","PolyForm Noncommercial 1.0.0")
    src = ProvenanceSource(ProjectId("source.workshop"),"Synthetic four-wire workshop",
        licence;source_version="1.0.0")
    root = UUID("178e2e51-b4be-48db-9ad5-c7c65d3084b3")
    ns = NamespaceId("aimora")
    registry = register_namespace(SemanticSchemaRegistry(),NamespaceRegistration(ns,root,licence,src))
    schemas = Set{String}()
    records = CanonicalRecord[]
    function record(owner,kind,name,roles=())
        schema = SemanticSchemaIdentity(uuid5(root,kind),ns,ProjectId(kind),v"1.0.0")
        fields = [CanonicalField("id",owner.id.value),CanonicalField("name",name)]
        for role in roles
            push!(fields,CanonicalField("terminal_$role",owner.id.value * ".$role"))
        end
        if !(kind in schemas)
            registry = register_schema(registry,SemanticSchema(schema,
                [SchemaField(f.name,SchemaString;required=true) for f in fields],src))
            push!(schemas,kind)
        end
        push!(records,CanonicalRecord(owner,schema,fields,src))
    end
    domain = electrical_ac_domain()
    wires(keys) = [CarrierIdentity(domain,ProjectId("carrier.$k")) for k in keys]
    axis = (:A,:B,:C,:N)
    nodes = [GraphNode(id(bus),domain,wires(axis),src) for bus in ("service","shop")]
    assets,ports,links = CanonicalAsset[],SemanticPort[],PhysicalConnection[]
    semantics,placements,routes = ViewProjection[],DrawingProjection[],DrawingRoute[]
    labels = DrawingLabel[]
    symbols = AIMORASymbols.load_library(pkgdir(AIMORASymbols)).symbols
    doc,layer = ProjectId("drawing.workshop"),ProjectId("layer.power")
    view,model,paper = ProjectId("view.workshop"),ProjectId("model.workshop"),ProjectId("paper.workshop")
    record(ObjectIdentity(view),"view.schematic","Workshop supply")
    label(key,x,y,text) = push!(labels,DrawingLabel(id("text.$key"),model,layer,point(x,y),text,src))
    function place(tag,kind,symbol,x,y,rotation,ends,params)
        owner = id(tag)
        type = conductor_asset_type(kind)
        record(owner,type.name.value,tag,keys(ends))
        values = AssetProperty[]
        for (path,item) in params
            value = item isa Tuple ? PhysicalValue(ScalarQuantity(dec(item[1]),UnitId(item[2]),
                OrientationScalar),src) : item
            push!(values,AssetProperty(FieldPath(path),value,src))
        end
        push!(assets,CanonicalAsset(owner,type,AssetProperty[],[conductor_realization(owner.id,kind,values,src)],src))
        projection = id("projection.$tag")
        push!(semantics,ViewProjection(projection,view,owner.id,src))
        bindings = DrawingTerminalBinding[]
        for (role,(bus,keys_,stop)) in pairs(ends)
            port = id("$tag.$role")
            carriers = wires(keys_)
            push!(ports,SemanticPort(port,owner.id,domain,PortBidirectional,carriers,src))
            connection = id("connection.$tag.$role")
            push!(links,PhysicalConnection(connection,port.id,ProjectId(bus),
                [CarrierMapping(w,w) for w in carriers],src))
            push!(bindings,DrawingTerminalBinding(port.id,symbol,string(role)))
            offset = AIMORASymbols.symbol_terminal_anchor(symbols[symbol],string(role);
                rotation_degrees=rotation).position
            a,b = x+Int(offset.x.value),y+Int(offset.y.value)
            path = [point(a,b)]
            a != stop[1] && b != stop[2] && push!(path,point(a,stop[2]))
            push!(path,point(stop...))
            push!(routes,DrawingRoute(id("wire.$tag.$role"),model,layer,path,src;
                semantic_connection=connection.id))
        end
        push!(placements,DrawingProjection(id("drawing.$tag"),model,projection.id,layer,
            point(x,y),dec(rotation),dec(1),src;terminal_bindings=bindings))
    end
    supply = Pair{String,Any}["frequency"=>(50,"Hz"),"neutral"=>"solid"]
    for (phase,re,im) in (("A",230,0),("B",-115,"-199.18584287042088"),
                          ("C",-115,"199.18584287042088"),("N",0,0))
        push!(supply,"source.$phase.real"=>(re,"V"),"source.$phase.imag"=>(im,"V"))
    end
    place("grid",:grid,"power.grid_supply",350,105,0,(terminal=("service",axis,(350,165)),),supply)
    line = Pair{String,Any}["length"=>(160,"m"),"soil"=>(80,"ohm*m"),
        "shunt"=>"zero_conductance","neutral"=>"isolated","base.A.N"=>(230,"V")]
    for (k,x) in zip(axis,("0","0.45","0.90","1.35"))
        for (key,value,unit) in (("resistance","0.00042","ohm/m"),("height",7,"m"),
                ("x",x,"m"),("gmr","0.004","m"),("diameter","0.011","m"))
            push!(line,"wire.$k.$key"=>(value,unit))
        end
        k == :N || push!(line,"wire.$k.rating"=>(20,"A"))
    end
    place("yard",:overhead,"network.overhead_line",350,230,90,
        (from=("service",axis,(350,165)),to=("shop",axis,(350,330))),line)
    for (tag,x,phase,ret,p,q,peak,reactive) in (("lights",200,:A,:N,3600,540,5400,810),
                                              ("machine",500,:B,:C,5100,1900,6100,2200))
        place(tag,:leg,"load.static",x,425,180,(supply=("shop",(phase,ret),(350,330)),),
            ("phase"=>string(phase),"return"=>string(ret),"base.active"=>(p,"W"),
            "base.reactive"=>(q,"var"),"peak.active"=>(peak,"W"),"peak.reactive"=>(reactive,"var")))
        push!(labels,DrawingLabel(id("text.$tag"),model,layer,point(x-48,463),
            "$tag   $(phase)–$ret",src;bound_owner=ProjectId(tag),bound_field="conductor_pair"))
    end
    junction = id("projection.shop")
    push!(semantics,ViewProjection(junction,view,ProjectId("shop"),src))
    push!(placements,DrawingProjection(id("drawing.shop"),model,junction.id,layer,
        point(350,330),dec(0),dec(1),src))
    label("title",42,45,"Workshop supply    /    Phase-domain power flow")
    label("grid",392,108,"230 V RMS   ·   50 Hz   ·   Solid source neutral")
    label("yard",392,230,"160 m overhead   ·   A B C N")
    label("shop",373,305,"Workshop   ·   Isolated neutral")
    for (owner,field,x,y) in (("yard.to","operating_point",530,45),
            ("lights","conductor_result",139,485),("machine","conductor_result",438,485),
            ("yard","conductor_result",392,255),("shop","conductor_result",392,277),
            ("yard.from","conductor_result",42,226),("yard.to","conductor_result",42,249))
        push!(labels,DrawingLabel(id("report.$owner.$field"),model,layer,point(x,y),"Awaiting study",src;
            bound_owner=ProjectId(owner),bound_field=field))
    end
    label("basis",42,518,"Synthetic data    /    Earth-referenced RMS voltage    /    Current into equipment")
    views = [DrawingView(ObjectIdentity(model),doc,"Workshop",DrawingModelSpace,src;semantic_view=view),
        DrawingView(ObjectIdentity(paper),doc,"Workshop sheet",DrawingPaperSpace,src)]
    sheet = DrawingSheet(id("sheet.workshop"),doc,paper,"Workshop",dec(841),dec(594),src;
        frame=DrawingSheetFrame(dec(12),8,6),
        title=DrawingTitleBlock([DrawingSheetRevision("A","Workshop feeder","AIMORA","")]))
    viewport = DrawingViewport(id("window.workshop"),sheet.identity.id,model,point(0,0),
        dec(809),dec(562),dec(1),dec(0),[layer],src)
    document = DrawingDocument(ObjectIdentity(doc),"Workshop",[model,paper],[sheet.identity.id],src)
    drawing = DrawingWorkspace(;documents=[document],views,sheets=[sheet],viewports=[viewport],
        layers=[DrawingLayer(ObjectIdentity(layer),doc,"Power",src)],projections=placements,routes,labels)
    graphs = SemanticGraphs(;nodes,ports,physical_connections=links,view_projections=semantics)
    metadata = ProjectMetadata(id("workshop.feeder"),"Workshop feeder",ns,v"1.0.0",DateTime(2026,12,16),src)
    return CanonicalProject(metadata,registry,conductor_feeder_units(),records,graphs,AssetLibrary(;assets),
        HierarchyModel(),ControlSystem(),EventScenarioModel(),OrchestrationModel(),drawing)
end

if abspath(PROGRAM_FILE) == @__FILE__
    saved = save_project(only(ARGS),workshop_feeder())
    isnothing(saved.value) && error(string(saved.diagnostics))
end
