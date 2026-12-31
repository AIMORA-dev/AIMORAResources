# First simulation

Run a 150 ms grid-following inverter study and inspect how closely the active power follows a step command. This example uses the public package. No production solver or external reference program is needed.

## 1. Install the tested revision

Open Julia 1.10 or later in a writable directory. The temporary environment keeps this example separate from other projects. The public verification run used Julia 1.10.14.

```julia
using Pkg
Pkg.activate(; temp=true)
Pkg.add(url="https://github.com/AIMORA-dev/AIMORA.jl", rev="4748c7fa8559fd1da5111065f556172cf211e33a")
using AIMORA
```

## 2. Run and save the waveform

```julia
samples = AIMORA.Inverter.simulate_inverter(t_end=0.150, dt=20e-6)
summary = AIMORA.Inverter.inverter_summary(samples)
AIMORA.Inverter.write_inverter_csv(joinpath(pwd(), "inverter.csv"), samples)
peak, index = findmax(row -> row[6], samples)
(; peak_pu=peak, time_ms=1000 * samples[index][1], summary)
```

Use a new directory if you already have a file named `inverter.csv`. The output contains 7,501 rows of data. Plot `p_pu` and `p_ref_pu` against `time_s`. To inspect the transition, zoom to 0.0495–0.0600 seconds.

![Inverter output power and reference command on two time scales](https://raw.githubusercontent.com/AIMORA-dev/.github/e84a98a7073f727845ea4060b3dafb0c93cec9b2/profile/response.svg)

| Quantity | Expected value |
| --- | --- |
| Initial active power | 0.45 pu |
| Active power command at 50 ms | 0.85 pu |
| Highest sampled active power | 0.865314 pu at 51.30 ms |
| Active and reactive power at 150 ms | 0.85 pu and 0.10 pu, respectively |

The power base is 1 MVA. The example uses a balanced 60 Hz grid, a constant DC voltage and an average-value controller. It does not resolve switching ripple, semiconductor losses or DC-link energy storage.

## 3. Check numerical sensitivity

Repeat the study with `dt=10e-6`. The [public comparison](https://github.com/AIMORA-dev/AIMORA.jl/blob/main/VERIFICATION.md) uses a continuous solution of the unsaturated control equations. For this step, halving the time step reduced the maximum absolute active power error from 0.00667 to 0.00333 pu. This error is relative to the analytical trajectory. The overshoot in the graph is relative to the command.

## 4. Move to a network case

Open the [RLC energization case](https://github.com/AIMORA-dev/AIMORAResources/tree/main/AIMORACases/examples/classic_emtp/case0001_series_rlc_step) to inspect its input deck, equations and archived waveform. Check the [solver reference](solver-reference.md) before attempting to execute a network study.

## Request access to licensed studies

For **noncommercial research**, access is free after notification. [Email the AIMORA owner from your university account](mailto:ahmed_elkholy@f-eng.tanta.edu.eg?subject=AIMORA%20research%20access) with your institution, a brief description of the study and confirmation that the work is noncommercial. If you have no institutional address, request individual review.

For **industry**, a paid license is required. [Contact the owner about licensing](mailto:ahmed_elkholy@f-eng.tanta.edu.eg?subject=AIMORA%20industry%20license) for commercial work or to clarify the terms of a joint project.

Keep account details and private project information out of public issues and discussions. The public packages retain their own licenses.
