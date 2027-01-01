# Surges and insulation

Study lightning and switching surges with models for arcs, arresters, towers, grounding and flashover.

## What you can study

| Model | Use it to find |
| --- | --- |
| Breaker arc | Whether the arc goes out or strikes again |
| Surge arrester | Peak voltage, absorbed energy and temperature rise |
| Lightning on a tower | Tower-top voltage and flashover across the insulator |
| Fast surge in gas-insulated equipment | Terminal voltage with corona losses |
| Repeated random surges | The estimated chance of insulation failure, with its uncertainty |

## How to start

1. Read [Lightning along a 230 kV line](generated/tower-surge.md) for a worked answer with a plot.
2. Run the [surge example](https://github.com/AIMORA-dev/AIMORAResources/tree/main/AIMORACases/examples/emt/surge_insulation_platform) with a licensed solver.
3. Replace the example arrester, tower and ground data with your own.

The example data are generic. Do not use them for insulation design or grounding safety.

## Technical overview

AIMORA's surge and insulation layer supplies separately selected instantaneous-EMT models for interruption and fault arcs, metal-oxide arresters, lightning currents and multistrokes, tower/channel traveling waves, linear and ionizing grounding, disruptive-effect and leader flashover, dynamic corona, GIS/GIL terminal sections, and deterministic statistical insulation studies. It extends the accepted nonlinear, event, line, transformer, breaker, snapshot, and result owners; it does not create a second timestep loop or imply a complete insulation-design tool.

## Public products

The `emt_surge_insulation_platform` case executes five original generic products:

1. Three independently represented poles combine bounded Cassie-Mayr conductance, chopping current, dielectric recovery, extinction, and restrike state.
2. A double-exponential lightning current drives a nonlinear metal-oxide arrester at an apparatus terminal while charge, absorbed energy, residual voltage, peak current, and lumped thermal duty advance only after coupled convergence.
3. A deterministic multistroke drives a two-section tower connected to a line surge termination, an ionizing footing, and a polarity-specific flashover insulator.
4. A very-fast Heidler current drives a passive GIS/GIL RLCG terminal with dynamic corona charge/loss and leader state.
5. A preregistered seeded stress-strength ensemble reports every draw, margin, failure flag, empirical probability, Wilson interval, and deterministic signature.

Each product has a public immutable specification, a solver-free readiness result, a private-backend readiness result, an exact preparation signature, CSV output, SVG plot, and explicit unsupported boundary. Selecting one product never silently substitutes another family.

## Equations and signs

All runtime quantities use peak SI units. Branch current is positive from the declared positive terminal to the negative terminal, positive branch power enters a device, injected lightning current follows its declared terminal direction, and ground-potential rise is positive at the electrode node relative to reference ground.

The normalized double-exponential source is

```math
i(t)=\frac{I_p}{\eta}\left(e^{-\alpha t}-e^{-\beta t}\right),\qquad \beta>\alpha>0,
```

where the normalization `η` is evaluated at the analytic peak time. The Heidler source uses `x^n/(1+x^n) exp(-t/τ)` and solves the monotone peak condition `t(1+(t/τ_f)^n)=nτ` rather than sampling a nominal peak.

Combined arc conductance advances a bounded exponential balance blending Cassie and Mayr power-rate laws by instantaneous dissipated power. Fault arcs use a separately identified Mayr-family cooling balance. Vacuum contacts retain contact-separation time, chopping threshold, dielectric strength, open/restruck state, and transition counts; they do not represent a manufacturer interrupter.

Metal-oxide current is continuous and monotone across log-log power-law segments. Charge integrates current, energy integrates nonnegative absorbed power, and temperature integrates absorbed power minus the declared lumped cooling law. A dynamic equivalent declares two nonlinear columns, lead/filter R-L branches, and shunt capacitance; it is never collapsed silently to the static characteristic.

The positive-real grounding model evaluates `G0 + Σ rₖs/(s+pₖ)` with nonnegative residues and positive poles. The compact ionizing model expands a bounded effective radius only above its declared critical field and otherwise recovers toward the electrode radius. It is a dissipative engineering boundary, not a touch/step-potential or grounding-safety design model.

For a new `IonizingGroundBranch`, supply `expansion_rate_m2_per_v_s` in m²/(V s). Above threshold the radius increment before clipping is `Δt × a × (|V|/r − Ec)`. The field excess is in V/m, so the increment is in metres. Use `IONIZING_GROUND_SI_UNITS` for custom provenance and `ground_expansion_rate_m2_per_v_s(device)` to read the declared coefficient. The example uses a synthetic coefficient. Physical use requires independent unit and calibration evidence.

To replay an old portable snapshot, reconstruct the device with its original provenance and `expansion_rate_m_per_v_s`. This deprecated keyword warns and preserves the historical numerical value and identity. Historical units text is opaque. Only the exact new units declaration conflicts with legacy replay. The old label cannot establish a conversion factor. Supply exactly one coefficient. Switching to the SI keyword creates a different identity even for identical numbers and requires a fresh initial state. The SI accessor rejects legacy values.

Disruptive effect integrates positive and negative overvoltage stress separately. The leader model integrates polarity-specific field-excess velocity over the remaining gap. Flashover changes to an explicit finite conductance only at the accepted surface. Corona uses a hysteretic voltage-dependent charge with explicit loss conductance and preserves charge and loss through restart.

Traveling waves use oriented multiconductor characteristic impedance: `v⁺=(v+Zi)/2`, `v⁻=(v-Zi)/2`. Tower/channel paths preserve every section travel time and attenuation. GIS/GIL terminal sections expose full symmetric passive R, L, G, and C matrices and the declared enclosure reference.

## Workflow

Run the public example from the Resources checkout:

```text
julia AIMORACases/examples/emt/surge_insulation_platform/run.jl
```

The production solver must be installed beside the public engine or provided through `AIMORA_SOLVER_PATH`. Without it, product specifications, catalogues, readiness, equations, and stored results remain inspectable, while coupled execution reports the backend as unavailable.

Use the generated CSVs for exact numeric inspection and the SVGs for curated waveform review. The summary binds product/preparation signatures and reports peak terminal quantities, arrester duty, tower flashover state, travel time, ground-potential rise, GIS response, and statistical interval. Changing a model, parameter, topology, source, timestep, seed, or output contract invalidates the preparation and evidence identity.

## Validity and limitations

The published parameters are synthetic, generic, and nonvendor. The examples qualify the declared equations and execution paths on their stated fixed timesteps and domains; they do not establish induced-lightning electromagnetic fields, arbitrary soil/geometry extrapolation, grounding safety, partial discharge, insulation aging or lifetime, manufacturer/utility behavior, protected-standard withstand or switching-impulse conformance, field/laboratory accuracy, ATP/PSCAD equivalence, safety integrity, or certification.
