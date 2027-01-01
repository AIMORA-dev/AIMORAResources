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
    "Documentation" => "index.md",
    "Start" => [
        "Get started" => "getting-started.md",
        "Prepare a study" => "prepare-study.md",
        "Choose a study" => "professional-manual.md",
        "Engineering workflow" => "professional-workflow.md",
        "Study availability" => "study-reference.md",
        "Public and licensed calculations" => "generated/availability.md",
        "Installation and solver access" => "solver-reference.md",
        "Troubleshooting" => "troubleshooting.md",
    ],
    "Examples" => [
        "Browse examples" => "example-catalog.md",
        "Search the case library" => "generated/case-library.md",
        "Find the recovery voltage across a breaker" => "generated/breaker-voltage.md",
        "Find the voltage across a tower insulator" => "generated/tower-surge.md",
        "Simulate a series RLC circuit" => "generated/rlc-step.md",
        "Find the peak capacitor voltage" => "generated/capacitor-peak.md",
        "Measure the travel time of a voltage step" => "generated/wave-arrival.md",
        "Read bus voltages before and after switching" => "generated/tie-switch.md",
        "Calculate line-to-line voltage" => "generated/line-voltage.md",
        "Read a cable impedance scan" => "generated/cable-scan.md",
    ],
    "Studies" => [
        "Networks and equipment" => [
            "Network data" => "studies.md",
            "Cases and catalogs" => "cases-and-catalogs.md",
            "Model reference" => "model-reference.md",
            "Input cards" => "deck-card-reference.md",
            "Line and cable parameters" => "wideband-line-parameters.md",
            "Line fitting and passivity" => "coupled-line-fitting-passivity.md",
            "Frequency-dependent lines" => "coupled-frequency-dependent-line-runtime.md",
            "Transformers and reactors" => "transformer-reactor-hierarchy.md",
            "Rotating machines" => "modern-emt-machine-families.md",
        ],
        "Electromagnetic transients" => [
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
    ],
    "Reference" => [
        "Results and reporting" => [
            "Read and report results" => "results-and-reporting.md",
            "Engineering records" => "benchmark-guide.md",
            "Public execution record" => "public-case-run.md",
            "Evaluate results" => "results-and-validation.md",
            "Validation methods" => "validation.md",
            "Historical benchmarks" => "bpa-ipf-ts-audit-and-benchmarks.md",
        ],
        "Programming" => [
            "API reference" => "api.md",
            "Study functions" => "study-functions.md",
            "Solver functions" => "solver-functions.md",
            "Platform architecture" => "architecture-reference.md",
            "Design notes" => "architecture.md",
            "Native extensions" => "native-extensions.md",
            "Development" => "development.md",
        ],
        "Indexes" => [
            "Glossary" => "glossary.md",
            "Studies" => "generated/study-catalog.md",
            "Models" => "generated/model-index.md",
            "Input cards" => "generated/deck-card-index.md",
            "Cases" => "generated/case-catalog.md",
            "Source coverage" => "source-coverage.md",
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
function add_site_frame(html, overview, home)
    masthead = """
    <header class="aimora-site">
      <a class="skip-manual" href="#documenter-page">Skip to content</a>
      <nav aria-label="Main">
        <a class="brand" href="https://aimora-dev.github.io/">AIMORA</a>
        <a href="https://aimora-dev.github.io/#studies">Applications</a>
        <a href="$overview" aria-current="location">Documentation</a>
        <a href="https://aimora-dev.github.io/staff/">Staff</a>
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
          <a class="study-link" href="https://aimora-dev.github.io/switching/">Explore a switching study →</a>
        </div>"""), count=1)
    end
    return html
end

function add_manual_navigation(build)
    routes = ["Overview" => "", "Get started" => "getting-started",
              "Examples" => "example-catalog", "Cases" => "generated/case-library", "Functions" => "api",
              "Models" => "model-reference", "Studies" => "study-reference"]
    marker = """<article class="content" id="documenter-page">"""
    for (directory, _, files) in walkdir(build), file in files
        endswith(file, ".html") || continue
        path = joinpath(directory, file)
        html = read(path, String)
        occursin(marker, html) || continue
        links = String[]
        overview = ""
        for (label, route) in routes
            target = isempty(route) ? joinpath(build, "index.html") :
                get(ENV, "CI", "false") == "true" ? joinpath(build, route, "index.html") : joinpath(build, route * ".html")
            isfile(target) || error("Missing manual page $target")
            url = replace(relpath(target, directory), '\\' => '/')
            if get(ENV, "CI", "false") == "true"
                url = replace(url, r"index\.html$" => "")
                isempty(url) && (url = "./")
            end
            isempty(route) && (overview = url)
            active = normpath(path) == normpath(target) ? " aria-current=\"page\"" : ""
            push!(links, "<a href=\"$url\"$active>$label</a>")
        end
        bar = """<nav class="manual-sections" aria-label="Documentation sections">$(join(links, " "))</nav>"""
        html = replace(html, marker => bar * marker, count=1)
        html = add_site_frame(html, overview, normpath(path) == normpath(joinpath(build, "index.html")))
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
