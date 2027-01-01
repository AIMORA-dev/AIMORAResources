"""Bundle only the public tutorials already exercised by the documentation build."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

docs = Path(__file__).resolve().parent
assets = docs / "build" / "generated"
scripts = sorted(assets.glob("*.jl"))
assert len(scripts) == 12
with ZipFile(assets / "aimora-examples.zip", "w", ZIP_DEFLATED) as archive:
    for script in scripts:
        assert script.with_suffix(".svg").is_file()
        archive.write(script, script.name)
    for pattern in ("*.csv", "*.svg"):
        for path in sorted(assets.glob(pattern)):
            archive.write(path, path.name)
    archive.write(docs / "LICENSE", "LICENSE")
    archive.write(docs.parent / "AIMORACases" / "LICENSE", "CASE-LICENSE")
    archive.writestr("README.txt", """AIMORA engineering examples

Extract the entire archive into a writable folder. With Julia 1.10 or later,
run julia rlc-step.jl in that folder. Open rlc-step.svg to view the result.
Change R in the script and rerun to explore damping.

The other eleven scripts read recorded public AIMORA case data. Keep their CSV
files beside the scripts for offline use. Each run updates its matching plot.
For study instructions visit https://aimora-dev.github.io/AIMORAResources/example-catalog/
""")
with ZipFile(assets / "aimora-examples.zip") as archive:
    assert archive.testzip() is None
