module CaseLibrary
using TOML
using AIMORA

const cases = joinpath(@__DIR__, "..", "AIMORACases")
const output = joinpath(@__DIR__, "src", "generated")
const revision = get(ENV, "GITHUB_SHA", "main")
const repo = "https://github.com/AIMORA-dev/AIMORAResources"
const entries = TOML.parsefile(joinpath(cases, "examples", "catalog.toml"))["case"]
const ids = Dict(c["id"] => c for c in entries)
# The table comes from the pinned public run. A new case starts untested.
const audit = read(joinpath(@__DIR__, "src", "public-case-run.md"), String)
const outcomes = Dict(m.captures[1] => m.captures[2] for m in eachmatch(
    r"(?m)^\| \[`([a-z0-9_]+)`\]\([^\n]+?\) \| (Completed|Needs review) \|", audit))
@assert length(outcomes) == 14 "The pinned execution record must contain exactly 14 distinct cases"
for m in eachmatch(r"(?m)^\| `(emt_[a-z0-9_]+)` \|", audit)
    id = m.captures[1]
    @assert outcomes[id] == "Needs review"
    outcomes[id] = "Completed"
end
@assert count(==("Needs review"), values(outcomes)) == 2
function execution(c)
    c["requires_solver"] && return "Licensed"
    result = get(outcomes, c["id"], "Untested")
    return result == "Completed" ? "Public run passed" : result == "Needs review" ? "Script unavailable" : result
end
const groups = Dict("emt"=>"Electromagnetic transients", "core"=>"Study setup",
    "line_constants"=>"Overhead line constants", "cable_constants"=>"Cable constants",
    "line_parameters"=>"Line parameters", "line_fitting"=>"Line fitting",
    "transformer_parameters"=>"Transformer parameters", "protection"=>"Protection")
const tutorials = Dict("emt_rlc_energization"=>"capacitor-peak", "emt_line_models"=>"wave-arrival",
    "emt_switching_transient"=>"tie-switch", "emt_balanced_three_phase_sine"=>"line-voltage",
    "cable_constants_three_phase_single_layer"=>"cable-scan",
    "classic_case0007_capacitor_bank_recovery_voltage"=>"breaker-voltage",
    "emt_lightning_along_towers"=>"tower-surge",
    "emt_line_reclosing_overvoltage"=>"line-reclosing",
    "emt_capacitor_closing_angle"=>"closing-angle",
    "emt_capacitor_bank_inrush"=>"bank-inrush",
    "emt_switch_detailed_three_phase_vsc"=>"converter-fault")
# Cases shown first, with a plain title and the question each one answers.
const selected = Dict(
    "classic_case0007_capacitor_bank_recovery_voltage"=>("Capacitor bank switching",
        "Which breaker pole sees the highest voltage after a capacitor bank is disconnected?"),
    "emt_line_reclosing_overvoltage"=>("Reclosing a charged line",
        "How high does the far-end voltage rise when a breaker recloses onto trapped charge?"),
    "emt_capacitor_closing_angle"=>("Choosing a capacitor closing angle",
        "Which closing instant gives the lowest capacitor voltage, and which gives the highest?"),
    "emt_capacitor_bank_inrush"=>("Back-to-back capacitor bank inrush",
        "How much does a larger reactor reduce the current into the second bank?"),
    "emt_lightning_along_towers"=>("Lightning along a 230 kV line",
        "How much voltage reaches the insulation at the struck tower and at the next four?"),
    "emt_switch_detailed_three_phase_vsc"=>("Three-phase converter during a grid fault",
        "How do the phase currents respond when the grid voltage collapses and the converter restarts?"),
    "emt_rlc_energization"=>("Capacitor energization",
        "How far does the capacitor voltage overshoot after a switch closes?"),
    "emt_inverter"=>("Grid-following inverter",
        "How do active and reactive power follow a change in the command?"),
    "transformer_parameters_two_winding_short_circuit"=>("Two-winding transformer test",
        "What impedance and branch values follow from a short-circuit test?"),
    "transformer_parameters_saturable_two_winding"=>("Saturable transformer parameters",
        "How do winding and magnetizing data become a transformer model?"),
    "cable_constants_three_phase_single_layer"=>("Underground cable impedance",
        "How does the impedance of three buried cables change from 60 to 600 Hz?"))
# These plots chart matrix entries or flat values, so they do not help a reader.
const without_plot = Set(["transformer_parameters_two_winding_short_circuit",
    "transformer_parameters_saturable_two_winding", "emt_parsed_deck_trace", "emt_multi_case_sequence"])
@assert all(id -> haskey(ids,id), union(keys(selected),without_plot))
# The performance fixture solves its own matrix and plots preset timings.
const published = filter(c -> c["id"] != "emt_performance_execution_modes", entries)
escape(s) = replace(string(s), "&"=>"&amp;", "<"=>"&lt;", ">"=>"&gt;", "\""=>"&quot;")
link(url,label) = "<a href=\"$(escape(url))\">$(escape(label))</a>"
function topic(c)
    s = c["id"]
    for (pattern, label) in [
        (r"measurement", "Measurement"),
        (r"transformer|bctran", "Transformers"),
        (r"machine|motor|synchronous", "Rotating machines"),
        (r"cable|line_|_line|circuit_.*kv|tower|_\d+kv|mixed_route|reclosing", "Lines and cables"),
        (r"inverter|converter|vsc|semiconductor|bridge|commutation|pwm|battery", "Power electronics"),
        (r"switch|restrike|capacitor|fault|protection|surge|lightning", "Switching and protection"),
        (r"snapshot|restart|checkpoint|realtime|performance|multirate|sequence|variable_step|initialization", "Simulation settings")]
        occursin(pattern,s) && return label
    end
    "Circuits and sources"
end
function title(c)
    haskey(selected,c["id"]) && return first(selected[c["id"]])
    readme = joinpath(cases,dirname(c["entrypoint"]),"README.md")
    replace(strip(readline(readme)), r"^#+\s*"=>"", "`"=>"")
end
function select_box(io, key, label, options)
    println(io, """<label>$label<select id="case-$key"><option value="">All</option>""")
    for s in options
        println(io, "<option>$(escape(s))</option>")
    end
    println(io, "</select></label>")
end
function render(io)
    @assert length(entries) == length(ids)
    total = length(published)
    passed = count(c -> execution(c) == "Public run passed", published)
    failed = count(c -> execution(c) == "Script unavailable", published)
    licensed = count(c -> execution(c) == "Licensed", published)
    println(io, """# Case library

    The public audit includes one additional independent performance check. Only scripts that use AIMORA appear here.

    Start with **$(length(selected)) selected cases**. Each one answers a clear engineering question. Choose **Technical archive** to browse the other $(total-length(selected)) cases, which are records of individual models and software checks.

    You can view every input and saved result here. Running a case may need a license: **$passed** cases completed across the [public checks](../public-case-run.md), **$licensed** need a licensed solver and **$failed** have a [script that is unavailable](../public-case-run.md#Why-six-cases-stopped) in the public package.

    For 28 additional AIMORA input scripts outside the registry, whose execution was not covered by the public check, see the [phasor collection](https://github.com/AIMORA-dev/AIMORAResources/tree/main/AIMORACases/examples/phasor). For step-by-step lessons, open [Guided examples](../example-catalog.md). For study status, see [What you can run](availability.md).

    ```@raw html
    <section id="case-browser" aria-label="Engineering case library">
    <div class="case-tools" hidden>
    <label class="case-search">Find a case<input type="search" id="case-search" placeholder="Search equipment, event or case ID"></label>""")
    select_box(io,"collection","Show",["Selected cases","Technical archive"])
    select_box(io,"topic","Topic",sort(unique(topic.(published))))
    select_box(io,"group","Study group",sort(unique(groups[c["study"]] for c in published)))
    select_box(io,"access","Execution",sort(unique(execution.(published))))
    select_box(io,"files","Saved results",["Available","No files"])
    println(io, """<button type="button" id="case-clear">Clear filters</button></div>
    <p role="status" id="case-count">$total cases</p>""")
    for c in sort(published;by=c->(!haskey(selected,c["id"]),lowercase(title(c))))
        id = c["id"]
        @assert occursin(r"^[A-Za-z0-9_-]+$",id)
        folder = dirname(c["entrypoint"])
        dir = joinpath(cases, folder)
        files = isdir(joinpath(dir,"outputs")) ? readdir(joinpath(dir,"outputs")) : String[]
        saved = isempty(files) ? "No files" : "Available"
        access = execution(c)
        group = groups[c["study"]]
        collection = haskey(selected,id) ? "Selected cases" : "Technical archive"
        about = haskey(selected,id) ? last(selected[id]) : c["description"]
        base = "$repo/tree/$revision/AIMORACases/$folder"
        blob = "$repo/blob/$revision/AIMORACases"
        refs = [link("$blob/$folder/README.md","Instructions"),link("$blob/$(c["entrypoint"])","Run script")]
        if c["path"] != c["entrypoint"]
            push!(refs, link("$blob/$(c["path"])","Input file"))
        end
        isempty(files) || push!(refs,link("$base/outputs","Results"))
        "summary.md" in files && push!(refs,link("$blob/$folder/outputs/summary.md","Summary"))
        plot = findfirst(f -> endswith(f,".svg"),files)
        if haskey(tutorials,id)
            target = get(ENV,"CI","false") == "true" ? "../$(tutorials[id])/" : "$(tutorials[id]).html"
            push!(refs, link(target,"Guided example"))
        end
        println(io,"""<details class="case-item" id="$id" data-collection="$collection" data-group="$group" data-topic="$(topic(c))" data-access="$access" data-files="$saved">
        <summary><span>$(escape(title(c)))</span><small>$access</small></summary>
        <div class="case-body"><p>$(escape(about))</p>
        <p>$(topic(c)) · $group · $(escape(replace(c["result_kind"], "_"=>" ")))</p>
        <p>$(join(refs," · "))</p><code>$id</code>""")
        if haskey(tutorials,id)
            # The lesson plot names its quantities and units.
            src = (get(ENV,"CI","false") == "true" ? "../" : "")*"$(tutorials[id]).svg"
            println(io,"""<a href="$src"><img loading="lazy" decoding="async" src="$src" alt="$(escape(title(c)))"></a>""")
        elseif plot !== nothing && !(id in without_plot)
            src = "https://raw.githubusercontent.com/AIMORA-dev/AIMORAResources/$revision/AIMORACases/$folder/outputs/$(files[plot])"
            println(io,"""<a href="$(escape(src))"><img loading="lazy" decoding="async" src="$(escape(src))" alt="Open $(escape(files[plot]))"></a>""")
        end
        println(io,"</div></details>")
    end
    println(io, """</section>
    ```

    ## What the labels mean

    “Public run passed” means a script produced files on the tested revision. “Script unavailable” means required runtime modules are absent in the public package. See the [affected cases](../public-case-run.md#Why-six-cases-stopped). The recorded data can still be viewed. “Licensed” applies to running the case. Its published inputs and results remain viewable. See the [full case index](case-catalog.md) for identifiers and execution details.""")
end

function availability(io)
    status = Dict(string(s.id)=>string(s.status) for s in AIMORA.StudyCatalog.available_studies())
    println(io, """# What you can run

    | | What you get |
    | :--- | :--- |
    | **Free** | Build models, prepare data, read every saved result and [calculate transformer parameters](../getting-started.md#Calculate-transformer-parameters). |
    | **With a license** | Simulate networks: switching, lightning, faults, machines and converters. [How to get a license](../getting-started.md#Apply-for-a-license). |
    | **Planned** | Power flow, short circuit, protection coordination and other studies. You can read the methods now. |

    ## Cases you can try

    You can open every saved result below without a license.

    | Calculation | Input files | To run it | Saved result |
    | :--- | :--- | :--- | :--- |""")
    for (id, name, result) in [
        ("emt_rlc_energization", "Series RLC network","Capacitor voltage"),
        ("emt_transformer_magnetic_equivalent", "Transformer magnetic circuit","Terminal response"),
        ("transformer_parameters_two_winding_short_circuit", "Two-winding test","Winding matrices"),
        ("cable_constants_three_phase_single_layer", "Buried cables","Modal impedance"),
        ("classic_case0007_capacitor_bank_recovery_voltage","Bank switching","Pole voltages"),
        ("emt_inverter","Average-value converter","Active and reactive power"),
        ("emt_generic_protection_products","Protection logic","Relay operation")]
        c = ids[id]
        folder = dirname(c["entrypoint"])
        url = "$repo/tree/$revision/AIMORACases/$folder"
        req = execution(c)
        if req == "Script unavailable"
            req = "[Script unavailable](../public-case-run.md#Why-six-cases-stopped)"
            id == "emt_line_models" && (req *= " · [Read saved samples](wave-arrival.md)")
        end
        data = isdir(joinpath(cases,folder,"outputs")) ? "[$result]($url/outputs)" : result
        label = get(Dict("Public run passed"=>"Runs free", "Licensed"=>"Needs license"), req, req)
        println(io,"| $name | [Case]($url) | $label | $data |")
    end
    println(io,"""

    The [case library](case-library.md) lists registered cases that use AIMORA.

    ## Equipment calculations

    | Calculation | Access | Output |
    | --- | --- | --- |
    | `line_constants` | Licensed runtime | Overhead line impedance and capacitance |
    | `cable_constants` | Licensed runtime | Cable model and frequency scan |
    | `transformer_parameters` | Public package | Winding parameters and generated branches |

    These requirements apply to the registered standalone cases. Running a transient network with the resulting equipment requires the licensed runtime.

    ## Main studies

    | Study | Status | Read more |
    | --- | --- | --- |""")
    for (id,name,page) in [("emt","Electromagnetic transients","prepare-study"),
        ("line_constants","Overhead line constants","wideband-line-parameters"),
        ("cable_constants","Cable constants","wideband-line-parameters"),
        ("transformer_parameters","Transformer parameters","transformer-reactor-hierarchy"),
        ("power_flow","Balanced power flow","balanced-power-flow"),
        ("dc_power_flow","DC power flow","dc-power-flow"),
        ("short_circuit","Short circuit","short-circuit-iec"),
        ("protection","Protection coordination","protection-coordination")]
        println(io,"| $name | $(status[id] == "implemented" ? "Available" : "Planned") | [Method](../$page.md) |")
    end
    println(io,"""

    Planned studies cannot run yet, even with a license. Relay logic inside a transient study is available and is separate from the planned coordination study.

    [Full study index](study-catalog.md) · [Solver settings](../solver-reference.md) · [Engineering records](../benchmark-guide.md)""")
end
open(render,joinpath(output,"case-library.md"),"w")
open(availability,joinpath(output,"availability.md"),"w")
end
