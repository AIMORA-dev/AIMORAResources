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
function execution(c)
    c["requires_solver"] && return "Licensed"
    result = get(outcomes, c["id"], "Untested")
    return result == "Completed" ? "Public run passed" : result == "Needs review" ? "Import failed" : result
end
const groups = Dict("emt"=>"Electromagnetic transients", "core"=>"Study setup",
    "line_constants"=>"Overhead line constants", "cable_constants"=>"Cable constants",
    "line_parameters"=>"Line parameters", "line_fitting"=>"Line fitting",
    "transformer_parameters"=>"Transformer parameters", "protection"=>"Protection")
const tutorials = Dict("emt_rlc_energization"=>"capacitor-peak", "emt_line_models"=>"wave-arrival",
    "emt_switching_transient"=>"tie-switch", "emt_balanced_three_phase_sine"=>"line-voltage",
    "cable_constants_three_phase_single_layer"=>"cable-scan",
    "classic_case0007_capacitor_bank_recovery_voltage"=>"breaker-voltage")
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
    total = length(entries)
    @assert total == length(ids)
    passed = count(c -> execution(c) == "Public run passed", entries)
    failed = count(c -> execution(c) == "Import failed", entries)
    licensed = count(c -> execution(c) == "Licensed", entries)
    println(io, """# Case library

    Browse **$total network and equipment cases** in $(length(unique(c["study"] for c in entries))) study groups. In the [public run](../public-case-run.md), **$passed** cases completed and **$failed** stopped at an import. **$licensed** cases require a licensed solver. Open a case to inspect its inputs and saved files.

    For additional input scripts outside the registry, see the [phasor collection](https://github.com/AIMORA-dev/AIMORAResources/tree/main/AIMORACases/examples/phasor). For step-by-step lessons, open [Guided examples](../example-catalog.md). For study status, see [Calculation availability](availability.md).

    ```@raw html
    <section id="case-browser" aria-label="Engineering case library">
    <div class="case-tools" hidden>
    <label class="case-search">Find a case<input type="search" id="case-search" placeholder="Search equipment, event or case ID"></label>""")
    select_box(io,"topic","Topic",sort(unique(topic.(entries))))
    select_box(io,"group","Study group",sort(unique(groups[c["study"]] for c in entries)))
    select_box(io,"access","Execution",sort(unique(execution.(entries))))
    select_box(io,"files","Saved results",["Available","No files"])
    println(io, """<button type="button" id="case-clear">Clear filters</button></div>
    <p role="status" id="case-count">$total cases</p>""")
    for c in sort(entries;by=c->lowercase(title(c)))
        id = c["id"]
        @assert occursin(r"^[A-Za-z0-9_-]+$",id)
        folder = dirname(c["entrypoint"])
        dir = joinpath(cases, folder)
        files = isdir(joinpath(dir,"outputs")) ? readdir(joinpath(dir,"outputs")) : String[]
        saved = isempty(files) ? "No files" : "Available"
        access = execution(c)
        group = groups[c["study"]]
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
        println(io,"""<details class="case-item" id="$id" data-group="$group" data-topic="$(topic(c))" data-access="$access" data-files="$saved">
        <summary><span>$(escape(title(c)))</span><small>$access</small></summary>
        <div class="case-body"><p>$(escape(c["description"]))</p>
        <p>$(topic(c)) · $group · $(escape(replace(c["result_kind"], "_"=>" ")))</p>
        <p>$(join(refs," · "))</p><code>$id</code>""")
        if plot !== nothing
            src = "https://raw.githubusercontent.com/AIMORA-dev/AIMORAResources/$revision/AIMORACases/$folder/outputs/$(files[plot])"
            println(io,"""<a href="$(escape(src))"><img loading="lazy" decoding="async" src="$(escape(src))" alt="Open $(escape(files[plot]))"></a>""")
        end
        println(io,"</div></details>")
    end
    println(io, """</section>
    ```

    “Public run passed” means a script produced files on the tested revision. “Import failed” means the script stopped before calculation. The recorded data can still be viewed. “Licensed” applies to running the case. Its published inputs and results remain viewable. See the [full case index](case-catalog.md) for identifiers and execution details.""")
end

function availability(io)
    status = Dict(string(s.id)=>string(s.status) for s in AIMORA.StudyCatalog.available_studies())
    println(io, """# Calculation availability

    Use the first table to choose a case. The second table shows the top-level study status reported by this build of the engineering package. A standalone example and a complete network study can have different requirements.

    ## Run an example

    | Calculation | Input and model | Execution | Available result |
    | --- | --- | --- | --- |""")
    for (id, name, result) in [
        ("emt_rlc_energization", "Series RLC network","Capacitor voltage"),
        ("emt_line_models", "Matched transmission line","Wave travel time"),
        ("emt_transformer_magnetic_equivalent", "Transformer magnetic circuit","Terminal response"),
        ("transformer_parameters_two_winding_short_circuit", "Two-winding test","Winding matrices"),
        ("cable_constants_three_phase_single_layer", "Buried cables","Modal impedance"),
        ("coupled_line_runtime_cable","Cable transient","Terminal waveforms"),
        ("classic_case0007_capacitor_bank_recovery_voltage","Bank switching","Pole voltages"),
        ("emt_inverter","Average-value converter","Active and reactive power"),
        ("emt_generic_protection_products","Protection logic","Relay operation")]
        c = ids[id]
        folder = dirname(c["entrypoint"])
        url = "$repo/tree/$revision/AIMORACases/$folder"
        req = execution(c)
        data = isdir(joinpath(cases,folder,"outputs")) ? "[$result]($url/outputs)" : result
        println(io,"| $name | [Case]($url) | $req | $data |")
    end
    println(io,"""

    The [analytical RLC exercise](rlc-step.md) runs independently of the network case above. The [case library](case-library.md) lists all registered examples.

    ## Equipment calculations

    | Calculation | Access | Output |
    | --- | --- | --- |
    | `line_constants` | Licensed runtime | Overhead line impedance and capacitance |
    | `cable_constants` | Licensed runtime | Cable model and frequency scan |
    | `transformer_parameters` | Public package | Winding parameters and generated branches |

    These requirements apply to the registered standalone cases. Running a transient network with the resulting equipment requires the licensed runtime.

    ## Study status

    | Study | Package status | Public material |
    | --- | --- | --- |""")
    for (id,name,page) in [("emt","Electromagnetic transients","getting-started"),
        ("line_constants","Overhead line constants","wideband-line-parameters"),
        ("cable_constants","Cable constants","wideband-line-parameters"),
        ("transformer_parameters","Transformer parameters","transformer-reactor-hierarchy"),
        ("power_flow","Balanced power flow","balanced-power-flow"),
        ("dc_power_flow","DC power flow","dc-power-flow"),
        ("short_circuit","Short circuit","short-circuit-iec"),
        ("protection","Protection coordination","protection-coordination")]
        println(io,"| $name | $(status[id]) | [Method](../$page.md) |")
    end
    println(io,"""

    A planned study has no top-level execution path in this catalog. For example, relay logic within an EMT case is separate from a standalone coordination study.

    [Full study index](study-catalog.md) · [Solver settings](../solver-reference.md) · [Engineering records](../benchmark-guide.md)""")
end
open(render,joinpath(output,"case-library.md"),"w")
open(availability,joinpath(output,"availability.md"),"w")
end
