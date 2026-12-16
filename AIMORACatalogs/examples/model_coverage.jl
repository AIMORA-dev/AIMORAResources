# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
"""Generate the public authoring inventory using the same sibling packages as Studio."""
module ModelCoverage
using AIMORA, AIMORACatalogs, SHA

const catalog = AIMORACatalogs
const root = pkgdir(catalog)
const engine = joinpath(pkgdir(AIMORA), "src")
const output = joinpath(root, "equipment", "coverage.csv")
const columns = ("schema", "kind", "family", "id", "version", "study_scope", "input_contract",
    "symbol", "terminals", "search", "placement", "editing", "validation", "studio_execution",
    "gap", "edition", "national_adoption", "manufacturer", "factory_tests", "measured_traces",
    "benchmark", "tolerance", "redistribution", "source", "sha256",
    "public_constructor", "graphic_reference", "definition_sha256", "source_files", "source_set_sha256")

digest(path) = bytes2hex(sha256(replace(read(path, String), "\r\n" => "\n")))
list(items) = join(items, " | ")
quote_csv(item) = "\"" * replace(string(item), "\"" => "\"\"") * "\""
function row!(rows, kind, family, id, source, hash; version="", studies="", inputs="", symbol="", ports="",
        search="", placement="unmapped", editing="unmapped", validation="unverified",
        execution="unverified", gap="No qualified Studio adapter for this record",
        manufacturer="unknown", rights="verify separately", benchmark="unknown",
        constructor="", graphic="", definition="", files=source, source_set=hash)
    tolerance = kind in ("drawing variant", "drawing declaration", "library card", "assembly",
        "source inventory", "enumeration", "enumeration value") ? "not applicable" : "unknown"
    values = ("3", kind, family, id, version, studies, inputs, symbol, ports, search, placement,
        editing, validation, execution, gap, "unverified", "unverified", manufacturer, "unknown",
        "unknown", benchmark, tolerance, rights, source, hash, constructor, graphic, definition, files, source_set)
    @assert length(values) == length(columns)
    push!(rows, join(quote_csv.(values), ","))
end

const transformer_models = Dict(
    "low_frequency_terminal"=>"LowFrequencyTransformerModel",
    "bctran_terminal"=>"BCTRANTransformerModel", "hybrid_transformer"=>"HybridTransformerModel",
    "magnetic_equivalent_circuit"=>"MagneticEquivalentCircuitModel",
    "wideband_black_box"=>"WidebandTransformerModel", "grey_box_ladder"=>"GreyBoxTransformerModel",
    "white_box_winding"=>"WhiteBoxTransformerModel")
const machine_models = Dict(
    "wound_field_synchronous"=>"WoundFieldSynchronousMachine", "cage_induction"=>"CageInductionMachine",
    "wound_rotor_induction"=>"WoundRotorInductionMachine",
    "permanent_magnet_synchronous"=>"PermanentMagnetSynchronousMachine",
    "doubly_fed_induction"=>"DoublyFedInductionMachine", "synchronous_condenser"=>"SynchronousCondenserMachine")

const measurements = Dict(
    "linear_ct"=>"LinearCurrentTransformerMeasurement",
    "saturating_ct"=>"MagneticCurrentTransformerMeasurement",
    "inductive_vt"=>"InductiveVoltageTransformerMeasurement",
    "cvt_transient"=>"CouplingCapacitorVoltageTransformerMeasurement",
    "electronic_current"=>"ElectronicCurrentSensorMeasurement",
    "electronic_voltage"=>"ElectronicVoltageSensorMeasurement",
    "three_phase_chain"=>"ThreePhaseSampledMeasurement")

function source_set(base, paths; prefix="")
    files = sort!(unique(replace(relpath(path,base), '\\'=>'/') for path in paths))
    records = [prefix * file * "=" * digest(joinpath(base,file)) for file in files]
    hash = length(files) == 1 ? digest(joinpath(base,only(files))) : bytes2hex(sha256(join(records,"\n")))
    return (files=list(prefix .* files), source_set=hash)
end

function example!(rows, cases, case, family; tier=nothing)
    startswith(case,"emt_") || error("Unexpected example identifier")
    directory = family == "MeasurementChains" ? case : chop(case; head=4,tail=0)
    source = "AIMORACases/examples/emt/" * directory * "/outputs/summary.md"
    path = joinpath(dirname(root), source)
    summary = read(path,String)
    startswith(summary, "# " * case * " ") || error("Review example identity for $case")
    sources = [path]
    if family == "MeasurementChains"
        variant = measurements[chopprefix(case,"emt_measurement_")]
        runner = joinpath(dirname(dirname(path)), "run.jl")
        support = joinpath(dirname(root), "AIMORACases", "examples", "support", "MeasurementChainExample.jl")
        occursin("run_measurement_product(output_dir, :$case)",read(runner,String)) || error("Review $case runner")
        implementation = read(support,String)
        occursin(":$case",implementation) && occursin("MeasurementExamples.$variant",implementation) ||
            error("Review $case mapping")
        append!(sources,[runner,support])
    elseif isnothing(tier)
        match_family = match(r"`family`: ([a-z_]+)",summary)
        isnothing(match_family) && error("Missing machine family for $case")
        variant = machine_models[only(match_family.captures)]
    else
        occursin("`tier`: $(tier)_transformer_apparatus",summary) || error("Review transformer tier for $case")
        variant = transformer_models[tier]
    end
    push!(get!(cases, variant, String[]), case)
    row!(rows,"example",family,case,source,digest(path); studies="EMT", inputs=variant, benchmark=case,
        source_set(dirname(root),sources)...,
        gap="Archived synthetic case only. No Studio study binding or independent benchmark assigned.")
end

# Drawing identity alone is insufficient to run a feeder or derive equipment properties.
const feeder = Dict(
    "supply.nominal_grid" => (:Grid, "fixed slack", "Requires declared ABC sequence, base, angle and voltage ratio. No source impedance calculation."),
    "load.static" => (:Load, "constant PQ", "Requires Base and Peak three-phase kW and kvar by load ID. No demand estimation."),
    "breaker.rated_open" => (:Breaker, "open all-pole link", "A disconnected load gives an unsupplied diagnostic. No switching or fault-duty calculation."),
    "breaker.rated_closed" => (:Breaker, "closed ideal all-pole link", "No contact loss, switching or fault-duty calculation."),
    "cable.length" => (:Cable, "single series circuit", "Requires declared R1, X1, operating temperature, voltage and ampacity. No geometry or thermal derivation."),
    "transformer.two_winding_tests" => (:Transformer, "nominal series-only Yy0", "Requires explicit winding ratings, pair tests and fixed tap. No excitation, grounding or magnetic derivation."))

function power_flow!(rows)
    owner = AIMORA.PowerFlowStudy
    source = "studies/power_flow.jl"
    path = joinpath(engine,source)
    evidence = source_set(engine,included_sources(path);prefix="AIMORA.jl/src/")
    inputs = Set([:Bus, :BalancedCase, (first(mapping) for mapping in values(feeder))...])
    outputs = Set([:OperatingPointResult, :BusResult, :BranchResult, :TerminalResult, :Diagnostic])
    public_types = Set(name for name in names(owner) if isdefined(owner,name) &&
        getfield(owner,name) isa DataType && !isabstracttype(getfield(owner,name)))
    public_types == union(inputs,outputs) || error("Review balanced power-flow type coverage")
    for name in public_types
        type = getfield(owner,name)
        fields = list(string(field,"::",fieldtype(type,field)) for field in fieldnames(type))
        ids = sort!([id for (id,mapping) in feeder if first(mapping) == name])
        kind = name in outputs ? "study output" : isempty(ids) ? "study input" : "equipment input"
        gap = name in outputs ? "Result or diagnostic only. No drawing or calculator input." :
            isempty(ids) ? "Network contract, no separate equipment symbol." :
            list(unique([last(feeder[id]) for id in ids]))
        row!(rows,kind,"PowerFlowStudy","PowerFlowStudy.$name","AIMORA.jl/src/" * source,digest(path);
            evidence..., studies="balanced radial ABC", inputs=fields, search=list(ids),
            execution="validated balanced feeder only", gap,
            constructor="PowerFlowStudy.$name(" * join(fieldnames(type),", ") * ")")
    end
end

function studio!(rows, cases)
    source = "equipment/models.toml"
    convention = equipment_symbol_conventions()["iec_sld"]
    graphic_for(id) = haskey(convention["references"],id) ?
        convention["edition"] * " " * convention["references"][id] : "AIMORA original"
    models = equipment_model_definitions()
    all(haskey(models, id) for id in keys(feeder)) || error("Review feeder equipment identities")
    for model in values(models)
        inputs = list(get(f,"path","nameplate." * f["field"]) * " " *
            (haskey(f, "columns") ? join([column * " " * unit for (column, unit) in
                zip(f["columns"], haskey(f, "units") ? f["units"] : fill(f["unit"], length(f["columns"])))], " / ") :
                get(f, "unit", get(f, "kind", "choice"))) *
            (haskey(f,"choices") ? " (" * join(f["choices"], " / ") * ")" : "") * (f["required"] ? " required" : " optional") *
            (haskey(f,"minimum_exclusive") ? " > $(f["minimum_exclusive"])" : "") *
            (haskey(f,"minimum") ? " >= $(f["minimum"])" : "") *
            (haskey(f,"default") ? " placement default $(f["default"])" : "") for f in model["fields"])
        ports = list(string(p["role"], " ", join(p["phases"]),
            haskey(p,"end_number") ? " end $(p["end_number"])" : " catalogue $(p["catalog_role"])",
            " sequence ", p["sequence"]) for p in model["ports"])
        _, role, gap = get(feeder, model["id"], (nothing, nothing, model["study"]))
        row!(rows, "drawing variant", model["family"], model["id"], source, digest(joinpath(root, source));
            version=model["version"], inputs, symbol=model["symbol"], ports,
            search=list([model["label"]; model["aliases"]]), placement=get(model,"mode","three-phase AC"),
            editing=model["family"] == "busbar" ? "Choose contact layout at placement, edit projection and tag" :
                model["family"] == "circuit_reference" ? "Projection and tag only" : "Inspector nameplate",
            validation="application input checks",
            execution=role === nothing ? get(Dict("resistor"=>"series RLC resistance only",
                "inductor"=>"series RLC inductance only","capacitor"=>"series RLC capacitance only",
                "step_source"=>"series RLC instantaneous voltage step only",
                "circuit_reference"=>"discrete series RLC reference node only"),
                model["family"],"unavailable") : "validated balanced feeder only: " * role, gap, graphic=graphic_for(model["symbol"]),
            definition=bytes2hex(sha256(equipment_model_signature(model))))
    end
    authoring = "src/equipment_authoring.jl"
    for (mode, specs) in (("compact",catalog.EQUIPMENT_AUTHORING), ("three-phase AC",catalog.THREE_PHASE_AUTHORING))
        for spec in specs
            spec.symbol == "transformer.two_winding" && continue
            row!(rows, "drawing declaration", spec.symbol, spec.model, authoring, digest(joinpath(root,authoring));
                inputs=list(join(p," ") for p in spec.parameters), symbol=spec.symbol,
                ports=list(spec.terminals), search=list([spec.label; get(catalog.EQUIPMENT_ALIASES,spec.symbol,String[])]),
                placement=mode, graphic=graphic_for(spec.symbol), editing="designator and declared editable ratings",
                gap="Declaration alone does not establish a runnable network or model equivalence")
        end
    end
    for entry in catalog.native_equipment_library_document(; authoring=true)["entries"]
        row!(rows, entry["kind"] == "assembly" ? "assembly" : "library card", entry["category"], entry["id"],
            "src/equipment_library.jl", digest(joinpath(root,"src","equipment_library.jl"));
            symbol=entry["symbol_id"], search=list([entry["label"];entry["keywords"]]),
            placement="see drawing declarations", gap="A library entry is not a study model")
    end
    for asset in available_assets()
        path = asset_path(asset.id)
        source = replace(relpath(path,root), '\\' => '/')
        fields = ["common." * string(key) for key in keys(asset.common)]
        for (study, facet) in asset.facets
            append!(fields, [string(study,".",key) for key in keys(facet.parameters)])
        end
        row!(rows, "catalogue preset", asset.equipment_class, asset.id, source, digest(path);
            studies=list(sort!(string.(study_tabs(asset)))), inputs=list(sort!(fields)), search=asset.model,
            manufacturer=something(asset.manufacturer,"unknown"), rights=asset.licence,
            gap="Verify individual preset binding and study eligibility")
        if asset.id == :generic_modern_machine_families
            for case in asset.common[:public_cases]
                example!(rows,cases,case,"ModernMachines")
            end
        elseif asset.id == :generic_emt_measurement_chains
            for case in asset.common[:public_cases]
                example!(rows,cases,case,"MeasurementChains")
            end
        elseif get(asset.common,:tier,nothing) in keys(transformer_models)
            example!(rows,cases,asset.common[:public_case],"TransformerApparatus"; tier=asset.common[:tier])
        end
    end
end

# These are distinct selection axes, not a Cartesian product of valid equipment.
const selectors = Dict(
    :ModernMachineFamily => ("machine variant", "ModernMachines.ModernMachineSpecification"),
    :ConverterSystemFamily => ("converter variant", "ConverterSystems.ConverterSystemSpecification"),
    :MeasurementProductFamily => ("measurement variant", "MeasurementChains.MeasurementChainSpecification"),
    :ReactorApplication => ("reactor application", "TransformerApparatus.ReactorApparatusDefinition"),
    :SurgeInsulationProductFamily => ("surge product", "SurgeInsulation.SurgeInsulationProductSpecification"),
    :ExtendedVSCControllerFamily => ("controller option", "SwitchDetailedVSC.ExtendedVSCControlParameters"),
    :ExtendedVSCFilterFamily => ("filter option", "SwitchDetailedVSC.ExtendedVSCFilterParameters"),
    :ConverterApplication => ("converter application", "ConverterSystems.ConverterSystemSpecification"))
const devices = Set([:ExponentialCurrentBranch,:CubicCurrentBranch,:IdealVoltageConstraint,
    :DoubleExponentialLightningImpulse,:HeidlerLightningImpulse,:MetalOxideArrester,:DynamicArresterEquivalent,
    :DynamicCoronaBranch,:CombinedArcBranch,:FaultArcBranch,:GISGILSection,:IonizingGroundBranch,
    :LeaderProgressionInsulator,:DisruptiveEffectInsulator,:PositiveRealGroundingModel,
    :SurgePropagationSection,:TransmissionTowerModel,:VacuumInterruptionBranch])

function alternatives!(rows)
    schema = AIMORA.InverterAssets.inverter_schema()
    columns = list(string(c.key, " ", something(c.unit,""), " ", c.value_type,
        c.required ? " required" : " default=" * string(c.default), " min=", c.min_value, " max=", c.max_value)
        for c in schema.columns)
    for model in only(c for c in schema.columns if c.key == :model).allowed_values
        row!(rows, "inverter table option", "InverterAssets", "inverters." * string(model),
            "AIMORA.jl/src/models/inverter_assets.jl",digest(joinpath(engine,"models","inverter_assets.jl"));
            inputs=columns,search=model, gap="Scenario table choice. Does not select a qualified controller.")
    end
    for topology in AIMORA.BridgeTopologies.BRIDGE_FAMILIES
        row!(rows, "bridge topology", "BridgeTopologies", "bridge." * string(topology),
            "AIMORA.jl/src/models/bridge_topologies.jl",digest(joinpath(engine,"models","bridge_topologies.jl"));
            inputs="BridgeTopologies.BridgeTopologyDescriptor", search=topology,
            gap="Topology descriptor. Requires valve, passive and control realization.")
    end
end

# Resolve the literal include forms used by the Engine without evaluating source.
function included_sources(entry)
    paths = Set{String}()
    function visit(path)
        path in paths && return
        push!(paths,path)
        for line in eachline(path)
            startswith(strip(line),"include(") || continue
            call = Meta.parse(line)
            argument = only(call.args[2:end])
            if argument isa String
                visit(normpath(dirname(path),argument))
            elseif argument isa Expr && argument.head == :call && argument.args[1] == :joinpath &&
                    argument.args[2] isa Expr && argument.args[2].head == :macrocall &&
                    argument.args[2].args[1] == Symbol("@__DIR__") && all(x->x isa String,argument.args[3:end])
                visit(normpath(dirname(path),argument.args[3:end]...))
            else
                error("Unresolved model include in $path")
            end
        end
    end
    visit(entry)
    return sort!(collect(paths))
end

function declarations(paths)
    signatures = Dict{String,Set{String}}()
    sources = Dict{String,String}()
    function inspect(node,path)
        node isa Expr || return
        if node.head == :struct
            name = node.args[2]
            while name isa Expr && name.head in (:<:, :curly)
                name = first(name.args)
            end
            sources[string(name)] = path
        elseif node.head == :macrocall
            macro_id = first(node.args)
            macro_name = macro_id isa Expr && macro_id.head == :. ?
                string(last(macro_id.args).value) : string(macro_id)
            if macro_name == "@enum"
                name = node.args[3]
                sources[string(name isa Expr ? first(name.args) : name)] = path
            elseif macro_name == "@kwdef"
                declaration = last(node.args)
                name = declaration.args[2]
                name isa Expr && name.head == :<: && (name = first(name.args))
                fields = [replace(string(Base.remove_linenums!(field)), r"\s+"=>" ")
                    for field in declaration.args[3].args if field isa Expr && field.head in (:(=), :(::))]
                push!(get!(signatures,string(name),Set{String}()),string(name,"(; ",join(fields,", "),")"))
            end
        end
        if node.head in (:function, :(=))
            signature = node.args[1]
            call = signature
            while call isa Expr && call.head in (:where, :(::))
                call = call.args[1]
            end
            if call isa Expr && call.head == :call
                name = call.args[1]
                name isa Expr && name.head == :curly && (name = name.args[1])
                name isa Symbol && isuppercase(first(string(name))) || return
                text = replace(string(Base.remove_linenums!(signature)), r"\s+" => " ")
                push!(get!(signatures, string(name), Set{String}()), text)
            end
            return
        end
        node.head in (:toplevel, :module, :block, :struct, :macrocall) || return
        foreach(child->inspect(child,path), node.args)
    end
    for path in paths
        inspect(Meta.parseall(read(path,String)),path)
    end
    return sources, Dict(key => list(sort!(collect(values))) for (key,values) in signatures)
end

function engine!(rows, cases)
    for (dir, _, files) in walkdir(joinpath(engine,"models")), file in files
        endswith(file, ".jl") || continue
        path = joinpath(dir, file)
        relative = replace(relpath(path,engine), '\\' => '/')
        row!(rows,"source inventory","AIMORA",relative,"AIMORA.jl/src/" * relative,digest(path);
            gap="Source change detector. Includes implementation details outside the public entry point.")
        source = read(path,String)
        for match in eachmatch(r"^module\s+(\w+)"m, source)
            family = String(only(match.captures))
            isdefined(AIMORA, Symbol(family)) || continue
            owner = getfield(AIMORA,Symbol(family))
            owner isa Module || continue
            paths = included_sources(path)
            sources, constructors = declarations(paths)
            evidence = source_set(engine,paths;prefix="AIMORA.jl/src/")
            for name in names(owner)
                isdefined(owner,name) || continue
                type = getfield(owner,name)
                type isa DataType || type isa UnionAll || continue
                parentmodule(type) == owner || continue
                isabstracttype(type) && continue
                fields = list(string(field,"::",fieldtype(type,field)) for field in fieldnames(type))
                kind = type <: AIMORA.TransformerApparatus.AbstractTransformerTierModel ? "transformer variant" :
                    type <: Enum ? "enumeration" : name in devices ? "device law" :
                    family == "ConverterSystems" && endswith(string(name),"Study") ? "converter study" :
                    endswith(string(name), "Parameters") ? "parameter set" : "support or contract type"
                declaring = sources[string(nameof(type))]
                location = "AIMORA.jl/src/" * replace(relpath(declaring,engine), '\\'=>'/')
                row!(rows, kind, family, string(family,".",name), location, digest(declaring); evidence...,
                    inputs=fields, search=name, benchmark=list(sort(get(cases,string(name),["unknown"]))),
                    constructor=get(constructors,string(name),""), gap=kind == "transformer variant" ?
                        "Drawing nameplates have no apparatus lowering or study binding" :
                        "Type fields include support and result records. Constructor inputs require review.")
                type <: Enum || continue
                for item in instances(type)
                    selection, contract = get(selectors,name,("enumeration value",string(name)))
                    constructor = get(constructors,last(split(contract,'.')),"")
                    if name in (:ExtendedVSCControllerFamily, :ExtendedVSCFilterFamily)
                        occursin("family::",constructor) || error("Missing keyword contract for $item")
                    end
                    row!(rows, selection, family,
                        string(family,".",name,".",item), location, digest(declaring); evidence...,
                        inputs=contract, search=item,
                        benchmark=list(sort(get(cases,string(item),["unknown"]))), constructor,
                        gap=selection == "machine variant" ?
                            "Explicit neutral and shaft data require a study adapter" :
                            haskey(selectors,name) ? "No qualified Studio selection or study binding" :
                            "Enum values include controls and settings. Do not count as separate devices.")
                end
            end
        end
    end
end

function generate()
    rows = String[]
    cases = Dict{String,Vector{String}}()
    studio!(rows, cases)
    engine!(rows, cases)
    power_flow!(rows)
    Set(string.(instances(AIMORA.MeasurementChains.MeasurementProductFamily))) == Set(values(measurements)) ||
        error("Review measurement family names")
    all(name -> length(cases[name]) == 1, values(measurements)) || error("Review measurement examples")
    all(name -> haskey(cases,name), values(transformer_models)) || error("Missing transformer example")
    Set(string.(instances(AIMORA.ModernMachines.ModernMachineFamily))) == Set(values(machine_models)) ||
        error("Review machine family names")
    alternatives!(rows)
    allunique(rows) || error("Repeated model inventory row")
    count(startswith("\"3\",\"transformer variant\""),rows) == 7 || error("Review transformer variant coverage")
    count(startswith("\"3\",\"machine variant\""),rows) == 6 || error("Review modern machine coverage")
    count(startswith("\"3\",\"example\",\"ModernMachines\""),rows) == 7 ||
        error("Review modern machine example coverage")
    count(startswith("\"3\",\"example\",\"TransformerApparatus\""),rows) == 7 ||
        error("Review transformer example coverage")
    return join(columns,",") * "\n" * join(sort!(rows),"\n") * "\n"
end

function check_included_sources()
    mktempdir() do directory
        entry = joinpath(directory,"family.jl")
        contract = joinpath(directory,"contract.jl")
        validation = joinpath(directory,"validation.jl")
        write(entry, "module Family\ninclude(joinpath(@__DIR__, \"contract.jl\"))\nend\n")
        write(contract, "Base.@kwdef struct Settings\n    gain::Float64 = 1.0\nend\ninclude(\"validation.jl\")\n")
        write(validation, "valid(x) = x.gain >= 0\n")
        paths = included_sources(entry)
        @assert Set(paths) == Set([entry,contract,validation])
        sources, signatures = declarations(paths)
        @assert sources["Settings"] == contract && occursin("gain::Float64 = 1.0",signatures["Settings"])
        original = source_set(directory,paths)
        @assert original == source_set(directory,reverse(paths))
        write(validation, "valid(x) = x.gain > 0\n")
        revised = source_set(directory,paths)
        @assert revised.source_set != original.source_set
        write(contract,replace(read(contract,String),"1.0"=>"2.0"))
        @assert source_set(directory,paths).source_set != revised.source_set
        @assert occursin("gain::Float64 = 2.0",last(declarations(paths))["Settings"])
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    csv = generate()
    if ARGS == ["--check"]
        check_included_sources()
        replace(read(output, String), "\r\n" => "\n") == csv || error("Model inventory changed. Review sources and regenerate coverage.csv")
    elseif isempty(ARGS)
        print(csv)
    else
        error("Use --check or redirect stdout to the equipment coverage file")
    end
end
end
