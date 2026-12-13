# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
using AIMORAProject, AIMORAService, Test

const SOURCE = joinpath(@__DIR__, "pump_station.aimora.yaml")
const CABLE = "asset.w21"

function check_network(project)
    drawings, graphs = project.drawings, project.graphs
    @test length(drawings.sheets) == 2
    @test length(drawings.viewports) == 2
    @test count(row -> row.semantic_owner.value == CABLE, graphs.view_projections) == 2
    terminals = Dict(row.port.value => row.node.value for row in graphs.physical_connections)
    @test terminals["asset.q22.outgoing"] == terminals["asset.w21.from"] == "node.feed"
    @test terminals["asset.w21.to"] == terminals["asset.q30.incoming"] == "node.panel"
    @test Set(key for (key, node) in terminals if node == "node.mv") ==
        Set(["asset.q01.outgoing", "asset.q11.incoming", "asset.q12.incoming", "asset.q13.incoming"])
    @test !haskey(terminals, "asset.q13.outgoing")
    @test !haskey(terminals, "asset.q35.outgoing")
    cable = only(a for a in project.asset_library.assets if a.identity.id.value == CABLE)
    length_property = only(item for item in cable.common if string(item.path) == "electrical.length")
    @test string(length_property.path) == "electrical.length"
    @test length_property.value.quantity.unit.value == "m"
    distance = AIMORAProject.exact_rational(length_property.value.quantity.value)
    @test (distance.numerator, distance.denominator) == (85, 1)
    @test Set(route.semantic_connection for route in drawings.routes) ==
        Set(connection.identity.id for connection in graphs.physical_connections)
    for route in drawings.routes
        @test all(a.x == b.x || a.y == b.y for (a, b) in zip(route.points, Iterators.drop(route.points, 1)))
    end
end

function check_scene(scene, tag)
    @test isempty(scene["unsupported_owner_ids"])
    symbol = only(filter(item -> item["owner_id"] == CABLE, scene["symbol_instances"]))
    @test Set(p["id"] for p in symbol["electrical_ports"]) == Set(["asset.w21.from", "asset.w21.to"])
    @test all(!p["open"] for p in symbol["electrical_ports"])
    # Confirm the drawn leads meet the projected pins even after moving and rotating.
    view = split(symbol["projection_id"], '.')[2]
    for port in symbol["electrical_ports"]
        role = split(port["id"], '.')[end]
        route = only(item for item in scene["items"] if item["owner_id"] == "wire.$view.W21.$role")
        @test first(route["points"]) == port["point"]
        @test route["electrical_node"] == (role == "from" ? "node.feed" : "node.panel")
    end
    labels = [get(item, "text", "") for item in scene["items"]]
    @test count(==(tag), labels) == 2
    @test "85 m" in labels
    return symbol
end

function exercise(root)
    path = cp(SOURCE, joinpath(root, "station.aimora.yaml"))
    baseline = open_project(path).value.project
    check_network(baseline)
    state = AIMORAService.ServiceState(ServiceConfiguration(endpoint = joinpath(root, "station.sock"),
        session_token = repeat("a", 64), allowed_roots = [root]))
    serial = Ref(0)
    function send(operation, request)
        serial[] += 1
        AIMORAService.dispatch_request!(state, string(serial[]), operation, request).result
    end
    start() = send("project.open", Dict("path" => path, "mode" => "drafting"))
    opened = start()
    @test !opened["can_run_transient"]
    @test opened["drawing_view_id"] == "model.overview"
    pid = opened["project_id"]
    revision = Ref(opened["revision"])
    function edit(op, ids = String[], points = []; attributes = Dict())
        result = send("semantic.commit", Dict("project_id" => pid, "operation" => op,
            "base_revision" => revision[], "transaction_id" => "station-$(serial[])",
            "semantic_ids" => ids, "points" => points, "attributes" => attributes))
        @test result["status"] == "accepted"
        revision[] = result["revision"]
        result
    end
    switch(view) = edit("view.switch"; attributes = Dict("view_id" => view))
    function inspect_view(response, tag)
        symbol = check_scene(response["drawing_scene"], tag)
        row = only(filter(row -> row["owner_id"] == CABLE, response["equipment"]))
        @test row["name"] == tag
        @test row["projection_id"] == symbol["projection_id"]
        doc = send("inspector.describe", Dict("project_id" => pid, "asset_id" => CABLE,
            "projection_id" => row["projection_id"], "view_id" => response["drawing_view_id"]))
        @test doc["values"]["asset.name"]["value"] == tag
        @test doc["values"]["rating.electrical.length"]["value"] == "85"
        return doc["revision"]
    end
    motor() = send("inspector.describe", Dict("project_id" => pid, "asset_id" => "asset.m01",
        "projection_id" => "drawing.overview.M01", "view_id" => "model.overview"))
    @test motor()["values"]["rating.nameplate.output"]["value"] == "30000"
    motor_request() = Dict("project_id" => pid, "asset_id" => "asset.m01", "base_revision" => motor()["revision"])
    changed = send("inspector.commit", merge(motor_request(), Dict("edits" =>
        [Dict("path" => "rating.nameplate.output", "value" => "32000")])))
    @test any(item -> occursin("32 kW", get(item, "text", "")), changed["drawing_scene"]["items"])
    restored = send("inspector.undo", motor_request())
    @test restored["drawing_scene"] == opened["drawing_scene"]
    revision[] = restored["drawing_revision"]
    inspect_view(opened, "W21")
    detail = switch("model.panel")
    initial = inspect_view(detail, "W21")
    rename(tag) = send("inspector.commit", Dict("project_id" => pid, "asset_id" => CABLE,
        "base_revision" => initial, "edits" => [Dict("path" => "asset.name", "value" => tag)]))
    @test_throws ServiceError rename("q11")
    renamed = rename("W99")
    @test Set(renamed["affected_view_ids"]) == Set(["model.overview","model.panel"])
    @test_throws ServiceError rename("stale")
    revision[] = renamed["drawing_revision"]
    check_scene(renamed["drawing_scene"], "W99")
    overview = switch("model.overview")
    inspect_view(overview, "W99")
    moved = edit("modify.move", [CABLE], [[350,455], [370,455]])
    rotated = edit("modify.rotate_quarter", [CABLE], [[370,455]])
    check_scene(moved["drawing_scene"], "W99")
    check_scene(rotated["drawing_scene"], "W99")
    @test edit("edit.undo")["drawing_scene"] == moved["drawing_scene"]
    @test edit("edit.redo")["drawing_scene"] == rotated["drawing_scene"]
    @test edit("edit.undo")["drawing_scene"] == moved["drawing_scene"]
    @test edit("edit.undo")["drawing_scene"] == overview["drawing_scene"]
    pages = send("project.describe", Dict("project_id" => pid, "base_revision" => revision[],
        "sheet_range" => Dict("first" => 1, "last" => 2)))["pages"]
    @test length(pages) == 2
    for page in pages
        check_scene(only(page["scene"]["paper"]["viewports"])["model"], "W99")
    end
    @test send("project.save", Dict("project_id" => pid, "base_revision" => revision[]))["saved"]
    send("project.close", Dict("project_id" => pid))
    reopened = start()
    pid = reopened["project_id"]
    revision[] = reopened["revision"]
    inspect_view(reopened, "W99")
    inspect_view(switch("model.panel"), "W99")
    final = open_project(path).value.project
    @test final.graphs == baseline.graphs
    @test final.asset_library == baseline.asset_library
    check_network(final)
end

@testset "Industrial feeder identity, drawing and issue" begin
    mktempdir(exercise)
end
