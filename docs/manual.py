"""Finish Documenter pages using the catalog emitted by this build."""
import html
import re
from pathlib import Path

DOCS = Path(__file__).resolve().parent
# Associate pages explicitly. METHODS have no corresponding study.
PLANNED = {
    "balanced-power-flow": "power_flow", "dc-power-flow": "dc_power_flow",
    "continuation-voltage-stability": "voltage_stability", "load-allocation": "load_allocation",
    "short-circuit-iec": "iec_short_circuit", "short-circuit-ansi": "ansi_short_circuit",
    "short-circuit-unbalanced": "unbalanced_fault", "short-circuit-dc": "dc_short_circuit",
    "protection-coordination": "time_current_coordination protection",
    "arc-flash-screening": "arc_flash", "equipment-sizing-thermal": "cable_ampacity transformer_sizing",
    "rms-dynamics": "rms_transient_stability", "harmonic-analysis": "harmonic_load_flow harmonic_resonance",
    "motor-starting-switchgear-pq": "motor_starting_dynamic switchgear_rating",
    "opf-security-hosting": "optimal_power_flow hosting_capacity",
    "unit-commitment-feeder-reconfig": "feeder_reconfiguration",
    "grounding-and-expansion-planning": "grounding_grid",
    "reliability-probabilistic": "reliability_indices",
    "resilience-asset-health-digital-twin": "asset_aging",
}
METHODS = set("""qsts state-estimation dynamic-state-estimation network-reduction parameter-identification
fault-location small-signal-modal phasor-dae-kernel phasor-facts-hvdc hybrid-emt-phasor
frequency-response-bess inertia-estimation renewable-microgrid-compliance""".split())
EMT = set("""consistent-emt-initialization nonlinear-emt emt-measurement-chains emt-protection-breaker
surge-insulation-platform general-multirate-emt-tasks local-multirate-partitioned-emt dassl-class-variable-step-emt
portable-emt-snapshots realtime-hil-interfaces performance-execution extended-converter-systems
extended-semiconductor-fidelity generic-bridge-topologies extended-vsc-controls-and-filters
coupled-line-fitting-passivity coupled-frequency-dependent-line-runtime modern-emt-machine-families""".split())
PARAMETERS = {"wideband-line-parameters": "line_constants cable_constants",
              "transformer-reactor-hierarchy": "transformer_parameters"}
GENERAL = {"studies", "cases-and-catalogs", "model-reference", "deck-card-reference"}


def catalog():
    source = (DOCS / 'src/generated/study-catalog.md').read_text()
    rows = re.findall(r'^\| `(\w+)` \| .*? \| `\w+` \| `(\w+)` \|', source, re.M)
    if not rows or len(dict(rows)) != len(rows):
        raise ValueError("Empty or ambiguous study catalog")
    return dict(rows)


def notice(page, states):
    if page in METHODS:
        return "Method only", "No single study in the catalog covers this method. The model description does not establish a runnable study."
    if page in PLANNED:
        ids = PLANNED[page].split()
        expected = "planned"
        label = "Planned"
        detail = "Standalone execution is planned. Model code and examples may be available separately. A license does not enable this catalog entry."
    else:
        ids = PARAMETERS[page].split() if page in PARAMETERS else ["emt"]
        expected = "implemented"
        if page in EMT:
            label = "Needs license"
            detail = "This topic belongs to electromagnetic transient (EMT) studies. Production runs require a licensed solver that supports the specific model."
        elif page == "transformer-reactor-hierarchy":
            label = "Available"
            detail = "Transformer parameter conversion is public. Simulating the transformer in a network requires a licensed EMT solver."
        else:
            label = "Available"
            detail = "Line and cable constants are implemented in the catalog. Check the requirements of each case before running it. Network simulations need a license."
    for key in ids:
        if states.get(key) != expected:
            raise ValueError(f"{page} disagrees with catalog for {key}. Review execution requirements.")
    return label, detail + ' ' + ', '.join(f'<code>{i}</code>' for i in ids)


def text(fragment):
    return ' '.join(html.unescape(re.sub('<[^>]+>', '', fragment)).split())


def finish():
    states = catalog()
    menu = (DOCS / 'make.jl').read_text().split('const PAGES = [', 1)[1].split('makedocs(', 1)[0]
    def group(title):
        block = menu.split(f'    "{title}" => [\n', 1)[1].split('\n    ],', 1)[0]
        return set(re.findall(r'=> "([\w-]+)\.md"', block))
    studies = group("Studies") - GENERAL
    planned = group("Planned and methods")
    if studies != EMT | PARAMETERS.keys() or planned != METHODS | PLANNED.keys():
        raise ValueError(f"Check study page mapping {studies ^ (EMT | PARAMETERS.keys())}, {planned ^ (METHODS | PLANNED.keys())}")
    pending = studies | planned
    build = DOCS / 'build'
    for path in build.rglob('*.html'):
        page = path.parent.name if path.name == 'index.html' else path.stem
        source = path.read_text()
        marker = '<article class="content" id="documenter-page">'
        if marker not in source:
            continue
        before, body = source.split(marker, 1)
        title, sep, body = body.partition('</h1>')
        if not sep:
            continue
        intro = re.search('<p>(.*?)</p>', body, re.S)
        description = text(title) + ' — ' + (text(intro[1]) if intro else 'AIMORA engineering manual')
        if page in pending:
            label, detail = notice(page, states)
            link = '../generated/study-catalog/' if path.name == 'index.html' else 'generated/study-catalog.html'
            description = f'{text(title)} · {label}. ' + text(detail)
            body = (f'<aside class="study-status"><strong>{label}</strong> {detail} '
                    f'<a href="{link}">Study catalog</a></aside>') + body
            pending.remove(page)
        # This manual is published at a single URL without a version selector.
        before = re.sub(r'<script src="(?:\.\./)*(?:siteinfo|versions)\.js"></script>', '', before)
        if 'generated' in path.parts:
            before = re.sub(r'<a [^>]+title="Edit source on GitHub"[^>]*>.*?</a>', '', before, flags=re.S)
        if len(description) > 160:
            description = description[:157].rsplit(' ', 1)[0] + '…'
        before = before.replace('Documentation for AIMORA.', html.escape(description))
        rendered = before + marker + title + sep + body
        if 'Documentation for AIMORA.' in rendered or 'REQ-' in text(body):
            raise ValueError(f"Unfinished reader copy in {path}")
        if page in studies | planned and rendered.count('class="study-status"') != 1:
            raise ValueError(f"Expected one status for {page}")
        path.write_text(rendered)
    if pending:
        raise ValueError(f"Missing study pages {pending}")


if __name__ == '__main__':
    finish()
