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
    text = read(joinpath(@__DIR__, "line_reclosing_overvoltage.deck"), String)
    for (old, new) in replacements
        count(old, text) >= 1 || error("input card not found: $old")
        text = replace(text, old => new)
    end
    mktempdir() do directory
        path = joinpath(directory, "line_reclosing_overvoltage.deck")
        write(path, text)
        parsed = parse_example_deck(path)
        assert_deck_valid!(parsed)
        return run_deck_emt(parsed; time_horizon = :deck, kwargs...)
    end
end

voltage(trace, node) =
    vec(trace.voltage_pu[findfirst(==(node), String.(trace.node_names)), :])

# Record the last 3.2 ms, which contains the closing at 25 ms.
const WINDOW = collect(12_400:14_000)
const UNCHARGED = "  SUP   PRER         -1.      .012" => "  SUP   PRER          1.        2."
const RESISTOR = "  CONT  SEND                .001" => "  CONT  SEND                300."

output_dir = artifact_directory(ARGS, joinpath(@__DIR__, "outputs"))
traces = (
    uncharged_line = run_variant(UNCHARGED; recorded_step_indices = WINDOW),
    trapped_charge = run_variant(; recorded_step_indices = WINDOW),
    closing_resistor = run_variant(RESISTOR; recorded_step_indices = WINDOW),
)
time_s = traces.trapped_charge.time_s
series = ["$(name)_far_end_v_pu" => voltage(trace, "FAR") for (name, trace) in pairs(traces)]
peaks = [maximum(abs, last(item)) for item in series]
write_series_csv(joinpath(output_dir, "line_reclosing_overvoltage_timeseries.csv"),
    "time_s", time_s, series)
write_waveform_svg(joinpath(output_dir, "line_reclosing_overvoltage_waveforms.svg"),
    1000 .* time_s, series; title = "Far-end voltage when a line is reclosed",
    x_label = "time (ms)", y_label = "voltage (pu)")
write_key_value_summary(joinpath(output_dir, "summary.md"), "Line Reclosing Overvoltage", (
    uncharged_line_peak_pu = peaks[1],
    trapped_charge_peak_pu = peaks[2],
    closing_resistor_peak_pu = peaks[3],
    wave_theory_pu = (2.0, 3.0, 1.0),
    line_travel_time_us = 200,
))
@printf("Far-end peaks (pu): %.3f %.3f %.3f\n", peaks...)
