"""Bundle only the public tutorials already exercised by the documentation build."""
import re
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

docs = Path(__file__).resolve().parent
assets = docs / "build" / "generated"
scripts = sorted(assets.glob("*.jl"))
assert len(scripts) == 11
assert not list(assets.glob("rlc-step.*jl"))
lesson = docs / "build" / "transformer-parameters.jl"
assert lesson.read_bytes() == (docs / "src" / lesson.name).read_bytes()
with ZipFile(assets / "aimora-examples.zip", "w", ZIP_DEFLATED) as archive:
    archive.write(lesson, lesson.name)
    for script in scripts:
        figure = script.with_suffix(".svg")
        csv, = re.findall(r'file = joinpath\(@__DIR__, "([\w.-]+\.csv)"\)', script.read_text())
        for path in (figure, assets / csv):
            archive.write(path, "records/" + path.name)
    archive.write(docs / "LICENSE", "LICENSE")
    archive.write(docs.parent / "AIMORACases" / "LICENSE", "CASE-LICENSE")
    archive.writestr("README.txt", """AIMORA engineering examples

Extract the archive. Follow the installation instructions at
https://aimora-dev.github.io/AIMORAResources/getting-started/
With AIMORA loaded, run include("transformer-parameters.jl") from the extracted
folder. Edit the test values in the script to calculate new winding matrices.

The records folder contains saved AIMORA data and figures for inspection.
Changing a plot does not rerun a network.
For study instructions visit https://aimora-dev.github.io/AIMORAResources/example-catalog/
""")
with ZipFile(assets / "aimora-examples.zip") as archive:
    assert archive.testzip() is None
    names = archive.namelist()
    assert len(names) == len(set(names))
    assert [n for n in names if n.endswith(".jl")] == [lesson.name]
    for suffix in (".csv", ".svg"):
        assert sum(n.endswith(suffix) for n in names) == 11
