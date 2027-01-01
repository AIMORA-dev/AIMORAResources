"""Run the exact first-use instructions in a clean public CI environment."""
from pathlib import Path
import os, re, subprocess, tempfile

docs = Path(__file__).resolve().parent
snippets = re.findall(r'```julia\n(.*?)```', (docs/'src/getting-started.md').read_text(), re.S)
assert len(snippets) == 3
with tempfile.TemporaryDirectory() as temp:
    root = Path(temp)
    script = docs/'build/generated/rlc-step.jl'
    (root/script.name).write_bytes(script.read_bytes())
    cmd = '\n'.join(snippets) + '\n@assert !AIMORA.solver_available()'
    subprocess.run(['julia', '--startup-file=no', '-e', cmd], cwd=root,
                   env={**os.environ, 'JULIA_DEPOT_PATH': str(root/'depot') + ':',
                        'JULIA_LOAD_PATH': '@:@stdlib'}, check=True)
    assert (root/'rlc-step.svg').read_bytes() == script.with_suffix('.svg').read_bytes()
    print("New public environment produced the documented SVG without a solver")
