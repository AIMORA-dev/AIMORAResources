module WorkedExamples
using Printf
const outdir = joinpath(@__DIR__, "src", "generated")
const cases = joinpath(@__DIR__, "..", "AIMORACases", "examples")
const revision = "4766707ab48922eddb8986ffc84abcfd66bdfab6"
const colors = ["#006e74", "#b54917", "#4955ac"]

function chart(file, x, series, labels, xlabel, ylabel, ticks, title)
    left, right = extrema(x)
    X(t) = round(86 + 684*(t-left)/(right-left), digits=2)
    Y(v) = round(310 - 224*(v-first(ticks))/(last(ticks)-first(ticks)), digits=2)
    open(file, "w") do io
        println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 800 382" width="800" height="382">
        <title>$title</title><rect width="800" height="382" fill="#fff"/>
        <g fill="#203849" font-family="Arial, sans-serif" font-size="17">
        <text x="86" y="60" font-weight="bold">$ylabel</text>
        <text x="428" y="370" text-anchor="middle">$xlabel</text>""")
        for t in range(left, right, length=6)
            value = @sprintf("%.4g",t)
            println(io, """<path stroke="#dce5eb" d="M$(X(t)) 86V310"/><text x="$(X(t))" y="338" text-anchor="middle">$value</text>""")
        end
        for v in ticks
            value = @sprintf("%.4g", v)
            println(io, """<path stroke="#dce5eb" d="M86 $(Y(v))H770"/><text x="73" y="$(Y(v)+6)" text-anchor="end">$value</text>""")
        end
        println(io, """<path stroke="#5f7586" d="M86 86V310H770" fill="none"/>""")
        for (i,s) in enumerate(series)
            color = colors[i]
            key = 86 + (i-1)*222
            data = join(("$(X(t)),$(Y(v))" for (t,v) in zip(x,s)), " ")
            @assert all(v -> first(ticks)-1e-8 <= v <= last(ticks)+1e-8, s)
            println(io, """<path stroke="$color" stroke-width="3" d="M$key 24h28"/><text x="$(key+36)" y="30">$(labels[i])</text>
            <polyline stroke="$color" stroke-width="2.8" stroke-linejoin="round" fill="none" points="$data"/>""")
            if length(x) <= 10
                for (t,v) in zip(x,s)
                    println(io, """<circle cx="$(X(t))" cy="$(Y(v))" r="5" fill="$color" stroke="white"/>""")
                end
            end
        end
        println(io, "</g></svg>")
    end
end

function example(id, title, lead, folder, csv, model, task, operation, expected, interpretation, explore, xscale, columns, labels, xlabel, ylabel, ticks, related)
    path = "$folder/outputs/$csv"
    root = "https://github.com/AIMORA-dev/AIMORAResources/tree/$revision/AIMORACases/examples"
    source = "https://raw.githubusercontent.com/AIMORA-dev/AIMORAResources/$revision/AIMORACases/examples/$path"
    localfile = joinpath(cases, path)
    cp(localfile, joinpath(outdir, csv), force=true)
    # The downloadable script and the page share the same executable lines.
    setup = """using Downloads
    file = joinpath(@__DIR__, "$csv")
    if !isfile(file)
        Downloads.download("$source", file)
    end
    lines = readlines(file)
    headers = split(first(lines), ',')
    rows = [parse.(Float64, split(line, ',')) for line in lines[2:end]]
    channel(name) = [row[only(findall(==(name), headers))] for row in rows]"""
    script = joinpath(outdir, "$id.jl")
    write(script, setup * "\nanswer = begin\n" * operation * "\nend\nprintln(answer)\nanswer\n")
    sandbox = Module(gensym(:Lesson), true, true)
    result = Base.include(sandbox, script)
    @assert result == expected "Unexpected output for $id: $result"
    values = Base.invokelatest
    x = [r[1]*xscale for r in sandbox.rows]
    series = [values(sandbox.channel, name) for name in columns]
    chart(joinpath(outdir, "$id.svg"), x, series, labels, xlabel, ylabel, ticks, title)
    open(joinpath(outdir, "$id.md"), "w") do io
        println(io, """
        # $title

        $lead

        [Download Julia script]($id.jl) · [Download data]($csv) · [Open network case]($root/$folder)

        ## Model

        $model

        ## Read the data

        Save the script in a writable folder and run `julia $id.jl` with Julia 1.10 or later. It reads a saved AIMORA result and downloads the CSV on the first run if needed. No production license is needed for this exercise.

        To work interactively, run these two code blocks in order.

        ```julia
        $setup
        ```

        ## $task

        ```julia
        $operation
        ```

        **Output**

        ```text
        $result
        ```

        ![$title]($id.svg)

        $interpretation

        ## Try it

        $explore

        ## See also

        [All examples](../example-catalog.md) · $related · [Read study results](../results-and-reporting.md)
        """)
    end
end

mkpath(outdir)

example(
    "capacitor-peak",
    "Find the peak capacitor voltage",
    "Find the highest voltage across a capacitor after a switch connects a source to a series RLC circuit.",
    "emt/rlc_energization",
    "rlc_energization_timeseries.csv",
    "A 1 per-unit (pu) step energizes a 1.5811 Ω resistor, a 5 mH inductor and a 5 µF capacitor in series. Initially the capacitor is uncharged and the current is zero. The record spans 10 ms in steps of 10 µs.",
    "Find the peak and its time",
    "time_ms = 1000 .* channel(\"time_s\")\nvoltage = channel(\"CAP_v_pu\")\npeak, index = findmax(voltage)\n(peak_pu=round(peak, digits=5), time_ms=time_ms[index])",
    (peak_pu=1.92395, time_ms=0.5),
    "The first peak occurs 0.50 ms after energization. The voltage reaches 1.924 times the applied step. The inductor continues to supply current after the capacitor voltage reaches the source voltage. Resistance dissipates energy, so each successive peak is smaller.",
    "Change `findmax(voltage)` to `findmax(voltage[101:end])` and add 100 to the returned index before looking up the time. This skips the first millisecond. Which peak is now the largest?",
    1000,
    ["CAP_v_pu"],
    ["Capacitor"],
    "Time (ms)",
    "Voltage (pu)",
    0:0.5:2,
    "[Passive branches](../model-reference.md)")

example(
    "wave-arrival",
    "Measure the travel time of a voltage step",
    "Determine when a travelling wave first reaches the receiving end of a transmission line.",
    "emt/line_models",
    "bergeron_line_trace.csv",
    "A step is applied to a line with a matched load. The load resistance equals the characteristic impedance of the line, so the load absorbs the incident wave. Both terminal voltages are recorded every 20 µs.",
    "Locate the first crossing at each end",
    "time_us = 1e6 .* channel(\"time_s\")\nsource = channel(\"source_v_pu\")\nload = channel(\"load_v_pu\")\nstart = findfirst(>(0.5), source)\nstop = findfirst(>(0.5), load)\n(delay_us=round(time_us[stop] - time_us[start], digits=2),)",
    (delay_us=40.0,),
    "The source already exceeds 0.5 pu at the first sample. The load first exceeds it at 40 µs. The markers show recorded samples. The connecting line does not locate the wave front between samples.",
    "Set the two thresholds to 0.9 pu. The first crossings stay at the same sample times because the step spans both thresholds within one recording interval.",
    1000000,
    ["source_v_pu","load_v_pu"],
    ["Sending end","Receiving end"],
    "Time (µs)",
    "Voltage (pu)",
    0:0.25:1,
    "[Line parameters](../wideband-line-parameters.md)")

example(
    "tie-switch",
    "Read bus voltages before and after switching",
    "Follow the change in voltage when a tie switch connects two resistive loads.",
    "emt/switching_transient",
    "switching_transient_timeseries.csv",
    "A source feeds bus 2 through a resistor. Buses 2 and 3 each have a resistor to ground. All three resistances are equal. The tie between the buses receives a close command at 40 µs.",
    "Read the samples around the command",
    "t = 1e6 .* channel(\"time_s\")\nv2 = channel(\"BUS2_v_pu\")\nv3 = channel(\"BUS3_v_pu\")\ni = findfirst(>(40.0), t)\n(time_us=round(t[i]), bus2=round(v2[i], digits=4), bus3=round(v3[i], digits=4))",
    (time_us=60.0, bus2=0.3333, bus3=0.3333),
    "With the tie open, bus 2 is at 0.5 pu and bus 3 is at zero after startup. Closing the tie places the shunt resistors in parallel. Their equivalent resistance is half the series resistance, giving one third of the source voltage at both buses. The final two traces overlap.",
    "Read `v2[i-1]` and `v3[i-1]`. The sample at 40 µs still records the earlier voltages. The first recorded change is one sample later.",
    1000000,
    ["BUS2_v_pu","BUS3_v_pu"],
    ["Bus 2","Bus 3"],
    "Time (µs)",
    "Voltage (pu)",
    0:0.1:0.5,
    "[Breaker operation](../emt-protection-breaker.md)")

example(
    "line-voltage",
    "Calculate line-to-line voltage",
    "Use two phase voltages to calculate the voltage between phases A and B.",
    "emt/balanced_three_phase_sine",
    "balanced_three_phase.csv",
    "The three phases are sinusoidal and separated by 120°. Each has a peak magnitude of 1 pu on the same voltage base. The 20 ms record covers one 50 Hz cycle.",
    "Subtract the phase voltages",
    "va = channel(\"phase_a_v_pu\")\nvb = channel(\"phase_b_v_pu\")\nvab = va .- vb\n(phase_peak=round(maximum(va), digits=3), line_peak=round(maximum(vab), digits=3))",
    (phase_peak=1.0, line_peak=1.732),
    "The peak line voltage is about √3 times the phase peak. The ratio applies because both quantities use the same base. Using separate nominal bases for phase and line voltages would change the per-unit values.",
    "Reverse the subtraction. The polarity changes, but the peak magnitude over one cycle stays the same.",
    1000,
    ["phase_a_v_pu","phase_b_v_pu","v_ab_pu"],
    ["Phase A","Phase B","A minus B"],
    "Time (ms)",
    "Voltage (pu)",
    -2:1:2,
    "[Measurement channels](../emt-measurement-chains.md)")

example(
    "cable-scan",
    "Read a cable impedance scan",
    "Find the characteristic impedance of the first propagation mode at the lowest and highest frequencies in a cable scan.",
    "cable_constants/three_phase_single_layer",
    "cable_frequency_scan.csv",
    "Three buried single-core cables have metallic sheaths and a single insulation layer. The scan covers four frequencies from 60 to 600 Hz. Each row describes the same propagation mode.",
    "Read the first and last frequencies",
    "frequency = channel(\"frequency_hz\")\nz = channel(\"mode1_zc_magnitude_ohm\")\n(low_ohm=round(first(z), digits=2), high_ohm=round(last(z), digits=2))",
    (low_ohm=47.61, high_ohm=44.76),
    "The impedance magnitude falls from 47.61 Ω at 60 Hz to 44.76 Ω at 600 Hz. These are modal characteristic impedances. The input impedance of a finite cable also depends on length and termination.",
    "Read `frequency[3]` and `z[3]` to inspect the point near 278.5 Hz. The spacing between successive frequencies increases.",
    1,
    ["mode1_zc_magnitude_ohm"],
    ["Mode 1"],
    "Frequency (Hz)",
    "Impedance magnitude (Ω)",
    44:1:48,
    "[Cable geometry and units](../wideband-line-parameters.md)")

example(
    "breaker-voltage",
    "Find the recovery voltage across a breaker",
    "Determine which breaker pole experiences the largest voltage after a capacitor bank is disconnected.",
    "classic_emtp/case0007_capacitor_bank_recovery_voltage",
    "classic_case0007_capacitor_bank_recovery_voltage_timeseries.csv",
    "The three breaker poles receive an opening command at 1 ms. The bank retains charge while the supply continues to oscillate at 60 Hz. The output interval is 50 µs.",
    "Find the largest absolute pole voltage",
    "time_ms = 1000 .* channel(\"time_s\")\npoles = [channel(\"switch_voltage_switch_fixed_\$(i)_pu\") for i in 1:3]\npeaks = [maximum(abs, p) for p in poles]\npeak, pole = findmax(peaks)\nsample = argmax(abs.(poles[pole]))\n(pole=pole, peak_pu=round(peak, digits=5), time_ms=round(time_ms[sample], digits=2))",
    (pole=3, peak_pu=2.51504, time_ms=44.45),
    "Pole 3 corresponds to phase C. Its largest recorded magnitude is 2.51504 pu at 44.45 ms. The voltage across each pole is the bus voltage minus the bank voltage. The opening command alone does not establish when the current stops.",
    "Evaluate `poles[pole][sample]` to recover the signed voltage. Use `peaks` to inspect the maximum magnitude on each phase.",
    1000,
    ["switch_voltage_switch_fixed_1_pu","switch_voltage_switch_fixed_2_pu","switch_voltage_switch_fixed_3_pu"],
    ["Pole A","Pole B","Pole C"],
    "Time (ms)",
    "Voltage (pu)",
    -3:1:3,
    "[Switching events](../emt-protection-breaker.md)")

end
