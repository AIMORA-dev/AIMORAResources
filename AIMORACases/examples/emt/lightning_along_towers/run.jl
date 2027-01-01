#!/usr/bin/env julia

using Printf

include(normpath(joinpath(@__DIR__, "..", "..", "load_aimora.jl")))
include(normpath(joinpath(@__DIR__, "..", "..", "support", "ExampleSupport.jl")))

using AIMORA
using AIMORA.DeckParser
using AIMORA.EMTStudy
using .ExampleSupport

AIMORA.require_solver()

"""Run the input after replacing complete cards, and return the trace."""
function run_variant(replacements...; kwargs...)
    text = read(joinpath(@__DIR__, "lightning_along_towers.deck"), String)
    for (old, new) in replacements
        count(old, text) >= 1 || error("input card not found: $old")
        text = replace(text, old => new)
    end
    mktempdir() do directory
        path = joinpath(directory, "lightning_along_towers.deck")
        write(path, text)
        parsed = parse_example_deck(path)
        assert_deck_valid!(parsed)
        return run_deck_emt(parsed; time_horizon = :deck, kwargs...)
    end
end

voltage(trace, node) =
    vec(trace.voltage_pu[findfirst(==(node), String.(trace.node_names)), :])

output_dir = artifact_directory(ARGS, joinpath(@__DIR__, "outputs"))
trace = run_variant()
gaps = ["tower_$(k)_gap_kv_per_ka" => voltage(trace, "T$k-GW") .- voltage(trace, "T$k-PH") for k in 1:5]
peaks = [maximum(abs, last(item)) for item in gaps]
write_series_csv(joinpath(output_dir, "lightning_along_towers_timeseries.csv"),
    "time_s", trace.time_s, gaps)
write_waveform_svg(joinpath(output_dir, "lightning_along_towers_waveforms.svg"),
    1e6 .* trace.time_s, gaps; title = "Insulation voltage along the line",
    x_label = "time (µs)", y_label = "voltage (kV per kA)")
write_key_value_summary(joinpath(output_dir, "summary.md"), "Lightning Along the Towers", (
    peak_gap_kv_per_ka = Tuple(round.(peaks; digits = 3)),
    tower_spacing_miles = 0.2,
    footing_resistance_ohm = (50, 25, 25, 25, 25),
))
@printf("Peak gap voltage (kV per kA): %s\n", join(round.(peaks; digits = 3), ", "))
