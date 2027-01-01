module WorkedExamples
const outdir = joinpath(@__DIR__, "src", "generated")
const cases = joinpath(@__DIR__, "..", "AIMORACases", "examples")
const revision = "4766707ab48922eddb8986ffc84abcfd66bdfab6"
const plot_helper = read(joinpath(@__DIR__, "lesson_plot.jl"), String)

function example(id, title, lead, folder, csv, model, task, operation, expected, interpretation, explore, xscale, columns, labels, xlabel, ylabel, ticks, related; rows_used="rows", figure="", archived=true)
    path = "$folder/outputs/$csv"
    # New cases are not in the archived revision. Their data is served beside the lesson.
    root = "https://github.com/AIMORA-dev/AIMORAResources/tree/$(archived ? revision : "main")/AIMORACases/examples"
    source = archived ? "https://raw.githubusercontent.com/AIMORA-dev/AIMORAResources/$revision/AIMORACases/examples/$path" :
        "https://aimora-dev.github.io/AIMORAResources/generated/$csv"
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
    plot = """
    # Save the waveform next to the script.
    shown = $rows_used
    x = [r[1] * $xscale for r in shown]
    series = [[r[only(findall(==(name), headers))] for r in shown] for name in $(repr(columns))]
    chart(joinpath(@__DIR__, "$id.svg"), x, series, $(repr(labels)),
          "$xlabel", "$ylabel", $(repr(collect(ticks))), "$title")
    println(answer)
    answer
    """
    write(script, setup * "\nanswer = begin\n" * operation * "\nend\n" * plot_helper * "\n" * plot)
    sandbox = Module(gensym(:Lesson), true, true)
    result = Base.include(sandbox, script)
    @assert result == expected "Unexpected output for $id: $result"
    open(joinpath(outdir, "$id.md"), "w") do io
        println(io, """
        # $title

        $lead

        **Data source** · Recorded AIMORA results. This script reads the saved samples and does not rerun the network. [Execution details](../public-case-run.md)

        [Download Julia script]($id.jl) · [Download data]($csv) · [Open network case]($root/$folder)

        ## Model

        $figure$model

        ## Open the example

        Save the script in a writable folder and run `julia $id.jl` with Julia 1.10 or later. The script downloads the data if needed, prints the answer and saves `$id.svg` beside the script. Open that file in a browser to view the plot.

        If you prefer the Julia prompt, expand the setup code and run it once before the calculation below.

        ```@raw html
        <details class="lesson-setup"><summary>Show data setup code</summary>
        ```

        ```julia
        $setup
        ```

        ```@raw html
        </details>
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
write(joinpath(outdir, "tower-circuit.svg"), """
<svg xmlns="http://www.w3.org/2000/svg" width="800" height="330" viewBox="0 0 800 330">
<title>Lightning strikes the top of tower 1. The gap is between the ground wire attachment and the outside phase conductor.</title>
<rect width="800" height="330" fill="white"/>
<g fill="none" stroke="#113449" stroke-width="3">
<path d="M150 285L195 75L240 285M166 210h58M180 145h30M110 145h170"/>
<path d="M560 285L605 75L650 285M576 210h58M590 145h30M520 145h170"/>
<path d="M195 75H605M605 75H745M130 285h130M540 285h130"/>
<path stroke="#4955ac" d="M110 185H745"/>
<path stroke="#b54917" stroke-width="4" d="M207 12l-16 27h13l-9 32"/>
<path stroke="#006e74" stroke-width="3" stroke-dasharray="6 5" d="M110 147V183"/>
</g>
<g font-family="Arial,sans-serif" font-size="18" fill="#113449">
<text x="222" y="35" fill="#b54917">Lightning current</text><text x="330" y="64">Ground wire</text>
<text x="330" y="210" fill="#4955ac">Outside phase conductor</text><text x="40" y="173" fill="#006e74">Gap</text>
<text x="195" y="315" text-anchor="middle">Tower 1 · 50 Ω footing</text><text x="605" y="315" text-anchor="middle">Tower 2 · 0.2 mile away</text>
</g></svg>
""")
example(
    "tower-surge",
    "Follow lightning along a 230 kV line",
    "Lightning strikes the first tower of a 230 kV line. How much voltage does the insulation see there, and are the next towers at risk?",
    "emt/lightning_along_towers",
    "lightning_along_towers_timeseries.csv",
    "Five towers stand 0.2 mile apart. The footing resistance is 50 Ω at tower 1 and 25 Ω at the others. The lightning current rises to its peak in 1 µs. Its peak is 1 A, so the results are volts per ampere, which equals kV per kA. Each channel is the voltage between the ground wire and the outside phase conductor.",
    "Find the highest voltage at each tower",
    """time_us = 1e6 .* channel("time_s")
    gaps = [channel("tower_\$(k)_gap_kv_per_ka") for k in 1:5]
    peaks = [round(maximum(abs, gap), digits=1) for gap in gaps]
    (kV_per_kA=peaks, tower1_time_us=round(time_us[argmax(abs.(gaps[1]))], digits=2))""",
    (kV_per_kA=[34.5, 10.1, 4.0, 2.1, 1.2], tower1_time_us=1.0),
    """Tower 1 sees **34.5 kV for every 1 kA** of lightning current. Tower 2 sees 10.1, less than a third of that. By tower 5 only 1.2 is left.

    A 30 kA strike would put about 1,040 kV across the insulation at tower 1 and about 300 kV at tower 2. Protecting the struck tower therefore matters most. These numbers leave out flashover and power-frequency voltage.

    ## Check the answer

    The line and towers were also solved with a separate travelling-wave calculation. It gives 34.5, 10.2, 4.0, 2.2 and 1.2 kV per kA.

    You can check the timing by hand. A wave at 186,280 miles per second covers 0.2 mile in 1.07 µs, which is when tower 2 starts to respond in the plot.""",
    "Multiply the results by your own lightning current in kA and compare them with the impulse strength of the insulator string. A flashover study also needs a time-dependent withstand model.",
    1e6,
    ["tower_1_gap_kv_per_ka","tower_2_gap_kv_per_ka","tower_3_gap_kv_per_ka"],
    ["Tower 1","Tower 2","Tower 3"],
    "Time (µs)",
    "Ground wire minus phase (kV per kA)",
    -40:10:10,
    "[Surges and insulation](../surge-insulation-platform.md)";
    archived=false,
    figure="![Lightning strikes tower 1. The gap is between the ground wire and the outside phase conductor.](tower-circuit.svg)\n\n")

example(
    "line-reclosing",
    "Reclose a line that still holds charge",
    "A breaker opens and then recloses 10 ms later. Why can the far end of the line reach three times normal voltage, and how does a closing resistor prevent it?",
    "emt/line_reclosing_overvoltage",
    "line_reclosing_overvoltage_timeseries.csv",
    "A 50 Hz source feeds a 60 km line with an open far end. The surge impedance is 300 Ω, and a wave needs 200 µs to travel the line. When the breaker interrupts at a current zero, the line stays charged at about −1 pu. The breaker recloses at 25 ms, when the source is at +1 pu. Three runs compare an uncharged line, a charged line, and a charged line closed through a 300 Ω resistor. The line has no losses or surge arrester.",
    "Compare the three closings",
    """time_ms = 1000 .* channel("time_s")
    names = ("uncharged_line", "trapped_charge", "closing_resistor")
    peaks = [maximum(abs, channel("\$(name)_far_end_v_pu")) for name in names]
    charged = channel("trapped_charge_far_end_v_pu")
    (uncharged_pu=round(peaks[1], digits=2),
     trapped_charge_pu=round(peaks[2], digits=2),
     with_resistor_pu=round(peaks[3], digits=2),
     peak_time_ms=round(time_ms[argmax(abs.(charged))], digits=1))""",
    (uncharged_pu=2.0, trapped_charge_pu=3.0, with_resistor_pu=1.0, peak_time_ms=25.2),
    """Trapped charge raises the peak from **2.0 pu to 3.0 pu**. The closing resistor brings it down to **1.0 pu**.

    ## Check the answer

    A voltage step doubles when it reaches an open end.

    | Closing | Step entering the line | Far-end voltage |
    | :--- | :--- | :--- |
    | Uncharged line | 0 to 1, a step of 1 pu | 0 + 2 × 1 = 2 pu |
    | Trapped charge | −1 to 1, a step of 2 pu | −1 + 2 × 2 = 3 pu |
    | 300 Ω resistor | Half of 2 pu, because the resistor equals the surge impedance | −1 + 2 × 1 = 1 pu |

    The first wave arrives 200 µs after closing, at 25.2 ms. Real lines have losses, and the breaker rarely closes at the worst instant, so measured peaks are usually lower.""",
    "Find how long the trapped-charge case stays above 2 pu. Evaluate `count(>(2), charged) * (time_ms[2] - time_ms[1])` to get the total time in milliseconds.",
    1000,
    ["trapped_charge_far_end_v_pu","uncharged_line_far_end_v_pu","closing_resistor_far_end_v_pu"],
    ["Trapped charge","Uncharged line","Closing resistor"],
    "Time (ms)",
    "Far-end voltage (pu)",
    -3:1:3,
    "[Breaker operation](../emt-protection-breaker.md)";
    archived=false)

example(
    "closing-angle",
    "Choose when to close a capacitor breaker",
    "The same capacitor can see 1.14 or 1.91 times the source peak. The only difference is when the breaker closes. Which instant is best, and which is worst?",
    "emt/capacitor_closing_angle",
    "capacitor_closing_angle_sweep.csv",
    "A 50 Hz source feeds an uncharged 50 µF capacitor through 0.5 Ω and 5 mH. AIMORA ran the network 21 times and moved the closing instant by 0.5 ms each time. The closing angle is measured from a source voltage zero, so 90° is the voltage peak.",
    "Find the best and worst closing angles",
    """angle = channel("closing_angle_deg")
    peak = channel("peak_voltage_pu")
    (best_pu=round(minimum(peak), digits=2), best_deg=angle[argmin(peak)],
     worst_pu=round(maximum(peak), digits=2), worst_deg=angle[argmax(peak)],
     at_90_deg_pu=round(peak[findfirst(==(90), angle)], digits=2))""",
    (best_pu=1.14, best_deg=0.0, worst_pu=1.91, worst_deg=72.0, at_90_deg_pu=1.86),
    """Closing at a voltage zero limits the peak to **1.14 pu**. The highest peak is **1.91 pu** at **72°**, before the voltage peak.

    Why not 90°? The capacitor voltage needs about half a cycle of its own oscillation to reach its first crest. If the breaker closes slightly early, the source is near its peak when that crest arrives.

    ## Check the answer

    This circuit also has an exact solution: the steady sine wave plus a decaying oscillation. At all 21 angles it agrees with the network runs within 0.006 pu.

    The breaker here is ideal. A real controlled-switching study also includes prestrike and the scatter in closing time.""",
    "Suppose the breaker can be 1 ms early or late around a voltage zero. At 50 Hz, 1 ms is 18°. Read `peak[angle .== 18]` and `peak[angle .== 162]` to see how much of the benefit remains.",
    1,
    ["peak_voltage_pu"],
    ["Highest capacitor voltage"],
    "Closing angle after a voltage zero (degrees)",
    "Peak voltage (pu)",
    1:0.25:2,
    "[Breaker operation](../emt-protection-breaker.md)";
    archived=false)

example(
    "bank-inrush",
    "Size a reactor for back-to-back capacitor banks",
    "One capacitor bank is in service when a second closes beside it. How large is the inrush current, and what does a larger reactor achieve?",
    "emt/capacitor_bank_inrush",
    "capacitor_bank_inrush_timeseries.csv",
    "Two delta banks have 46 µF in each leg and a reactor in each phase. The second bank closes at 17.2 ms. Four runs use reactors of 25, 100, 250 and 500 µH. The source peak is 1 V, so the results are amperes for each volt of peak phase voltage. The network is linear, so you can multiply by your own voltage.",
    "Scale the inrush to a 12.47 kV system",
    """phase_peak_kV = 12.47 * sqrt(2) / sqrt(3)
    reactors = (25, 100, 250, 500)
    inrush(L) = maximum(abs, channel("reactor_\$(L)_uh_phase_b_a_per_v"))
    (reactor_uH=reactors, peak_kA=round.(phase_peak_kV .* inrush.(reactors), digits=1))""",
    (reactor_uH=(25, 100, 250, 500), peak_kA=(12.5, 7.1, 5.0, 3.8)),
    """With 25 µH reactors the second bank draws a peak of **12.5 kA**. Reactors of 500 µH reduce it to **3.8 kA**. The first increase helps most: going from 25 to 100 µH removes 5.4 kA, while going from 250 to 500 µH removes only 1.2 kA.

    The plot shows phase B, which has the highest peak. A larger reactor also slows the oscillation.

    ## Check the answer

    The first bank discharges into the second through two reactors. The usual estimate is `V * sqrt(C / L)`, where `C` is the two equivalent star capacitances in series (69 µF) and `L` is both reactors.

    | Reactor (µH) | Estimate (kA) | AIMORA (kA) |
    | ---: | ---: | ---: |
    | 25 | 12.0 | 12.5 |
    | 100 | 6.0 | 7.1 |
    | 250 | 3.8 | 5.0 |
    | 500 | 2.7 | 3.8 |

    The estimate leaves out current from the source, so it reads too low when the reactors are large. A separate circuit calculation that includes the source agrees with AIMORA within 0.3%.""",
    "Change `12.47` to your own line voltage in kV. Then compare the peak with the inrush rating of your breaker. The bank size also matters: these results apply only to 46 µF in each delta leg.",
    1000,
    ["reactor_25_uh_phase_b_a_per_v","reactor_100_uh_phase_b_a_per_v","reactor_500_uh_phase_b_a_per_v"],
    ["25 µH","100 µH","500 µH"],
    "Time (ms)",
    "Current (A per V)",
    -1.5:0.5:1.5,
    "[Breaker operation](../emt-protection-breaker.md)";
    archived=false)

example(
    "converter-fault",
    "Follow a converter through a grid fault",
    "A 20 kW three-phase converter feeds a 400 V grid. What happens to its current when the grid voltage collapses, and how quickly does it recover?",
    "emt/switch_detailed_three_phase_vsc",
    "three_phase_vsc_waveforms.csv",
    "Six switches connect an 800 V DC supply to the 400 V, 50 Hz grid through a filter. The controller samples the current every 100 µs and switches at 10 kHz. During the 60 ms run the grid voltage sags, one phase then collapses, and the converter stops switching before it restarts. The model is synthetic and does not represent a manufacturer's product.",
    "Compare normal current with the disturbance",
    """time_ms = 1000 .* channel("time_s")
    currents = [channel("phase_\$(p)_current_a") for p in ("a", "b", "c")]
    normal = time_ms .>= 40
    largest = [maximum(abs(i[k]) for i in currents) for k in eachindex(time_ms)]
    blocked = time_ms[channel("blocked") .> 0]
    (normal_peak_A=round(maximum(largest[normal]), digits=1),
     disturbance_peak_A=round(maximum(largest), digits=1),
     at_ms=round(time_ms[argmax(largest)], digits=1),
     blocked_from_ms=round(first(blocked), digits=1),
     blocked_to_ms=round(last(blocked), digits=1))""",
    (normal_peak_A=42.9, disturbance_peak_A=59.6, at_ms=13.2, blocked_from_ms=25.5, blocked_to_ms=28.0),
    """The current reaches **59.6 A**, about 1.4 times its normal peak. The converter stops switching from 25.5 ms to 28.0 ms, and the current falls to zero. It then restarts and returns to normal operation.

    ## Check the answer

    For 20 kW at 400 V, the expected RMS current is `20000 / (sqrt(3) * 400)`, or 28.9 A. Its peak is 40.8 A. The recorded normal peak of 42.9 A is slightly higher because it includes switching ripple.

    The case record reports 19.87 kW delivered during the final cycle and current distortion below 3.6%.""",
    "Change `time_ms .>= 40` to `30 .<= time_ms .< 40`. Is the current already back to normal in the first 10 ms after the restart?",
    1000,
    ["phase_a_current_a","phase_b_current_a","phase_c_current_a"],
    ["Phase A","Phase B","Phase C"],
    "Time (ms)",
    "Current (A)",
    -60:20:60,
    "[Converter systems](../extended-converter-systems.md)")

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
    "time_ms = 1000 .* channel(\"time_s\")\npoles = [channel(\"switch_voltage_switch_fixed_\$(i)_pu\") for i in 1:3]\npeaks = [maximum(abs, p) for p in poles]\n@assert round.(peaks, digits=5) == [1.88091, 1.85059, 2.51504]\n@assert [round(time_ms[argmax(abs.(p))], digits=2) for p in poles] == [50.0, 30.55, 44.45]\npeak, pole = findmax(peaks)\nsample = argmax(abs.(poles[pole]))\n(pole=pole, peak_pu=round(peak, digits=5), time_ms=round(time_ms[sample], digits=2))",
    (pole=3, peak_pu=2.51504, time_ms=44.45),
    """Pole C sees the largest magnitude, 2.51504 pu at 44.45 ms. The bank retains charge as the supply voltage swings. The difference between the two terminal voltages determines the stress on each open pole.

    | Pole | Largest magnitude (pu) | Time (ms) |
    | --- | ---: | ---: |
    | A | 1.88091 | 50.00 |
    | B | 1.85059 | 30.55 |
    | C | 2.51504 | 44.45 |

    Pole C already reaches 2.51503 pu at 11.10 ms. Both this reading and the largest sample round to 2.515 pu. The 50 µs sampling grid falls at different points near successive 60 Hz crests. On pole A, the crests at 16.65 and 33.35 ms also round to the final sample magnitude of 1.881 pu. The opening command alone cannot establish current extinction or a breaker rating.

    ## Check the answer

    The bank is not grounded, so the first pole to interrupt should reach 2.5 pu. The other two poles interrupt together and should reach 1 + √3/2, or 1.87 pu. The recorded peaks of 2.52, 1.88 and 1.85 pu agree within 1%.""",
    "Evaluate `poles[pole][sample]` to recover the signed voltage. Use `peaks` to inspect the maximum magnitude on each phase.",
    1000,
    ["switch_voltage_switch_fixed_1_pu","switch_voltage_switch_fixed_2_pu","switch_voltage_switch_fixed_3_pu"],
    ["Pole A","Pole B","Pole C"],
    "Time (ms)",
    "Voltage (pu)",
    -3:1:3,
    "[Switching events](../emt-protection-breaker.md)")

# A self-contained analytical exercise. It does not use a network backend.
parameters = """R = 10.0         # resistance (ohms)
L = 5e-3         # inductance (H)
C = 5e-6         # capacitance (F)
t = 0:1e-6:3e-3  # time (s)"""
solution = """alpha = R / (2L)
omega0 = 1 / sqrt(L*C)
@assert 0 < alpha < omega0 "Choose a positive resistance below critical damping."
omega = sqrt(omega0^2 - alpha^2)
v = 1 .- exp.(-alpha .* t) .* (cos.(omega .* t) .+
    (alpha / omega) .* sin.(omega .* t))
peak, i = findmax(v)
answer = (peak_V=round(peak, digits=4), time_ms=round(1000*t[i], digits=3))"""
script = joinpath(outdir, "rlc-step.jl")
write(script, parameters, "\n", solution, "\n", plot_helper, """
chart(joinpath(@__DIR__, "rlc-step.svg"), 1000 .* t, [v], ["Capacitor"], "Time (ms)",
      "Voltage (V)", 0:0.5:2, "Capacitor voltage after a 1 V step")
println(answer)
answer
""")
result = Base.include(Module(gensym(:Step), true, true), script)
@assert 1.59 < result.peak_V < 1.62 && 0.50 <= result.time_ms < 0.51
variant = replace(read(script, String), "R = 10.0" => "R = 20.0", "rlc-step.svg" => "rlc-damped.svg")
damped = Base.include_string(Module(gensym(:Damped), true, true), variant, script)
@assert 1 < damped.peak_V < result.peak_V
write(joinpath(outdir,"rlc-circuit.svg"), """
<svg xmlns="http://www.w3.org/2000/svg" width="800" height="210" viewBox="0 0 800 210">
<title>Series resistor, inductor and capacitor connected to a step source</title>
<rect width="800" height="210" fill="white"/>
<g fill="none" stroke="#113449" stroke-width="3">
<path d="M140 85V54H236l8 -12 16 24 16 -24 16 24 16 -24 16 24 8 -12H420
a14 14 0 0 1 28 0 a14 14 0 0 1 28 0 a14 14 0 0 1 28 0 a14 14 0 0 1 28 0 H628V104
M598 104h60 M598 119h60 M628 119V170H140V135"/>
<circle cx="140" cy="110" r="25"/><path d="M126 120h14V100h14"/>
<path stroke="#006e74" d="M628 54h94m-94 116h94m-7 -91h14m-7 -7v14m-7 58h14"/>
</g>
<g font-family="Arial,sans-serif" font-size="20" text-anchor="middle" fill="#113449">
<text x="284" y="27">10 Ω</text><text x="476" y="27">5 mH</text>
<text x="561" y="119">5 µF</text><text x="62" y="116">1 V step</text>
<text x="722" y="118" fill="#006e74">v<tspan baseline-shift="sub" font-size="14">C</tspan></text>
</g></svg>
""")
open(joinpath(outdir,"rlc-step.md"),"w") do io
    println(io, """
    # Simulate a series RLC circuit

    Calculate the capacitor voltage after a 1 V step. Change the resistance to see how it affects the first peak and the decay of the oscillations.

    [Download Julia script](rlc-step.jl) · [Open the waveform](rlc-step.svg)

    ## Circuit

    ![A resistor and inductor in series with a capacitor. The output is the voltage across the capacitor.](rlc-circuit.svg)

    At time zero, the source changes from 0 to 1 V. The initial current and capacitor voltage are zero. This exercise uses the analytical solution for an ideal series circuit. It runs with Julia 1.10 or later and requires no additional packages.

    ## Set the component values

    Save the script in a writable folder and run `julia rlc-step.jl`, or enter the two code blocks in order at the Julia prompt.

    ```julia
    $parameters
    ```

    ## Calculate the voltage

    The resistance determines the decay rate `alpha`. The inductance and capacitance determine the undamped angular frequency `omega0`. Use the damped angular frequency `omega` to calculate the voltage at each time sample.

    ```julia
    $solution
    ```

    **Output**

    ```text
    $result
    ```

    ![Capacitor voltage rises above the applied step and oscillates toward one volt.](rlc-step.svg)

    The capacitor reaches **$(result.peak_V) V** at **$(result.time_ms) ms**. Current through the inductor continues to charge the capacitor after its voltage reaches 1 V. The resistor dissipates energy as the oscillations decay.

    ## Change the resistance

    Set `R = 20.0` and run the script again. Open the updated `rlc-step.svg` in your browser. The first peak is lower and the oscillations decay faster. Save a copy of the original plot before rerunning if you want to keep both.

    ```@raw html
    <details class="lesson-setup"><summary>Show the result for 20 Ω</summary>
    ```

    The first peak is **$(damped.peak_V) V** at **$(damped.time_ms) ms**. Increasing the resistance increases the rate at which the circuit dissipates energy.

    ![Capacitor voltage with a 20 ohm series resistor](rlc-damped.svg)

    ```@raw html
    </details>
    ```

    ## Limits

    This solution applies to an underdamped circuit. Keep the resistance positive and below `2 * sqrt(L/C)`, about 63.25 Ω for these values. The reported peak is the highest sampled value.

    ## See also

    [Read an archived capacitor waveform](capacitor-peak.md) · [Equipment models](../model-reference.md) · [All examples](../example-catalog.md)
    """)
end
end
