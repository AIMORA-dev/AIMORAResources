# Classic EMTP Example Corpus

Sixteen worked examples cover switching transients, transmission lines, resonance and machine behavior. Start with the [series RLC step](case0001_series_rlc_step/) and compare it with a [capacitor discharge](case0002_parallel_rlc_discharge/). The [source record](SOURCE.md) identifies the original input collection and permissions.

## What every folder contains

- the local normalized or exact upstream `.deck`;
- `run.jl`, which calls only AIMORA Julia APIs;
- a Makefile with `run` and `clean`;
- a README explaining the physical model, equations, units, switching events,
  calculation path, outputs, and expected interpretation.

Dynamic cases generate a sampled CSV, an SVG waveform, and `summary.md`.
Line-constants cases generate a report, sequence-constant CSV, SVG result, and
summary. The steady-state case generates complex voltage phasors and a voltage
magnitude plot.

## Corpus

| Case | Study | Main phenomenon |
| --- | --- | --- |
| [0001](case0001_series_rlc_step/) | EMT | series RLC step response |
| [0002](case0002_parallel_rlc_discharge/) | EMT | parallel RLC capacitor discharge |
| [0003](case0003_atpdraw_rlc/) | EMT | ATPDraw-authored RLC network |
| [0004](case0004_500kv_line_constants/) | line constants | 500 kV flat bundled line |
| [0005](case0005_345kv_double_circuit/) | line constants | 345 kV double circuit |
| [0006](case0006_230kv_high_frequency_line/) | line constants | 230 kV high-frequency geometry |
| [0007](case0007_capacitor_bank_recovery_voltage/) | EMT | capacitor-bank recovery voltage |
| [0008](case0008_back_to_back_capacitor_banks/) | EMT | back-to-back capacitor switching |
| [0009](case0009_capacitor_restrike/) | EMT | capacitor-switch restrike |
| [0010](case0010_parallel_ehv_resonance/) | steady state | parallel EHV resonance and fault |
| [0011](case0011_transmission_line_reclosing/) | EMT | transmission-line reclosing and trapped charge |
| [0012](case0012_lightning_tower_surge/) | EMT | lightning surge at a tower |
| [0013](case0013_potential_transformer_ferroresonance/) | EMT | potential-transformer ferroresonance |
| [0014](case0014_subsynchronous_resonance/) | EMT/machine | subsynchronous resonance |
| [0015](case0015_universal_induction_machine/) | EMT/machine | universal induction machine |
| [0050](case0050_tacs_thyristor_control/) | EMT/TACS | thyristor firing control |

## Common numerical form

At each fixed time step AIMORA assembles the nodal companion equation

\[
Y_n(t_n)\,v_n=i_{\mathrm{source},n}+i_{\mathrm{history},n},
\]

solves for the node voltages, updates dynamic history states in the declared
mutation order, applies due switching/control events, and records requested
physical channels. Individual READMEs specialize this equation for the case.

Run the whole public gallery from the repository root:

```bash
make example
```

See [SOURCE.md](SOURCE.md) for exact commit, rights, hashes, and every
normalization made to the six repaired inputs.
