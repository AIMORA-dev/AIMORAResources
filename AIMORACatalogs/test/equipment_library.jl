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
    @test length(authored["entries"]) == 21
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
