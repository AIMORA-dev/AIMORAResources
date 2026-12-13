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
    "public_constructor", "graphic_reference", "definition_sha256")

digest(path) = bytes2hex(sha256(replace(read(path, String), "\r\n" => "\n")))
list(items) = join(items, " | ")
quote_csv(item) = "\"" * replace(string(item), "\"" => "\"\"") * "\""
function row!(rows, kind, family, id, source, hash; version="", studies="", inputs="", symbol="", ports="",
        search="", placement="unmapped", editing="unmapped", validation="unverified",
        execution="unverified", gap="No qualified Studio adapter for this record",
        manufacturer="unknown", rights="verify separately", benchmark="unknown",
        constructor="", graphic="", definition="")
    values = ("2", kind, family, id, version, studies, inputs, symbol, ports, search, placement,
        editing, validation, execution, gap, "unverified", "unverified", manufacturer, "unknown",
        "unknown", benchmark, "unknown", rights, source, hash, constructor, graphic, definition)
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

function example!(rows, cases, case, family; tier=nothing)
    startswith(case,"emt_") || error("Unexpected example identifier")
    source = "AIMORACases/examples/emt/" * chop(case; head=4,tail=0) * "/outputs/summary.md"
    path = joinpath(dirname(root), source)
    summary = read(path,String)
    startswith(summary, "# " * case * " ") || error("Review example identity for $case")
    if isnothing(tier)
        match_family = match(r"`family`: ([a-z_]+)",summary)
        isnothing(match_family) && error("Missing machine family for $case")
        variant = machine_models[only(match_family.captures)]
    else
        occursin("`tier`: $(tier)_transformer_apparatus",summary) || error("Review transformer tier for $case")
        variant = transformer_models[tier]
    end
    push!(get!(cases, variant, String[]), case)
    row!(rows,"example",family,case,source,digest(path); studies="EMT", inputs=variant, benchmark=case,
        gap="Archived synthetic case only. No Studio study binding or independent benchmark assigned.")
end

function studio!(rows, cases)
    source = "equipment/models.toml"
    convention = equipment_symbol_conventions()["iec_sld"]
    graphic_for(id) = haskey(convention["references"],id) ?
        convention["edition"] * " " * convention["references"][id] : "AIMORA original"
    for model in values(equipment_model_definitions())
        inputs = list(f["field"] * " " * get(f, "unit", get(f, "kind", "choice")) *
            (f["required"] ? " required" : " optional") for f in model["fields"])
        ports = list(string(p["role"], " ", join(p["phases"]), " end ", p["end_number"],
            " sequence ", p["sequence"]) for p in model["ports"])
        row!(rows, "drawing variant", model["family"], model["id"], source, digest(joinpath(root, source));
            version=model["version"], inputs, symbol=model["symbol"], ports,
            search=list([model["label"]; model["aliases"]]), placement="three-phase AC",
            editing="Inspector nameplate", validation="application input checks",
            execution="unavailable", gap=model["study"], graphic=graphic_for(model["symbol"]),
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

# Parse explicit constructor declarations without evaluating source or treating stored
# state as user input. Macro-generated and implicit constructors need separate review.
function constructor_signatures()
    signatures = Dict{String,Set{String}}()
    function inspect(node)
        node isa Expr || return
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
        foreach(inspect, node.args)
    end
    for (dir, _, files) in walkdir(joinpath(engine,"models")), file in files
        endswith(file, ".jl") || continue
        inspect(Meta.parseall(read(joinpath(dir,file),String)))
    end
    return Dict(key => list(sort!(collect(values))) for (key,values) in signatures)
end

function engine!(rows, cases)
    constructors = constructor_signatures()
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
                row!(rows, kind, family, string(family,".",name), "AIMORA.jl/src/" * relative, digest(path);
                    inputs=fields, search=name, benchmark=list(sort(get(cases,string(name),["unknown"]))),
                    constructor=get(constructors,string(name),""), gap=kind == "transformer variant" ?
                        "Drawing nameplates have no apparatus lowering or study binding" :
                        "Type fields include support and result records. Constructor inputs require review.")
                type <: Enum || continue
                for item in instances(type)
                    selection, contract = get(selectors,name,("enumeration value",string(name)))
                    row!(rows, selection, family,
                        string(family,".",name,".",item), "AIMORA.jl/src/" * relative, digest(path);
                        inputs=contract, search=item,
                        benchmark=list(sort(get(cases,string(item),["unknown"]))), constructor=get(constructors,last(split(contract,'.')),""),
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
    all(name -> haskey(cases,name), values(transformer_models)) || error("Missing transformer example")
    Set(string.(instances(AIMORA.ModernMachines.ModernMachineFamily))) == Set(values(machine_models)) ||
        error("Review machine family names")
    alternatives!(rows)
    allunique(rows) || error("Repeated model inventory row")
    count(startswith("\"2\",\"transformer variant\""),rows) == 7 || error("Review transformer variant coverage")
    count(startswith("\"2\",\"machine variant\""),rows) == 6 || error("Review modern machine coverage")
    count(startswith("\"2\",\"example\",\"ModernMachines\""),rows) == 7 ||
        error("Review modern machine example coverage")
    count(startswith("\"2\",\"example\",\"TransformerApparatus\""),rows) == 7 ||
        error("Review transformer example coverage")
    return join(columns,",") * "\n" * join(sort!(rows),"\n") * "\n"
end

if abspath(PROGRAM_FILE) == @__FILE__
    csv = generate()
    if ARGS == ["--check"]
        replace(read(output, String), "\r\n" => "\n") == csv || error("Model inventory changed. Review sources and regenerate coverage.csv")
    elseif isempty(ARGS)
        print(csv)
    else
        error("Use --check or redirect stdout to the equipment coverage file")
    end
end
end
