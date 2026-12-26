# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
using AIMORAProject, AIMORASymbols, Dates, UUIDs
include("fixed_inputs.jl")
const P = AIMORAProject
const symbol_for = (boundary="power.grid_supply", impedance="network.overhead_line",
    transformer="transformer.two_winding",regulator="transformer.two_winding",
    line="network.overhead_line",link="switching.circuit_breaker",
    capacitor="passive.shunt_capacitor",zip="load.static")

function supplied_case(raw,other,demand_data)
    @assert keys(raw)==keys(other)
    @assert [raw["transformer.reg$i"]["tap"] for i in 1:3]==[1.0625,1.05,1.06875]
    @assert [other["transformer.reg$i"]["tap"] for i in 1:3]==[1.025,1.05,1.03125]
    @assert (other["capacitor.cap1"]["state"],other["capacitor.cap2"]["state"])==([0],[1])
    @assert (raw["capacitor.cap1"]["state"],raw["capacitor.cap2"]["state"])==([0],[1])
    id(s) = ObjectIdentity(ProjectId(s))
    dec(x) = parse_exact_decimal(string(x))
    point(x,y) = DrawingCoordinate(dec(x),dec(y))
    licence = LicenceIdentity("LicenseRef-OpenDSS-Assets","Modified OpenDSS input. See IEEE13_Assets.NOTICE.txt")
    src = ProvenanceSource(ProjectId("source.terminal"),"OpenDSS IEEE13_Assets, fixed controls and derived terminal data",
        licence;source_version,source_sha256=source_digest,source_uri=GlobalId(source_url))
    root = UUID("87cd56cf-805d-427f-bc74-030a65564b73")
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
    wires(keys) = [CarrierIdentity(domain,ProjectId("carrier.$k")) for k in unique(keys)]
    assets,ports,links = CanonicalAsset[],SemanticPort[],PhysicalConnection[]
    semantics,placements,routes = ViewProjection[],DrawingProjection[],DrawingRoute[]
    labels = DrawingLabel[]
    symbols = AIMORASymbols.load_library(pkgdir(AIMORASymbols)).symbols
    doc,layer = ProjectId("drawing.feeder"),ProjectId("layer.power")
    view,model,paper = ProjectId("view.feeder"),ProjectId("model.feeder"),ProjectId("paper.feeder")
    record(ObjectIdentity(view),"view.schematic","IEEE13_Assets fixed controls")
    label(key,x,y,text) = push!(labels,DrawingLabel(id("text.$key"),model,layer,point(x,y),text,src))
    # Locations only. Endpoint and conductor membership come from the supplied data.
    location = Dict("emf"=>(790,118),"sourcebus"=>(790,210),"650"=>(790,310),
        "rg60"=>(790,480),"632"=>(790,630),"633"=>(1110,630),"634"=>(1400,630),
        "645"=>(460,630),"646"=>(160,630),"670"=>(790,850),"671"=>(790,1090),
        "680"=>(790,1340),"684"=>(460,1090),"611"=>(160,1090),"652"=>(460,1340),
        "692"=>(1110,1090),"675"=>(1400,1090))
    sx(x) = 10round(Int,0.34*(x-125))
    sy(y) = round(Int,1.7*y)
    for (name,(x,y)) in location
        location[name] = (sx(x),sy(y))
    end
    connected = Dict{String,Set{Symbol}}()
    function place(name,kind,ends,parameters,x,y,rotation)
        tag = join(("e"*s for s in split(name,'.')),'.')
        asset = id(tag)
        type = conductor_asset_type(kind)
        roles = P.terminal_roles(kind)
        record(asset,type.name.value,name,roles)
        values = AssetProperty[AssetProperty(FieldPath("equipment.id"),name,src)]
        for (path,item) in parameters
            value = if item isa Tuple
                PhysicalValue(ScalarQuantity(dec(item[1]),UnitId(item[2]),OrientationScalar),src)
            elseif item isa Complex
                PhysicalValue(ComplexQuantity(dec(real(item)),dec(imag(item)),UnitId("S"),OrientationScalar),src)
            else
                item
            end
            push!(values,AssetProperty(FieldPath(path),value,src))
        end
        projection = id("projection.$tag")
        push!(semantics,ViewProjection(projection,view,asset.id,src))
        bindings = DrawingTerminalBinding[]
        symbol = symbol_for[kind]
        for (role,(bus,phases)) in zip(roles,ends)
            push!(values,AssetProperty(FieldPath("$role.order"),join(phases,","),src))
            union!(get!(connected,bus,Set{Symbol}()),phases)
            port = id("$tag.$role")
            carriers = wires(phases)
            push!(ports,SemanticPort(port,asset.id,domain,PortBidirectional,carriers,src))
            connection = id("connection.$tag.$role")
            push!(links,PhysicalConnection(connection,port.id,ProjectId("bus.b$bus"),
                [CarrierMapping(w,w) for w in carriers],src))
            push!(bindings,DrawingTerminalBinding(port.id,symbol,role))
            offset = AIMORASymbols.symbol_terminal_anchor(symbols[symbol],role;rotation_degrees=rotation).position
            a,b = x+Int(offset.x.value),y+Int(offset.y.value)
            tx,ty = location[bus]
            path = [point(a,b)]
            if all(==(:earth),phases)
                # The local earth return has its own mark, never a phase jumper.
                ty = b+30
                tx = a
                label("$tag.earth",tx-65,ty+22,"Earth")
            end
            if a!=tx && b!=ty
                push!(path,point(a,ty))
            end
            push!(path,point(tx,ty))
            push!(routes,DrawingRoute(id("wire.$tag.$role"),model,layer,path,src;semantic_connection=connection.id))
        end
        push!(assets,CanonicalAsset(asset,type,AssetProperty[],[conductor_realization(asset.id,kind,values,src)],src))
        push!(placements,DrawingProjection(id("drawing.$tag"),model,projection.id,layer,
            point(x,y),dec(rotation),dec(1),src;terminal_bindings=bindings))
        detail = kind===:capacitor ? "  "*uppercase(last(last(parameters))) : ""
        lift = rotation in (0,180) && kind in (:line,:link,:transformer) ? 78 : 0
        push!(labels,DrawingLabel(id("text.$tag"),model,layer,point(x+17,y-14-lift),name*"  "*join(last(first(ends)),"/")*detail,src;
            bound_owner=asset.id,bound_field="terminal_caption"))
        push!(labels,DrawingLabel(id("read.$tag"),model,layer,point(x+17,y+14-lift),"Awaiting study",src;
            bound_owner=asset.id,bound_field="conductor_result"))
    end
    source = Pair{String,Any}["frequency"=>(60,"Hz"),"band.low"=>(0.50,"1"),
        "band.minimum"=>(0.95,"1"),"band.maximum"=>(1.05,"1")]
    for (j,k) in enumerate((:A,:B,:C))
        v = 115000/sqrt(3)*cispi((30-120*(j-1))/180)
        push!(source,"source.$k.real"=>(real(v),"V"),"source.$k.imag"=>(imag(v),"V"))
    end
    place("boundary",:boundary,[("emf",[:A,:B,:C])],source,2260,130,0)
    for name in sort(collect(keys(raw)))
        startswith(name,"load.") && continue
        row = raw[name]
        n = length(row["nodes"])
        width = n÷2
        ends = [(String(first(split(row["buses"][i],"."))),[(:earth,:A,:B,:C)[k+1]
            for k in row["nodes"][(i-1)*width+1:i*width]]) for i in 1:2]
        kind = name=="vsource.source" ? :impedance : name=="line.671692" ? :link :
            startswith(name,"transformer.reg") ? :regulator : startswith(name,"transformer.") ?
            :transformer : startswith(name,"capacitor.") ? :capacitor : :line
        kind===:impedance && (ends[2]=("emf",[:A,:B,:C]))
        @assert row["nodes"]==other[name]["nodes"] && row["buses"]==other[name]["buses"]
        data = Pair{String,Any}[]
        function matrix(prefix,row)
            y = reshape(reinterpret(ComplexF64,row["y"]),n,n)
            for i in 1:n,j in 1:n
                push!(data,"$prefix.r$i.c$j"=>y[i,j])
            end
            push!(data,"$prefix.origin"=>"IEEE13_Assets 60 Hz $name $prefix")
        end
        if kind===:regulator
            push!(data,"primary.ratio"=>(1,"1"),"secondary.ratio"=>(row["tap"],"1"))
            for (field,entry) in (("first",row),("second",other[name]))
                push!(data,"$field.ratio"=>(entry["tap"],"1"))
                matrix(field,entry)
            end
        else
            @assert row["y"]==other[name]["y"]
            matrix("terminal",row)
        end
        kind===:capacitor && push!(data,"state"=>(only(row["state"])==1 ? "on" : "off"))
        kind===:link && push!(data,"state"=>"closed")
        a,b = location[first(ends)[1]],location[last(ends)[1]]
        x,y = (a[1]+b[1])÷2,(a[2]+b[2])÷2
        rotation = a[1]==b[1] ? (a[2]<b[2] ? 90 : 270) : (a[1]<b[1] ? 0 : 180)
        kind===:regulator && (x+=450*(parse(Int,string(last(name)))-2))
        if kind===:capacitor
            x+= (name=="capacitor.cap1" ? 880 : 412)
            y+=230
            rotation=180
        end
        place(name,kind,ends,data,x,y,rotation)
    end
    offsets=Dict("645"=>[0],"646"=>[0],"634"=>[-130,0,130],"670"=>[135,265,395],
        "671"=>[-218,-110,135],"692"=>[0],"675"=>[-130,0,130],"611"=>[0],"652"=>[0])
    for (name,bus,k,h,p,q,v,m) in demand_data
        m in (1,2,5) || error("Unsupported load law on ",name)
        tag=count(row -> first(row)==name,demand_data)>1 ? name*string(k,h) : name
        data = Pair{String,Any}["nominal"=>(v,"V"),"base.active"=>(1000p,"W"),
            "base.reactive"=>(1000q,"var"),"peak.active"=>(1000p,"W"),"peak.reactive"=>(1000q,"var"),
            "zip.z"=>(Int(m==2),"1"),"zip.i"=>(Int(m==5),"1"),"zip.p"=>(Int(m==1),"1")]
        x,y = location[bus]
        place(tag,:zip,[(bus,[k,h])],data,x+round(Int,3.4*popfirst!(offsets[bus])),y+175,180)
    end
    nodes=GraphNode[]
    for bus in sort(collect(keys(connected)))
        owner = id("bus.b$bus")
        push!(nodes,GraphNode(owner,domain,wires(connected[bus]),src))
        projection = id("projection.b$bus")
        push!(semantics,ViewProjection(projection,view,owner.id,src))
        x,y = location[bus]
        push!(placements,DrawingProjection(id("drawing.b$bus"),model,projection.id,layer,point(x,y),dec(0),dec(1),src))
        label("b$bus",bus in ("emf","sourcebus") ? x-115 : x+15,y-20,bus)
    end
    label("title",120,100,"IEEE13_Assets   /   fixed taps   /   60 Hz")
    label("basis",120,135,"First end   /   RMS voltage to earth   /   RMS current and signed power into equipment")
    label("limits",120,170,"Supplied terminal matrices   /   No automatic regulation")
    push!(labels,DrawingLabel(id("report.point"),model,layer,point(120,205),"Awaiting study",src;
        bound_owner=ProjectId("eboundary"),bound_field="operating_point"))
    views = [DrawingView(ObjectIdentity(model),doc,"Network",DrawingModelSpace,src;semantic_view=view),
        DrawingView(ObjectIdentity(paper),doc,"Feeder sheet",DrawingPaperSpace,src)]
    sheet = DrawingSheet(id("sheet.feeder"),doc,paper,"Feeder",dec(1800),dec(890),src;
        frame=DrawingSheetFrame(dec(12),8,6),
        title=DrawingTitleBlock([DrawingSheetRevision("A","Fixed tap feeder","AIMORA","")]))
    viewport = DrawingViewport(id("window.feeder"),sheet.identity.id,model,point(0,0),
        dec(1768),dec(858),dec(0.31),dec(0),[layer],src)
    document = DrawingDocument(ObjectIdentity(doc),"IEEE13_Assets",[model,paper],[sheet.identity.id],src)
    drawing = DrawingWorkspace(;documents=[document],views,sheets=[sheet],viewports=[viewport],
        layers=[DrawingLayer(ObjectIdentity(layer),doc,"Power",src)],projections=placements,routes,labels)
    graphs = SemanticGraphs(;nodes,ports,physical_connections=links,view_projections=semantics)
    metadata = ProjectMetadata(id("terminal.feeder"),"IEEE13_Assets",ns,v"1.0.0",DateTime(2026,12,26),src)
    return CanonicalProject(metadata,registry,P.terminal_feeder_units(),records,graphs,AssetLibrary(;assets),
        HierarchyModel(),ControlSystem(),EventScenarioModel(),OrchestrationModel(),drawing)
end


function build(file, library, destination)
    ispath(destination) && error("Use a new output directory.")
    verified(notice,"07b3b9b21731ff04d281af193220f506b060474cc019739bf2127887602a00b4")
    project = supplied_case(fixed_inputs(realpath(file),realpath(library))...)
    mkdir(destination)
    cp(notice,joinpath(destination,basename(notice)))
    output = joinpath(destination,"feeder.aimora.yaml")
    written = save_project(output,project)
    isnothing(written.value) && error(string(written.diagnostics))
    println(bytes2hex(sha256(read(output))),"  ",output)
end

length(ARGS)==3 || error("Supply IEEE13_Assets.dss, libdss_capi.so and a new output directory.")
build(ARGS...)
