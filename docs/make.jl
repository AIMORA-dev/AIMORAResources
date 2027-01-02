using Documenter

const REPOSITORY_ROOT = @__DIR__
const AIMORA_PATH = let
    configured = strip(get(ENV, "AIMORA_DOCS_ENGINE_PATH", ""))
    workspace_candidate = normpath(joinpath(REPOSITORY_ROOT, "..", "..", "AIMORA.jl"))
    if !isempty(configured)
        abspath(configured)
    elseif isfile(joinpath(workspace_candidate, "src", "AIMORA.jl"))
        workspace_candidate
    else
        ""
    end
end

!isempty(AIMORA_PATH) && isfile(joinpath(AIMORA_PATH, "src", "AIMORA.jl")) ||
    error("Place AIMORA.jl beside this checkout or set AIMORA_DOCS_ENGINE_PATH")

pushfirst!(LOAD_PATH, AIMORA_PATH)
using AIMORA


const PAGES = [
    "Home" => "index.md",
    "Get started" => [
        "First steps" => "getting-started.md",
        "AI assistants" => "ai-assistants.md",
        "Review a Studio proposal" => "ai-studio.md",
        "What you can run" => "generated/availability.md",
        "Choose a study" => "professional-manual.md",
        "Prepare a study" => "prepare-study.md",
        "Run and record a study" => "professional-workflow.md",
        "Read your results" => "results-and-reporting.md",
        "Solver and license" => "solver-reference.md",
        "Troubleshooting" => "troubleshooting.md",
    ],
    "Examples" => [
        "All examples" => "example-catalog.md",
        hide("Circuit study links" => "generated/rlc-step.md"),
        "Capacitor bank switching" => "generated/breaker-voltage.md",
        "Reclosing a charged line" => "generated/line-reclosing.md",
        "Choosing a closing angle" => "generated/closing-angle.md",
        "Back-to-back capacitor banks" => "generated/bank-inrush.md",
        "Lightning along a line" => "generated/tower-surge.md",
        "Converter during a grid fault" => "generated/converter-fault.md",
        "Capacitor energization" => "generated/capacitor-peak.md",
        "Search the case library" => "generated/case-library.md",
        # Short exercises keep their addresses but stay out of the menu.
        hide("Wave travel time" => "generated/wave-arrival.md"),
        hide("Bus tie switching" => "generated/tie-switch.md"),
        hide("Line-to-line voltage" => "generated/line-voltage.md"),
        hide("Cable impedance scan" => "generated/cable-scan.md"),
    ],
    "Studies" => [
        "Transients" => [
            "Initial conditions" => "consistent-emt-initialization.md",
            "Nonlinear circuits" => "nonlinear-emt.md",
            "Measurements" => "emt-measurement-chains.md",
            "Protection and breakers" => "emt-protection-breaker.md",
            "Surges and insulation" => "surge-insulation-platform.md",
            "Multirate control" => "general-multirate-emt-tasks.md",
            "Network partitioning" => "local-multirate-partitioned-emt.md",
            "Variable time steps" => "dassl-class-variable-step-emt.md",
            "Save and resume a run" => "portable-emt-snapshots.md",
            "Real-time interfaces" => "realtime-hil-interfaces.md",
            "Execution modes" => "performance-execution.md",
        ],
        "Power electronics" => [
            "Converter systems" => "extended-converter-systems.md",
            "Semiconductors" => "extended-semiconductor-fidelity.md",
            "Bridge topologies" => "generic-bridge-topologies.md",
            "Controls and filters" => "extended-vsc-controls-and-filters.md",
        ],
        "Lines, transformers and machines" => [
            "Line and cable parameters" => "wideband-line-parameters.md",
            "Line fitting and passivity" => "coupled-line-fitting-passivity.md",
            "Frequency-dependent lines" => "coupled-frequency-dependent-line-runtime.md",
            "Transformers and reactors" => "transformer-reactor-hierarchy.md",
            "Rotating machines" => "modern-emt-machine-families.md",
        ],
    ],
    "Planned and methods" => [
        "Power flow and estimation" => [
            "Balanced power flow" => "balanced-power-flow.md",
            "DC power flow" => "dc-power-flow.md",
            "Voltage stability" => "continuation-voltage-stability.md",
            "Time series" => "qsts.md",
            "State estimation" => "state-estimation.md",
            "Dynamic state estimation" => "dynamic-state-estimation.md",
            "Load allocation" => "load-allocation.md",
            "Network reduction" => "network-reduction.md",
            "Parameter identification" => "parameter-identification.md",
        ],
        "Faults and protection" => [
            "AC faults · IEC" => "short-circuit-iec.md",
            "AC faults · ANSI" => "short-circuit-ansi.md",
            "Unbalanced faults" => "short-circuit-unbalanced.md",
            "DC faults" => "short-circuit-dc.md",
            "Fault location" => "fault-location.md",
            "Relay coordination" => "protection-coordination.md",
            "Arc flash screening" => "arc-flash-screening.md",
            "Equipment sizing" => "equipment-sizing-thermal.md",
        ],
        "Dynamics and power quality" => [
            "RMS dynamics" => "rms-dynamics.md",
            "Small-signal stability" => "small-signal-modal.md",
            "Phasor equations" => "phasor-dae-kernel.md",
            "FACTS and HVDC" => "phasor-facts-hvdc.md",
            "Hybrid EMT and phasors" => "hybrid-emt-phasor.md",
            "Frequency response" => "frequency-response-bess.md",
            "Inertia estimation" => "inertia-estimation.md",
            "Harmonic analysis" => "harmonic-analysis.md",
            "Motors and switchgear" => "motor-starting-switchgear-pq.md",
        ],
        "Planning and operation" => [
            "Security and hosting capacity" => "opf-security-hosting.md",
            "Commitment and reconfiguration" => "unit-commitment-feeder-reconfig.md",
            "Grounding and expansion" => "grounding-and-expansion-planning.md",
            "Reliability" => "reliability-probabilistic.md",
            "Renewables and microgrids" => "renewable-microgrid-compliance.md",
            "Resilience and asset health" => "resilience-asset-health-digital-twin.md",
        ],
    ],
    "Reference" => [
        "Glossary" => "glossary.md",
        "Equipment models" => "model-reference.md",
        "Input cards" => "deck-card-reference.md",
        "Network data" => "studies.md",
        "Cases and catalogs" => "cases-and-catalogs.md",
        "Study status" => "study-reference.md",
        "List of studies" => "generated/study-catalog.md",
        "List of cases" => "generated/case-catalog.md",
        "List of models" => "generated/model-index.md",
        "List of input cards" => "generated/deck-card-index.md",
    ],
    "For developers" => [
        "Functions" => "api.md",
        "Study functions" => "study-functions.md",
        "Solver functions" => "solver-functions.md",
        "Native extensions" => "native-extensions.md",
        "Platform architecture" => "architecture-reference.md",
        "Design notes" => "architecture.md",
        "Development" => "development.md",
        "Evaluate results" => "results-and-validation.md",
        "Validation methods" => "validation.md",
        "Engineering records" => "benchmark-guide.md",
        "Public execution record" => "public-case-run.md",
        "Historical benchmarks" => "bpa-ipf-ts-audit-and-benchmarks.md",
        "Source coverage" => "source-coverage.md",
    ],
]

makedocs(
    sitename = "AIMORA",
    modules = [AIMORA],
    repo = Documenter.Remotes.GitHub("AIMORA-dev", "AIMORAResources"),
    remotes = Dict(
        AIMORA_PATH => Documenter.Remotes.GitHub("AIMORA-dev", "AIMORA.jl"),
    ),
    format = Documenter.HTML(
        assets = ["assets/brand.css", "assets/theme.js", "assets/aimora.css", "assets/library.js", "assets/manual.js"],
        collapselevel = 1,
        canonical = "https://aimora-dev.github.io/AIMORAResources/",
        edit_link = "main",
        inventory_version = "0.1.0",
        prettyurls = get(ENV, "CI", "false") == "true",
        size_threshold = 1_000_000,
    ),
    pages = PAGES,
    checkdocs = :none,
    warnonly = [:cross_references, :missing_docs],
)

# The documentation lives under /AIMORAResources/ on the same Pages site.
# A hidden menu entry is a tuple with its page in the third position.
const LESSONS = Set(splitext(entry isa Pair ? last(entry) : entry[3])[1]
    for entry in Dict(PAGES)["Examples"])

function add_site_frame(html, address, page, home)
    section = page == "getting-started" ? "start" : page in LESSONS ? "examples" : "manual"
    current(name) = section == name ? " aria-current=\"location\"" : ""
    masthead = """
    <header class="aimora-site">
      <a class="skip-manual" href="#documenter-page">Skip to content</a>
      <nav aria-label="Main">
        <a class="brand" href="https://aimora-dev.github.io/">AIMORA</a>
        <a href="$(address("getting-started"))"$(current("start"))>Get started</a>
        <a href="$(address("example-catalog"))"$(current("examples"))>Examples</a>
        <a href="$(address(""))"$(current("manual"))>Documentation</a>
        <a href="https://aimora-dev.github.io/#access">Access</a>
        <a href="https://aimora-access.ahmelkholy.workers.dev/account">Account</a>
      </nav>
    </header>"""
    foot = """
    <div class="manual-links">
      <a href="https://aimora-dev.github.io/">AIMORA</a>
      <a href="https://www.linkedin.com/company/aimora-dev/">LinkedIn</a>
      <a href="https://github.com/AIMORA-dev">GitHub</a>
      <a href="https://github.com/AIMORA-dev/.github/blob/main/CITATION.cff">Citation</a>
      <a href="https://github.com/AIMORA-dev/.github/blob/main/AI-USE.md">AI use</a>
      <a href="https://aimora-access.ahmelkholy.workers.dev/contact">Contact us</a>
    </div>"""
    root = """<div id="documenter">"""
    occursin(root, html) || error("Documenter container missing")
    html = replace(html, root => masthead * root, count=1)
    html = replace(html, """<p class="footer-message">""" => foot * """<p class="footer-message">""", count=1)
    if home
        introduction = r"""<h1 id="AIMORA-documentation">.*?</h1>\s*<p>.*?</p>"""s
        occursin(introduction, html) || error("Manual introduction missing")
        html = replace(html, introduction => (text -> """
        <div class="manual-hero">
          $text
          <a class="study-link" href="$(address("getting-started"))">Get started →</a>
        </div>"""), count=1)
    end
    return html
end

function add_manual_navigation(build)
    marker = """<article class="content" id="documenter-page">"""
    for (directory, _, files) in walkdir(build), file in files
        endswith(file, ".html") || continue
        path = joinpath(directory, file)
        html = read(path, String)
        occursin(marker, html) || continue
        home = joinpath(build, "index.html")
        depth = relpath(build, directory)
        pretty = get(ENV, "CI", "false") == "true"
        page = replace(relpath(path, build), '\\' => '/', "/index.html" => "", ".html" => "")
        address(route) = replace(joinpath(depth, pretty ? (isempty(route) ? "" : route * "/") :
            (isempty(route) ? "index" : route) * ".html"), '\\' => '/')
        for route in ("getting-started", "example-catalog")
            isfile(joinpath(build, pretty ? joinpath(route, "index.html") : route * ".html")) ||
                error("Missing manual page $route")
        end
        html = add_site_frame(html, address, page, normpath(path) == normpath(home))
        version = get(ENV, "GITHUB_SHA", "local")
        html = replace(html, "assets/aimora.css\"" => "assets/aimora.css?v=$version\"")
        html = replace(html, "assets/manual.js\"" => "assets/manual.js?v=$version\"")
        for asset in ("brand.css", "theme.js")
            html = replace(html, "assets/$asset\"" => "assets/$asset?v=$version\"")
        end
        html = replace(html, r"<a href=\"([^\"]+\.(?:jl|csv))\">Download " => s"<a download href=\"\1\">Download ")
        write(path, html)
    end
end
add_manual_navigation(joinpath(@__DIR__, "build"))
run(`python3 $(joinpath(@__DIR__, "manual.py"))`)
