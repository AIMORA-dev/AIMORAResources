# Get started

Choose the result you want. All three exercises are free and require no account.

| Task | What you need | What you get |
| --- | --- | --- |
| [Inspect a breaker opening](https://aimora-dev.github.io/switching/) | Browser | Interactive plots of recorded pole voltages |
| [Plot a capacitor response](generated/rlc-step.md) | Julia 1.10 or later | Analytical waveform with adjustable resistance |
| [Convert transformer test data](#Calculate-transformer-parameters) | Julia and the public AIMORA package | New winding matrices calculated from your inputs |

For production simulations, [ask about pilot access](#Apply-for-a-license). Sign-in and approval are required.

## Run the circuit example

Install [Julia 1.10 or later](https://julialang.org/downloads/). [Download the Julia script](generated/rlc-step.jl) into a writable folder. Start Julia there or save the file in the directory shown by `pwd()`. Run this command at the Julia prompt. No packages are needed.

```julia
include("rlc-step.jl")
```

The script evaluates the analytical step response with a 10 Ω resistor, a 5 mH inductor and a 5 μF capacitor. It prints the peak voltage and its time and saves **rlc-step.svg** beside the script.

## Read the waveform

Open **rlc-step.svg** in your browser. The voltage rises past 1 V because current in the inductor continues to charge the capacitor. Look for a first peak near **1.6 V at 0.5 ms**.

![Capacitor voltage rises above the applied step and oscillates toward 1 V.](generated/rlc-step.svg)

Change `R = 10.0` to `R = 20.0` in the script and run it again. The higher resistance reduces the peak. The [worked example](generated/rlc-step.md) explains the equations and both traces.

## Calculate transformer parameters

How does a change in measured load loss affect a transformer model? Use a two-winding short-circuit test to calculate the impedance and admittance matrices. This conversion requires no production solver.

Start Julia 1.10 or later in a writable folder. Run these commands once to install AIMORA. Keep both `Project.toml` and `Manifest.toml` in the `aimora-study` folder. [Reopen that environment](api.md#Reopen-a-project) to use the same package version later. The version printed by the script can be shared by several commits. Keep the manifest for the resolved source tree.

```julia
using Pkg
Pkg.activate("aimora-study")
Pkg.add(url="https://github.com/AIMORA-dev/AIMORA.jl")
using AIMORA
```

[Download the transformer script](transformer-parameters.jl) and save it in the directory shown by `pwd()`. Run `include("transformer-parameters.jl")` at the same Julia prompt. To explore this example, change only the second loss. To model a different transformer, replace all test values at the top of the script, including both ratings. Use loss values measured at the same rated current and on the stated test base.

Alternatively, enter the next two blocks in order. The first calculates the original matrices. The second shows how the effective series resistance changes.

### Enter the test data

Assume a balanced three-phase test. Use line-to-line ratings of 132 and 33 kV and total three-phase power and loss. The measured impedance is 10.5% and the magnetizing current is 0.8%. Both use a 100 MVA rating. The total load loss is 420 kW at rated current. Use the same reference temperature for both loss values.

```julia
winding_kv = [132.0, 33.0]  # high side, low side
impedance_percent = 10.5
test_rating_mva = 100.0
magnetizing_percent = 0.8
magnetizing_rating_mva = 100.0
original_loss_kw = 420.0
changed_loss_kw = 500.0

using AIMORA
using AIMORA.TransformerParameters
println((julia_version=VERSION, aimora_version=pkgversion(AIMORA)))

function winding_model(loss_kw; rating_mva=test_rating_mva)
    test = TransformerShortCircuitCase(
        1, winding_kv, [Float64(loss_kw)], [impedance_percent],
        [rating_mva], magnetizing_percent, magnetizing_rating_mva,
        [(:H1, :H0), (:X1, :X0)])
    model = transformer_short_circuit_parameters(test)
    model.physical_checks_passed || error("Check the transformer test data")
    return model
end

base = winding_model(original_loss_kw)
display(base.impedance_matrix_ohm)
display(base.admittance_matrix_s)
```

### Recover the series impedance

Rows and columns follow winding order, high side first. Impedance is in ohms and admittance is in siemens. The quantity of interest is the **effective series resistance of both windings referred to the 132 kV side** at the test conditions. The first diagonal entry of the impedance matrix also depends on the magnetizing branch. It cannot be read as this series resistance.

In [this two-winding model](https://github.com/AIMORA-dev/AIMORA.jl/blob/8333f86/src/models/transformer_parameters.jl#L462-L484), the magnetizing term appears only on the diagonal of the admittance matrix. Divide the high-to-low voltage ratio by the off-diagonal entry `Y[1, 2]` in siemens to obtain the series impedance in ohms. The positive sign follows AIMORA’s convention for this conversion, `Y * Z = -I`. With the opposite admittance convention the formula needs a minus sign.

### Change one measurement

Keep the impedance magnitude fixed and increase the loss to 500 kW.

```julia
function high_side_ohm(model)
    high, low = model.input.winding_voltages_kv
    return (high / low) / model.admittance_matrix_s[1, 2]
end

changed = winding_model(changed_loss_kw)
z1 = high_side_ohm(base)
z2 = high_side_ohm(changed)
println((original_ohm=real(z1), changed_ohm=real(z2),
         difference_ohm=real(z2)-real(z1)))
println((original_magnitude_ohm=abs(z1), changed_magnitude_ohm=abs(z2)))
```

### Check the answer by hand

The high-side impedance base is 132² / 100 = 174.24 Ω. Multiply this by the per-unit loss at rated current to obtain the resistive component. Convert kW to MW before dividing by MVA. For a different test, substitute your high-side voltage, test rating, impedance percentage and total loss.

| Quantity | Hand calculation | Expected value |
| --- | --- | ---: |
| Resistance at 420 kW | 174.24 × 0.420 / 100 | 0.731808 Ω |
| Resistance at 500 kW | 174.24 × 0.500 / 100 | 0.871200 Ω |
| Impedance magnitude in both cases | 174.24 × 10.5 / 100 | 18.2952 Ω |

The resistance increases while the magnitude stays fixed, so the leakage reactance decreases. These are per-phase wye-equivalent values. They do not measure an individual winding’s DC resistance. This linear example omits vector-group phase shift. Agreement checks the conversion arithmetic only.

### Correct invalid inputs

To check how the function handles invalid data, try these calls separately with the original ratings and impedance.

| Input | Why AIMORA rejects it | How to correct it |
| --- | --- | --- |
| Set `magnetizing_percent` to `0.0` and rerun the model | The two-winding admittance becomes singular. | Use the measured positive magnetizing current in percent. Restore `0.8` for the supplied example. |
| `winding_model(-1.0)` | Load loss cannot be negative. | Check the measurement sign and enter the loss in kW. |
| `winding_model(12000.0)` | On a 100 MVA base this loss implies 12% resistance, greater than the specified 10.5% impedance magnitude. | Verify kW versus W, the MVA base and the measured impedance. |

This exercise converts test data. To investigate inrush you would also need a magnetic model, initial flux, switching conditions and a transient calculation.

## Check solver access

```julia
AIMORA.solver_status()
```

A fresh public installation reports no active production solver. You can still [inspect recorded studies](example-catalog.md) and [prepare your own network](prepare-study.md).

## Apply for a license

The desktop runtime is in private testing. There is no public installer. Sign in to AIMORA Center to request access. An account alone does not activate the solver.

- [Apply for noncommercial research access](https://aimora-access.ahmelkholy.workers.dev/research). Sign in, enter your university email, describe your research and its funding, and confirm noncommercial use.
- [Contact AIMORA about industrial use](https://aimora-access.ahmelkholy.workers.dev/contact).

## Where to go next

- [What you can run](generated/availability.md) lists the free, licensed and planned calculations.
- [Examples](example-catalog.md) answer real engineering questions step by step.
- [Prepare a study](prepare-study.md) explains which data to collect for your own network.
- [Troubleshooting](troubleshooting.md) helps when something does not work.
