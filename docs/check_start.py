"""Run the exact first-use instructions in a clean public CI environment."""
from pathlib import Path
import os, re, subprocess, tempfile

docs = Path(__file__).resolve().parent
# Existing documentation checks verify local files but skip fragment targets.
for page in ('getting-started', 'troubleshooting', 'solver-reference', 'example-catalog'):
    source = (docs/'src'/f'{page}.md').read_text()
    for target, fragment in re.findall(r'\]\((?:([\w-]+)\.md)?#([^)]+)\)', source):
        route = target or page
        built = docs/'build'/route/'index.html' if os.getenv('CI') == 'true' else docs/'build'/f'{route}.html'
        if f'id="{fragment}"' not in built.read_text():
            raise ValueError(f'{page}.md links to missing section {route}#{fragment}')

snippets = re.findall(r'```julia\n(.*?)```', (docs/'src/getting-started.md').read_text(), re.S)
assert len(snippets) == 4
with tempfile.TemporaryDirectory() as temp:
    root = Path(temp)
    env = {**os.environ, 'JULIA_DEPOT_PATH': str(root/'depot') + ':',
           'JULIA_LOAD_PATH': '@:@stdlib'}
    lesson = docs/'build/transformer-parameters.jl'
    assert lesson.read_text() == '\n'.join(snippets[1:3]), "Transformer download differs from manual"
    (root/lesson.name).write_bytes(lesson.read_bytes())
    cmd = '\n'.join([snippets[0], 'include("transformer-parameters.jl")', snippets[3]]) + """
using Test
@test !AIMORA.solver_available()
# Keep the matrix-entry regression separate from the series-impedance check.
@test isapprox(real(base.impedance_matrix_ohm[1, 1]), 0.18287524555; atol=1e-8, rtol=0)
@test real(z2) > real(z1)
# A different test base catches a swapped rating or a hard-coded 100 MVA.
z40 = high_side_ohm(winding_model(420.0; rating_mva=40.0))
for (z, loss_mw, mva) in ((z1, 0.420, 100.0), (z2, 0.500, 100.0), (z40, 0.420, 40.0))
    zbase = 132.0^2 / mva
    @test real(z) ≈ zbase * loss_mw / mva rtol=1e-10
    @test abs(z) ≈ zbase * 0.105 rtol=1e-10
    @test imag(z) > 0
end
for model in (base, changed)
    Z, Y = model.impedance_matrix_ohm, model.admittance_matrix_s
    @test size(Z) == size(Y) == (2, 2)
    @test all(isfinite, Z) && all(isfinite, Y)
    @test Y * Z ≈ [-1.0 0.0; 0.0 -1.0] atol=5e-11 rtol=0
end
@test_throws ArgumentError winding_model(-1.0)
@test_throws ArgumentError winding_model(12000.0)
"""
    subprocess.run(['julia', '--startup-file=no', '-e', cmd], cwd=root,
                   env=env, check=True)
    print("AIMORA transformer conversion passed without a solver")
