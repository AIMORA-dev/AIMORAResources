using TOML

@testset "declared equipment terminal inventory" begin
    document = AIMORACatalogs.equipment_library_document()
    inventory = AIMORACatalogs.equipment_terminal_inventory(document)
    @test length(inventory) == 14
    @test issorted(getproperty.(inventory, :catalogue_id))
    transformer = only(filter(entry -> entry.equipment_class == "transformer.two_winding", inventory))
    @test transformer.symbol_id == "transformer.two_winding"
    @test getproperty.(transformer.terminals, :id) == ["primary", "secondary"]
    @test eltype(inventory) === EquipmentSymbolMetadata
    @test eltype(transformer.terminals) === EquipmentTerminalMetadata
    @test isconcretetype(eltype(inventory))
    @test isconcretetype(eltype(transformer.terminals))
    @test all(terminal -> terminal.role == "electrical", transformer.terminals)
    @test all(terminal -> terminal.direction == "bidirectional", transformer.terminals)
    for field in ("id", "role", "direction"), invalid in ("", " ambiguous ", "bad\nvalue", 1)
        malformed = deepcopy(document)
        malformed["equipment"][1]["terminal"][1][field] = invalid
        @test_throws ArgumentError AIMORACatalogs.equipment_terminal_inventory(malformed)
    end
    duplicate = deepcopy(document)
    push!(duplicate["equipment"][1]["terminal"], deepcopy(duplicate["equipment"][1]["terminal"][1]))
    @test_throws ArgumentError AIMORACatalogs.equipment_terminal_inventory(duplicate)
    duplicate_equipment = deepcopy(document)
    push!(duplicate_equipment["equipment"], deepcopy(duplicate_equipment["equipment"][1]))
    @test_throws ArgumentError AIMORACatalogs.equipment_terminal_inventory(duplicate_equipment)
    missing = deepcopy(document)
    delete!(missing["equipment"][1], "terminal")
    @test_throws ArgumentError AIMORACatalogs.equipment_terminal_inventory(missing)
    @test document == AIMORACatalogs.equipment_library_document()
end

@testset "native equipment collections and reusable assemblies" begin
    document = AIMORACatalogs.equipment_library_document()
    @test document["schema"] == "aimora-equipment-library-v1"
    @test document["version"] == "1.0.0"
    @test [item["scope"] for item in document["collection"]] ==
          ["system", "user", "project"]
    @test [item["mutable"] for item in document["collection"]] ==
          [false, true, true]
    @test length(document["equipment"]) == 14
    @test length(document["assembly"]) == 2
    @test Set(item["category"] for item in document["equipment"]) == Set((
        "transformer",
        "current_transformer",
        "voltage_transformer",
        "switching",
        "cable",
        "bus",
        "load",
        "grounding",
        "machine",
        "converter",
        "storage",
        "source",
        "annotation",
    ))

    symbol_manifest = TOML.parsefile(normpath(joinpath(
        @__DIR__,
        "..",
        "..",
        "symbol-collections",
        "manifest.toml",
    )))
    system_symbols = Set(only(filter(
        item -> item["scope"] == "system",
        symbol_manifest["collection"],
    ))["symbols"])
    @test all(item["symbol_id"] in system_symbols for item in document["equipment"])

    native = AIMORACatalogs.native_equipment_library_document()
    @test native["source_owner"] == "AIMORAResources/AIMORACatalogs"
    @test length(native["entries"]) == 16
    @test Dict(item["scope"] => item["count"] for item in native["collections"]) ==
          Dict("system" => 16, "user" => 0, "project" => 0)
    authored = AIMORACatalogs.native_equipment_library_document(; authoring = true)
    supply(doc) = only(e for e in doc["entries"] if e["id"] == "aimora://catalog/system/power.source@1.0.0")
    @test supply(native)["symbol_id"] == "power.source"
    @test supply(authored)["symbol_id"] == "power.grid_supply"
    ground(doc) = only(e for e in doc["entries"] if e["symbol_id"] == "power.ground")
    @test occursin("No physical earth connection", ground(authored)["description"])
    @test occursin("negative source node", ground(authored)["description"])
    @test occursin("Protective or functional", ground(native)["description"])
    @test length(authored["entries"]) == 22
    for spec in AIMORACatalogs.THREE_PHASE_AUTHORING
        entry = only(filter(e -> e["id"] == spec.id, authored["entries"]))
        @test entry["symbol_id"] == spec.symbol
        @test all(in(entry["keywords"]), get(AIMORACatalogs.EQUIPMENT_ALIASES, spec.symbol, String[]))
    end
    @test all(spec -> count(entry -> entry["id"] == spec.id, authored["entries"]) == 1,
        AIMORACatalogs.EQUIPMENT_AUTHORING)
    feeder = only(filter(
        item -> item["id"] ==
                "aimora://catalog/system/assembly.feeder_bay@1.0.0",
        native["entries"],
    ))
    @test feeder["kind"] == "assembly"
    @test feeder["member_count"] == 6
    @test length(feeder["parts"]) == 6
end

@testset "Transformer terminal roles and nameplate inputs" begin
    models = AIMORACatalogs.equipment_model_definitions()
    for model in values(models)
        model["family"] == "transformer" || continue
        basic = model["id"] == "transformer.two_winding"
        @test VersionNumber(model["version"]) == (basic ? v"1.0.0" : v"1.1.0")
        original = equipment_model_definitions(;original_windings=true)[model["id"]]
        @test original["version"] == "1.0.0"
        @test (equipment_model_signature(model) == equipment_model_signature(original)) == basic
        pins = Dict(t["role"] => t for t in model["ports"])
        @test pins["primary"]["end_number"] == pins["secondary"]["sequence"] == 1
        @test pins["secondary"]["end_number"] == pins["primary"]["sequence"] == 2
        @test all(pin["phases"] == ["A", "B", "C"] for pin in values(pins))
        fields = Dict(f["field"] => f for f in model["fields"])
        @test Set(k for (k,v) in fields if v["required"]) == Set(model["required"])
        for role in keys(pins)
            @test fields["$role.current"]["unit"] == "A"
            @test fields["$role.current"]["alternate_unit"] == "kA"
            @test fields["$role.tap_step"]["unit"] == "%"
            @test fields["$role.tap_neutral"]["kind"] == "position"
        end
    end
    @test models["transformer.three_winding"]["terminals"] == ["tertiary","primary","secondary"]
    @test "test.reference" in models["transformer.two_winding_tests"]["required"]
end

@testset "Dated graphic references are separate from study identity" begin
    iec = AIMORACatalogs.equipment_symbol_conventions()["iec_sld"]
    @test iec["edition"] == "IEC 60617 DB snapshot 2019-09-03"
    @test iec["references"] == Dict("transformer.two_winding" => "S00841",
        "transformer.three_winding" => "S00844", "passive.resistor" => "S00555",
        "passive.shunt_capacitor" => "S00567")
end

@testset "Resolved model identity excludes drawing style and list order" begin
    models = equipment_model_definitions()
    signatures = equipment_model_signature.(values(models))
    @test allunique(signatures)
    for model in values(models)
        presentation = merge(model, Dict("symbol"=>"other", "convention"=>"other", "label"=>"alternate",
            "ports"=>reverse(model["ports"]), "fields"=>reverse(model["fields"])))
        @test equipment_model_signature(model) == equipment_model_signature(presentation)
        changed = deepcopy(presentation)
        changed["ports"][1]["sequence"] = 99
        @test equipment_model_signature(model) != equipment_model_signature(changed)
        @test equipment_model_signature(model) != equipment_model_signature(merge(model, Dict("version"=>"2.0.0")))
    end
end

@testset "Fixed-port equipment input schema and catalogue bindings" begin
    models = equipment_model_definitions()
    @test length(models) == 36
    closed = models["breaker.rated_closed"]
    @test closed["contact_state"] == "closed"
    @test closed["ports"] == models["breaker.rated_open"]["ports"]
    @test equipment_model_signature(closed) != equipment_model_signature(merge(closed,Dict("contact_state"=>"open")))
    step = models["source.step_voltage"]
    @test step["terminals"] == ["positive","negative"]
    @test only(step["fields"])["orientation"] == "instantaneous"
    @test only(step["fields"])["default"] == "1"
    @test only(step["fields"])["unit"] == "V"
    @test only(step["fields"])["required"]
    reference = models["reference.circuit"]
    @test isempty(reference["fields"])
    @test reference["terminals"] == ["connection"]
    @test only(reference["ports"])["catalog_role"] == "terminal"
    for model in (step,reference)
        @test all(p["phases"] == ["DC"] for p in model["ports"])
        @test allunique(first.(AIMORACatalogs.equipment_model_binding(model,"hash")))
    end
    for spec in AIMORACatalogs.EQUIPMENT_AUTHORING
        @test count(m -> m["catalog"] == spec.id && get(m,"mode","") == "compact" &&
            get(m,"default",false), values(models)) == 1
    end
    inventory = Dict(item.catalogue_id => item for item in equipment_terminal_inventory())
    for (prefix,phases,specs) in (("busbar.dc.",["DC"],AIMORACatalogs.EQUIPMENT_AUTHORING),
            ("busbar.ac.",["A","B","C"],AIMORACatalogs.THREE_PHASE_AUTHORING))
        single,span = models[prefix*"single"],models[prefix*"span"]
        spec = only(s for s in specs if s.id == single["catalog"])
        @test AIMORACatalogs.busbar_specification(spec,single) == spec
        @test AIMORACatalogs.busbar_specification(spec,span).terminals == Tuple("tap$i" for i in 1:5)
        @test span["common_node"]
        @test equipment_model_signature(span) != equipment_model_signature(merge(span,Dict("common_node"=>false)))
        @test all(p["phases"] == phases && p["catalog_role"] == only(inventory[spec.id].terminals).id
            for p in span["ports"])
        @test allunique(first.(AIMORACatalogs.equipment_model_binding(span,"hash")))
    end
    for family in ("breaker", "grid_supply", "synchronous_generator", "disconnector", "cable", "resistor", "capacitor", "inductor", "induction_motor", "static_load")
        modes = family in ("resistor","capacitor","inductor") ? ("compact",) : family in ("induction_motor","grid_supply","synchronous_generator","disconnector") ?
            ("three-phase AC",) : ("compact","three-phase AC")
        @test Set(m["mode"] for m in values(models) if m["family"] == family) == Set(modes)
        for mode in modes
            options = [m for m in values(models) if m["family"] == family && m["mode"] == mode]
            if family == "breaker" && mode == "three-phase AC"
                @test sort([m["id"] for m in options]) == ["breaker.open", "breaker.rated_closed", "breaker.rated_open"]
            else
                @test length(options) == 2
            end
            basic = only(m for m in options if get(m,"default",false))
            @test all(m["ports"] == basic["ports"] for m in options)
            for model in options
                @test model["version"] == "1.0.0"
                phases = mode == "compact" ? ["DC"] : ["A","B","C"]
                @test all(pin["phases"] == phases for pin in model["ports"])
                roles = [pin["catalog_role"] for pin in model["ports"]]
                if family == "synchronous_generator"
                    @test roles == ["stator"]
                    @test model["terminals"] == ["terminal"]
                    @test getproperty.(inventory[model["catalog"]].terminals,:id) == ["stator","shaft"]
                elseif family in ("breaker", "grid_supply", "disconnector", "cable", "static_load")
                    @test roles == getproperty.(inventory[model["catalog"]].terminals, :id)
                else
                    @test roles == model["terminals"]
                end
                binding = AIMORACatalogs.equipment_model_binding(model, "signature")
                @test allunique(first.(binding))
                @test length(binding) == 3 + 3 * length(roles)
                @test Dict(binding)["model.id"] == model["id"]
                @test Set(f["field"] for f in model["fields"] if f["required"]) == Set(model["required"])
                for f in model["fields"]
                    @test f["minimum_exclusive"] == 0
                    @test f["unit"] in ("W", "m", "ohm", "A", "kV", "Hz", "V", "F", "H", "MVA")
                    @test haskey(f,"default") == startswith(f["path"],"electrical.")
                    if haskey(f,"default")
                        @test f["default"] == Dict("resistor"=>"1.5811","inductor"=>"0.005",
                            "capacitor"=>"0.000005","cable"=>"100")[family]
                    end
                end
            end
        end
    end
end
