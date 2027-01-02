"""Public Actions regression. Compare complete numerical output, never copy the archive."""
import csv
import math
import os
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
env = dict(os.environ, AIMORA_ENGINE_PATH=str(root/'engine'), JULIA_LOAD_PATH='@:@stdlib')
cases = {
    'fault_equivalent_fitting': 2,
    'nonlinear_characteristic_gallery': 3,
    'source_waveform_gallery': 1,
    'tabulated_and_analytic_sources': 1,
    'machine_tacs_interface': 0,
    'line_models': 0,
}


def verify(case, expected, out):
    folder = root/'AIMORACases/examples/emt'/case
    result = subprocess.run(['julia', '--startup-file=no', '--project=engine',
                             folder/'run.jl', out], env=env, text=True, capture_output=True)
    if not expected:
        assert result.returncode and 'Required study modules are not loaded' in result.stderr, result.stderr
        assert 'AIMORA.run_licensed' in result.stderr and 'UndefVarError' not in result.stderr and not list(out.iterdir())
        print(case, 'unavailable as expected, no result produced')
        return
    assert result.returncode == 0, result.stderr
    files = sorted(out.glob('*.csv'))
    assert len(files) == expected
    assert [f.name for f in files] == sorted(p.name for p in (folder/'outputs').glob('*.csv'))
    for f in files:
        prior = list(csv.reader((folder/'outputs'/f.name).read_text().splitlines()))
        current = list(csv.reader(f.read_text().splitlines()))
        assert len(current) == len(prior) > 1 and current[0] == prior[0]
        for i, (row, old) in enumerate(zip(current[1:], prior[1:]), 2):
            assert len(row) == len(old) == len(prior[0])
            for j, (value, ref) in enumerate(zip(row, old)):
                if f.name == 'network_admittance.csv' and j == 0:
                    assert ref.startswith('node_') and value == ref
                    continue
                assert math.isfinite(float(value)) and math.isclose(
                    float(value), float(ref), rel_tol=1e-9, abs_tol=1e-12
                ), (case, f.name, i, prior[0][j], value, ref)
        print(case, f.name, len(current)-1, 'rows matched', current[0])


errors = []
for case, expected in cases.items():
    with tempfile.TemporaryDirectory() as output:
        try:
            verify(case, expected, Path(output))
        except Exception as exc:
            errors.append(case)
            print(case, repr(exc))
if errors:
    raise SystemExit('Failed cases: '+', '.join(errors))
