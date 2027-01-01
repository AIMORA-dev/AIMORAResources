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
    text = read(joinpath(@__DIR__, "capacitor_closing_angle.deck"), String)
    for (old, new) in replacements
        count(old, text) >= 1 || error("input card not found: $old")
        text = replace(text, old => new)
    end
    mktempdir() do directory
        path = joinpath(directory, "capacitor_closing_angle.deck")
        write(path, text)
        parsed = parse_example_deck(path)
        assert_deck_valid!(parsed)
        return run_deck_emt(parsed; time_horizon = :deck, kwargs...)
    end
end

voltage(trace, node) =
    vec(trace.voltage_pu[findfirst(==(node), String.(trace.node_names)), :])

const ANGLES = 0:9:180   # electrical degrees after a voltage zero; 9 degrees is 0.5 ms

output_dir = artifact_directory(ARGS, joinpath(@__DIR__, "outputs"))
closing_card(angle) = "  BUS   CAP         .010" =>
    "  BUS   CAP   " * lpad(@sprintf("%.4f", 0.010 + angle / 18_000), 10)
traces = [run_variant(closing_card(angle)) for angle in ANGLES]
peaks = [maximum(abs, voltage(trace, "CAP")) for trace in traces]
write_series_csv(joinpath(output_dir, "capacitor_closing_angle_sweep.csv"),
    "closing_angle_deg", collect(Float64, ANGLES), ["peak_voltage_pu" => peaks])
chosen = findall(in((0, 90)), ANGLES)
window = 901:2:4001
write_series_csv(joinpath(output_dir, "capacitor_closing_angle_waveforms.csv"),
    "time_s", first(traces).time_s[window],
    ["closing_at_$(ANGLES[i])_deg_v_pu" => voltage(traces[i], "CAP")[window] for i in chosen])
write_waveform_svg(joinpath(output_dir, "capacitor_closing_angle_sweep.svg"),
    collect(Float64, ANGLES), ["peak_voltage_pu" => peaks];
    title = "Capacitor overvoltage and closing angle",
    x_label = "closing angle (degrees)", y_label = "peak voltage (pu)")
write_key_value_summary(joinpath(output_dir, "summary.md"), "Capacitor Closing Angle", (
    simulations = length(ANGLES),
    lowest_peak_pu = minimum(peaks),
    lowest_peak_angle_deg = ANGLES[argmin(peaks)],
    highest_peak_pu = maximum(peaks),
    highest_peak_angle_deg = ANGLES[argmax(peaks)],
))
@printf("Peak range (pu): %.4f to %.4f\n", extrema(peaks)...)
