# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

"""Versioned authoring declarations consumed by Studio's compact Project materializer."""
const EQUIPMENT_AUTHORING = (
    (id = "aimora://catalog/system/power.step_voltage_source@1.0.0",
     label = "Step voltage source", category = "source", model = "asset.step_voltage_source",
     symbol = "power.step_voltage_source", terminals = ("positive", "negative"),
     parameters = (("step_voltage", "1", "V"),), prefix = "V"),
    (id = "aimora://catalog/system/passive.resistor@1.0.0",
     label = "Resistor", category = "passive", model = "asset.resistor",
     symbol = "passive.resistor", terminals = ("in", "out"),
     parameters = (("resistance", "1.5811", "ohm"),), prefix = "R"),
    (id = "aimora://catalog/system/passive.inductor@1.0.0",
     label = "Inductor", category = "passive", model = "asset.inductor",
     symbol = "passive.inductor", terminals = ("in", "out"),
     parameters = (("inductance", "0.005", "H"),), prefix = "L"),
    (id = "aimora://catalog/system/passive.shunt_capacitor@1.0.0",
     label = "Capacitor", category = "passive", model = "asset.shunt_capacitor",
     symbol = "passive.shunt_capacitor", terminals = ("bus", "return"),
     parameters = (("capacitance", "0.000005", "F"),), prefix = "C"),
    (id = "aimora://catalog/system/power.ground@1.0.0",
     label = "Circuit reference (ground)", category = "grounding", model = "asset.circuit_reference",
     symbol = "power.ground", terminals = ("connection",), parameters = (), prefix = "G"),
    (id = "aimora://catalog/system/network.cable@1.0.0",
     label = "Power cable", category = "cable", model = "asset.power_cable",
     symbol = "network.cable", terminals = ("from", "to"),
     parameters = (("length", "100", "m"),), prefix = "W"),
    # Keep one terminal for the default form. Resolve the span at placement.
    (id = "aimora://catalog/system/power.busbar@1.0.0",
     label = "Busbar", category = "bus", model = "asset.busbar",
     symbol = "power.busbar", terminals = ("right",), parameters = (), prefix = "B"),
    (id = "aimora://catalog/system/switching.circuit_breaker@1.0.0",
     label = "Circuit breaker", category = "switching", model = "asset.circuit_breaker",
     symbol = "switching.circuit_breaker", terminals = ("incoming", "outgoing"),
     parameters = (), prefix = "Q"),
    (id = "aimora://catalog/system/load.static@1.0.0",
     label = "Static load", category = "load", model = "asset.static_load",
     symbol = "load.static", terminals = ("supply",), parameters = (), prefix = "L"),
)

authoring_signature(spec) = join((spec.id, spec.model, spec.symbol, spec.prefix, spec.terminals...,
    (join(parameter, ":") for parameter in spec.parameters)...), "\n")

"""Three-phase drawing assets. Only electrical symbol ports participate in the AC graph."""
const THREE_PHASE_AUTHORING = (
    (id = "aimora://catalog/system/power.source@1.0.0",
     label = "AC grid supply", category = "source", model = "asset.ac_grid_supply",
     symbol = "power.grid_supply", terminals = ("terminal",), parameters = (), prefix = "V"),
    (id = "aimora://catalog/system/transformer.two_winding@1.0.0",
     label = "Two-winding transformer", category = "transformer", model = "asset.ac_two_winding",
     symbol = "transformer.two_winding", terminals = ("primary", "secondary"),
     parameters = (), prefix = "T"),
    (id = "aimora://catalog/system/switching.disconnector@1.0.0",
     label = "Disconnector", category = "switching", model = "asset.ac_disconnector",
     symbol = "switching.disconnector", terminals = ("incoming","outgoing"),
     parameters = (), prefix = "QS"),
    (id = "aimora://catalog/system/machine.synchronous_generator@1.0.0",
     label = "Synchronous generator", category = "machine", model = "asset.ac_synchronous_generator",
     symbol = "machine.synchronous_generator", terminals = ("terminal",),
     parameters = (), prefix = "G"),
    (id = "aimora://catalog/system/machine.induction_motor@1.0.0",
     label = "Induction motor", category = "machine", model = "asset.ac_induction_motor",
     symbol = "machine.induction_motor", terminals = ("terminal",), parameters = (), prefix = "M"),
    (merge(item, (model = replace(item.model, "asset." => "asset.ac_"),))
        for item in EQUIPMENT_AUTHORING if item.symbol in
            ("network.cable", "power.busbar", "switching.circuit_breaker", "load.static"))...,
)

const EQUIPMENT_ALIASES = Dict(
    "switching.circuit_breaker" => ["cb", "mccb"],

    "machine.induction_motor" => ["im", "motor"],
    "passive.resistor" => ["res"],
)

const MODEL_SOURCE = joinpath(@__DIR__, "..", "equipment", "models.toml")
Base.include_dependency(MODEL_SOURCE)

function _transformer_measurements!(fields, model, measurements)
    model["version"] = measurements["version"]
    roles = [role for role in ("primary","secondary","tertiary") if role in model["terminals"]]
    function add(field,key,label,section)
        any(f -> f["field"] == key,fields) && return
        input = merge(field,Dict("field"=>key,"label"=>label,"section"=>section))
        get(input,"kind","") == "role" && (input["choices"] = roles)
        push!(fields,input)
    end
    for f in measurements["common"]
        section = startswith(f["field"],"control.") ? "controls_protection" : "study_facets"
        add(f,f["field"],f["label"],section)
    end
    for role in roles, f in measurements["winding"]
        add(f,role * "." * f["field"],uppercasefirst(role) * " " * lowercase(f["label"]),"equipment_construction")
    end
    for (a,b,group) in (("primary","secondary","test"),("primary","tertiary","test_pt"),
            ("secondary","tertiary","test_st"))
        b in roles || continue
        remaining = setdiff(roles,[a,b])
        title = uppercasefirst(a) * " / " * b * (isempty(remaining) ? "" : " (" * only(remaining) * " open)")
        for f in measurements["pair"]
            add(f,group * "." * f["field"],title * " · " * f["label"],"study_facets")
        end
        for role in (a,b), f in measurements["side"]
            add(f,group * "." * role * "_" * f["field"],title * " · " * role * " " * f["label"],"study_facets")
        end
    end
end

"""Resolve the selected drawing form without changing the existing single-terminal schema."""
function busbar_specification(spec, model)
    spec.id == model["catalog"] && spec.symbol == "power.busbar" ||
        error("Busbar drawing form requires a busbar declaration")
    get(model,"common_node",false) || return spec
    return merge(spec,(label=model["label"],model=spec.model * "_span",
        symbol=model["symbol"],terminals=Tuple(model["terminals"])))
end

function _busbar_definitions!(models, bus)
    for (mode,phases,prefix) in (("compact",["DC"],"busbar.dc."),("three-phase AC",["A","B","C"],"busbar.ac."))
        for form in bus["forms"]
            id = prefix * form["id"]
            contacts = form["terminals"]
            allunique(contacts) && !isempty(contacts) &&
                (length(contacts)>1) == get(form,"common_node",false) ||
                error("Invalid common-node contacts on $id")
            haskey(models,id) && error("Duplicate busbar model $id")
            ports = [Dict{String,Any}("role"=>role,"catalog_role"=>bus["catalog_role"],
                "sequence"=>i,"phases"=>copy(phases)) for (i,role) in enumerate(contacts)]
            models[id] = merge(Dict(k=>bus[k] for k in ("catalog","version","sign","study","unknown")),
                form,Dict{String,Any}("id"=>id,"family"=>"busbar","mode"=>mode,
                    "basis"=>"One $mode bus. Drawing units specify the span only.",
                    "ports"=>ports,"fields"=>Dict{String,Any}[],"required"=>String[]))
        end
    end
end

"""Return independent versioned model records with explicit terminal associations."""
function equipment_model_definitions(; original_windings=false)
    source = TOML.parsefile(MODEL_SOURCE)
    source["schema"] == "aimora-equipment-models-v1" || error("Unknown equipment model schema")
    models = Dict{String,Dict{String,Any}}()
    _busbar_definitions!(models, source["busbar"])
    for model in source["model"]
        id = model["id"]
        haskey(models, id) && error("Duplicate model $id")
        family = source["family"][model["family"]]
        keys = get(family,"terminal_keys",model["terminals"])
        terminals = [copy(source["terminal"][key]) for key in keys]
        [pin["role"] for pin in terminals] == model["terminals"] ||
            error("Terminal mapping does not resolve the drawing roles for $id")
        if get(model,"mode",nothing) == "compact" && family["mode"] == "three-phase AC"
            family = merge(family,source["compact"][model["family"]],Dict("mode"=>"compact"))
            for terminal in terminals
                terminal["phases"] = ["DC"]
            end
        end
        winding = model["family"] == "transformer"
        for field in ("role", winding ? "end_number" : "catalog_role", "sequence")
            allunique(t[field] for t in terminals) || error("Ambiguous $field for $id")
        end
        fields = Dict{String,Any}[copy(f) for f in family["nameplate"]]
        for t in terminals, f in get(family,"winding",[])
            push!(fields, merge(f, Dict("field" => t["role"] * "." * f["field"],
                "label" => uppercasefirst(t["role"]) * " " * lowercase(f["label"]))))
        end
        append!(fields, get(model, "inputs", []))
        measurements = source["transformer_measurements"]
        if !original_windings && id in measurements["applies_to"]
            _transformer_measurements!(fields,model,measurements)
        end
        paths = [f["field"] for f in fields]
        allunique(paths) && issubset(model["required"], paths) || error("Invalid inputs for $id")
        for f in fields
            f["required"] = f["field"] in model["required"]
        end
        if !winding
            specs = family["mode"] == "compact" ? EQUIPMENT_AUTHORING : THREE_PHASE_AUTHORING
            spec = only(s for s in specs if s.id == family["catalog"])
            model["symbol"] == spec.symbol && Tuple(model["terminals"]) == spec.terminals ||
                error("Unresolved equipment association for $id")
            for f in fields
                path = get!(f, "path", "nameplate." * f["field"])
                if startswith(path,"electrical.")
                    _, value, unit = only(p for p in spec.parameters if path == "electrical." * first(p))
                    f["unit"] == unit || error("Conflicting unit for $path")
                    f["default"] = value
                end
            end
            allunique(f["path"] for f in fields) || error("Ambiguous input paths for $id")
        end
        models[id] = merge(family, model, Dict("ports" => terminals, "fields" => fields))
    end
    return models
end

"""Dated graphic references, independent of model, exchange and study identity."""
function equipment_symbol_conventions()
    source = TOML.parsefile(MODEL_SOURCE)
    source["schema"] == "aimora-equipment-models-v1" || error("Unknown equipment model schema")
    return source["symbol_convention"]
end

"""Resolved electrical definition, independent of symbol artwork and search presentation."""
function equipment_model_signature(model)
    definition = Dict{String,Any}(key => model[key] for key in
        ("family", "catalog", "id", "version", "basis", "sign", "unknown", "neutral", "clock",
            "test_limit", "tap_limit", "current_limit", "exchange", "exchange_edition", "study", "mode", "common_node", "contact_state")
            if haskey(model,key))
    definition["schema"] = "aimora-equipment-models-v1"
    definition["ports"] = sort(model["ports"]; by = pin -> pin["role"])
    definition["fields"] = sort([Dict(k => v for (k,v) in f if k != "label") for f in model["fields"]];
        by = field -> field["field"])
    buffer = IOBuffer()
    TOML.print(buffer, definition; sorted = true)
    return String(take!(buffer))
end

"""Stable instance associations for a resolved model. Never infer them from array position."""
function equipment_model_binding(model, fingerprint)
    entries = Pair{String,Union{String,Int}}["model.id"=>model["id"], "model.version"=>model["version"],
        "model.definition_sha256"=>fingerprint]
    for pin in model["ports"]
        prefix = "terminal." * pin["role"] * "."
        push!(entries, prefix * "phases" => join(pin["phases"]), prefix * "sequence" => pin["sequence"])
        key = haskey(pin,"end_number") ? "end_number" : "catalog_role"
        push!(entries, prefix * key => pin[key])
    end
    return entries
end
