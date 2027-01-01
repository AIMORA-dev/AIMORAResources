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
    text = read(joinpath(@__DIR__, "capacitor_bank_inrush.deck"), String)
    for (old, new) in replacements
        count(old, text) >= 1 || error("input card not found: $old")
        text = replace(text, old => new)
    end
    mktempdir() do directory
        path = joinpath(directory, "capacitor_bank_inrush.deck")
        write(path, text)
        parsed = parse_example_deck(path)
        assert_deck_valid!(parsed)
        return run_deck_emt(parsed; time_horizon = :deck, kwargs...)
    end
end

voltage(trace, node) =
    vec(trace.voltage_pu[findfirst(==(node), String.(trace.node_names)), :])

const REACTORS_UH = (25, 100, 250, 500)
const REACTOR_CARD = "  STP1 ACAP1 A                    .025"

output_dir = artifact_directory(ARGS, joinpath(@__DIR__, "outputs"))
reactor(value) = REACTOR_CARD => "  STP1 ACAP1 A" * " "^18 * lpad(@sprintf("%.3f", value / 1000), 6)
traces = [run_variant(reactor(value); initial_voltage_source = :zero) for value in REACTORS_UH]
# The second bank closes at 17.2 ms. Switches 4 to 6 carry its current.
inrush(trace) = [vec(trace.output_pu[findfirst(==("switch_current_switch_fixed_$i"),
    String.(trace.output_channel_names)), :]) for i in 4:6]
peaks = [maximum(maximum(abs, phase) for phase in inrush(trace)) for trace in traces]
write_series_csv(joinpath(output_dir, "capacitor_bank_inrush_sweep.csv"), "reactor_uh",
    collect(Float64, REACTORS_UH), ["peak_inrush_a_per_v" => peaks])
window = 1701:2201
series = ["reactor_$(value)_uh_phase_b_a_per_v" => inrush(trace)[2][window]
    for (value, trace) in zip(REACTORS_UH, traces)]
write_series_csv(joinpath(output_dir, "capacitor_bank_inrush_timeseries.csv"), "time_s",
    first(traces).time_s[window], series)
write_waveform_svg(joinpath(output_dir, "capacitor_bank_inrush_waveforms.svg"),
    1000 .* first(traces).time_s[window], series; title = "Inrush into the second bank",
    x_label = "time (ms)", y_label = "current (A per V)")
write_key_value_summary(joinpath(output_dir, "summary.md"), "Capacitor Bank Inrush", (
    reactor_uh = REACTORS_UH,
    peak_inrush_a_per_v = Tuple(round.(peaks; digits = 4)),
    current_base = "amperes for each volt of peak phase voltage",
))
@printf("Peak inrush (A per V): %s\n", join(round.(peaks; digits = 4), ", "))
