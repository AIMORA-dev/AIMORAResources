module AIMORACatalogs

using TOML

export CatalogEntry,
       StudyFacet,
       available_assets,
       asset,
       asset_path,
       study_facet,
       study_tabs

struct StudyFacet
    study::Symbol
    parameters::Dict{Symbol,Any}
end

struct CatalogEntry
    id::Symbol
    equipment_class::Symbol
    manufacturer::Union{Nothing,String}
    model::String
    provenance::String
    licence::String
    common::Dict{Symbol,Any}
    facets::Dict{Symbol,StudyFacet}
end

package_root() = normpath(joinpath(@__DIR__, ".."))
catalog_root() = joinpath(package_root(), "catalogs")

function asset_paths()
    paths = String[]
    for (directory, _, files) in walkdir(catalog_root())
        for file in files
            endswith(file, ".toml") || continue
            push!(paths, joinpath(directory, file))
        end
    end
    return sort!(paths)
end

symbol_dict(data::AbstractDict) =
    Dict{Symbol,Any}(Symbol(key) => value for (key, value) in data)

const CATALOG_ENTRY_SCHEMA = "aimora-catalog-entry-v1"

function _require_field(data::AbstractDict, key::AbstractString, path::AbstractString)
    haskey(data, key) || throw(ArgumentError(
        "Catalog file $(path) is missing required field $(repr(key))",
    ))
    return data[key]
end

function load_asset(path::AbstractString)
    data = TOML.parsefile(path)
    schema = get(data, "schema", nothing)
    schema == CATALOG_ENTRY_SCHEMA || throw(ArgumentError(
        "Unsupported catalog schema $(repr(schema)) in $(path); expected $(repr(CATALOG_ENTRY_SCHEMA))",
    ))
    common_raw = _require_field(data, "common", path)
    common_raw isa AbstractDict || throw(ArgumentError(
        "Catalog file $(path) field \"common\" must be a table",
    ))
    common = symbol_dict(common_raw)
    facets = Dict{Symbol,StudyFacet}()
    for (study_name, parameters) in get(data, "study", Dict{String,Any}())
        study = Symbol(study_name)
        facets[study] = StudyFacet(study, symbol_dict(parameters))
    end
    entry = CatalogEntry(
        Symbol(_require_field(data, "id", path)),
        Symbol(_require_field(data, "equipment_class", path)),
        isempty(get(data, "manufacturer", "")) ? nothing : String(data["manufacturer"]),
        String(_require_field(data, "model", path)),
        String(_require_field(data, "provenance", path)),
        String(_require_field(data, "licence", path)),
        common,
        facets,
    )
    isempty(entry.provenance) && error("Catalog entry $(entry.id) in $(path) lacks provenance")
    isempty(entry.licence) && error("Catalog entry $(entry.id) in $(path) lacks a licence")
    isempty(entry.facets) && error("Catalog entry $(entry.id) in $(path) has no study facets")
    return entry
end

available_assets() = sort!([load_asset(path) for path in asset_paths()]; by = entry -> String(entry.id))

# Load only the requested entry, so an unrelated invalid file cannot make it unavailable.
asset(id::Symbol) = load_asset(asset_path(id))

asset_path(id::Symbol) = asset_path(id, asset_paths())

function asset_path(id::Symbol, paths::AbstractVector{<:AbstractString})
    for path in paths
        data = TOML.tryparsefile(path)
        data isa TOML.ParserError && continue
        get(data, "id", nothing) == String(id) && return path
    end
    throw(KeyError(id))
end

function study_facet(entry::CatalogEntry, study::Symbol)
    facet = get(entry.facets, study, nothing)
    facet === nothing && throw(KeyError(study))
    return facet
end

study_tabs(entry::CatalogEntry) = sort!(collect(keys(entry.facets)); by = String)

end
