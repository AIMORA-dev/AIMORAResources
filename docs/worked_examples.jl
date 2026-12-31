module WorkedExamples
const outdir = joinpath(@__DIR__, "src", "generated")
const cases = joinpath(@__DIR__, "..", "AIMORACases", "examples")
const revision = "4766707ab48922eddb8986ffc84abcfd66bdfab6"
const plot_helper = read(joinpath(@__DIR__, "lesson_plot.jl"), String)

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
    plot = """
    # Save the waveform next to the script.
    x = [r[1] * $xscale for r in rows]
    series = [channel(name) for name in $(repr(columns))]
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

        $model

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
example(
    "tower-surge",
    "Find the voltage across a tower insulator",
    "A lightning impulse strikes the first tower of a 230 kV line. Which two voltages determine the stress across its outside-phase insulation?",
    "classic_emtp/case0012_lightning_tower_surge",
    "classic_case0012_lightning_tower_surge_timeseries.csv",
    "The model represents the tower, ground wire and phase conductors as distributed sections. At tower 1, use the ground-wire attachment (T1-GW) and the phase conductor (T1-PH). The archive contains 589 samples spaced 10.2 ns apart. The voltage unit pu denotes a fraction of the case voltage base.",
    "Subtract the terminals at each sample",
    """time_us = 1e6 .* channel("time_s")
    stress = channel("T1-GW_v_pu") .- channel("T1-PH_v_pu")
    i = argmax(abs.(stress))
    recorded = channel("switch_voltage_switch_fixed_1_pu")
    @assert maximum(abs.(recorded .- stress)) < 1e-8
    (voltage_pu=round(stress[i], digits=5), time_us=round(time_us[i], digits=4))""",
    (voltage_pu=-34.52588, time_us=0.9996),
    "At 0.9996 µs the phase conductor is 34.526 pu above the ground-wire attachment. The negative sign follows from the subtraction order. The plot shows the recorded difference across the gap. Taking the largest voltage to ground on each conductor separately would combine values that may occur at different times.",
    "Reverse the subtraction and check that the peak magnitude and time stay the same. Reverse the recorded channel sign in the assertion too. A flashover assessment would also require the voltage base, insulation characteristics and a time-dependent withstand model.",
    1e6,
    ["switch_voltage_switch_fixed_1_pu"],
    ["Tower 1 gap"],
    "Time (µs)",
    "Ground wire minus phase (pu)",
    -40:10:40,
    "[Surges and insulation](../surge-insulation-platform.md)")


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

    A recorder that stopped after one 60 Hz cycle would miss the largest sample on pole C. Pole A reaches its largest recorded value at the last sample, so extend the recording window before treating its peak as settled. The opening command alone cannot establish current extinction or a breaker rating.""",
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
