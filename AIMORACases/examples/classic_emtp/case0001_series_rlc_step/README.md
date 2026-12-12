# Classic Case 0001 — Series RLC Step

## Purpose

This is the smallest classic EMTP input-to-waveform case. A unit step source
energizes a series resistance/inductance path connected to a shunt capacitor.
Use it to understand input cards, the timestep, companion models, and the
second-order transient before studying larger networks.

## Governing equations

With capacitor voltage \(v_C\) and series current \(i\),

\[
L\frac{di}{dt}+Ri+v_C=v_s(t),\qquad
C\frac{dv_C}{dt}=i.
\]

The undamped natural frequency and damping ratio are

\[
\omega_n=\frac{1}{\sqrt{LC}},\qquad
\zeta=\frac{R}{2}\sqrt{\frac{C}{L}}.
\]

The deck uses \(R=1.5811\) Ω, the legacy branch inductance field value 5,
the shunt capacitance field value 5, a 10 µs step, and a 10 ms horizon. AIMORA
applies the deck unit conversion and advances the RLC history terms in Julia.

## Run

```bash
make run
```

`run.jl` parses `case0001.deck`, validates it, executes the full 10 ms horizon,
and records no more than 2,001 evenly spaced samples.

## Results

- `outputs/classic_case0001_series_rlc_step_timeseries.csv`
- `outputs/classic_case0001_series_rlc_step_waveforms.svg`
- `outputs/summary.md`

The capacitor voltage should begin at its specified initial state and move
toward the forced response with damped RLC curvature. The summary reports the
actual peak, timestep, node count, and plotted duration; it does not substitute
an analytic fixture for the simulation.

Provenance and rights: [../SOURCE.md](../SOURCE.md).

## Open in AIMORA Studio

On macOS, use `bin/Studio.command --series-rlc` with Julia 1.12.7 installed. The launcher checks the installed version and leaves the default Julia unchanged. On other platforms, run `julia bin/aimora.jl studio --series-rlc` to open a writable copy of `project.aimora.yaml`. The workspace's `bin/Studio.command` on macOS and `bin/Studio.cmd` on Windows create and open a new editable blank circuit. Both actions prepare the resolved local Julia service before launching the workspace Studio build. With an installed Studio, set `AIMORA_STUDIO_EXECUTABLE` to its executable. A compatible production solver is required to run the study. The launcher discovers an initialized workspace solver, or you can set `AIMORA_STUDY_SOLVER_PATH` to the installed solver package.

Choose Studies → Series RLC Transient Setup to see the zero-state, 10 µs timestep and 10 ms duration. Use Run Transient Study to see capacitor voltage and branch current in the waveform and sample tabs. The case uses a 1 V step with R = 1.5811 Ω, L = 5 mH and C = 5 µF. The reference peaks are 1.9239527 V and 30.409165 mA. In the compact project, select the series branch and change its resistance to 3.1622 Ω, apply, save, reopen and run again. The edited reference peaks are 1.8540245 V and 29.281397 mA. The original deck and its archived trace remain available above.
