# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

struct EquipmentTerminalMetadata
    id::String
    role::String
    direction::String
end

struct EquipmentSymbolMetadata
    catalogue_id::String
    equipment_class::String
    symbol_id::String
    terminals::Vector{EquipmentTerminalMetadata}
end

function _equipment_terminal_text(item, field, owner)
    value = get(item, field, nothing)
    value isa AbstractString || throw(ArgumentError("$owner requires a string $field."))
    (!isempty(strip(value)) && value == strip(value) && !any(iscntrl, value)) ||
        throw(ArgumentError("$owner has an invalid $field."))
    return String(value)
end

"""Inventory declared catalogue terminals without inferring electrical or visual-port compatibility.

Terminal roles and directions remain the catalogue's explicit metadata. Symbol-port mappings
and canonical domain/carrier validation are separate contracts.
"""
function equipment_terminal_inventory(document::AbstractDict = equipment_library_document())
    entries = get(document, "equipment", nothing)
    entries isa AbstractVector || throw(ArgumentError("Equipment inventory requires an equipment array."))
    inventory = EquipmentSymbolMetadata[]
    equipment_ids = Set{String}()
    for entry in entries
        entry isa AbstractDict || throw(ArgumentError("Equipment inventory entries must be tables."))
        id = _equipment_terminal_text(entry, "id", "Equipment entry")
        id in equipment_ids && throw(ArgumentError("Duplicate equipment identity $id."))
        push!(equipment_ids, id)
        symbol_id = _equipment_terminal_text(entry, "symbol_id", id)
        equipment_class = _equipment_terminal_text(entry, "equipment_class", id)
        declared = get(entry, "terminal", nothing)
        declared isa AbstractVector || throw(ArgumentError("$id requires a terminal array."))
        terminals = EquipmentTerminalMetadata[]
        terminal_ids = Set{String}()
        for terminal in declared
            terminal isa AbstractDict || throw(ArgumentError("$id terminal entries must be tables."))
            terminal_id = _equipment_terminal_text(terminal, "id", "$id terminal")
            terminal_id in terminal_ids &&
                throw(ArgumentError("$id has duplicate terminal identity $terminal_id."))
            push!(terminal_ids, terminal_id)
            push!(terminals, EquipmentTerminalMetadata(terminal_id,
                _equipment_terminal_text(terminal, "role", "$id terminal $terminal_id"),
                _equipment_terminal_text(terminal, "direction", "$id terminal $terminal_id")))
        end
        push!(inventory, EquipmentSymbolMetadata(id, equipment_class, symbol_id, terminals))
    end
    return sort!(inventory; by = entry -> entry.catalogue_id)
end
