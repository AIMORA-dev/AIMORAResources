# Get started

How high does the voltage across a capacitor rise when you apply a 1 V step? Calculate the response of a series RLC circuit and plot the first three milliseconds. You can complete this exercise without an account or a license.

To see a full study first, open the [capacitor bank switching study](https://aimora-dev.github.io/switching/) and play the recording. There is nothing to install.

## Install AIMORA

Install [Julia 1.10 or later](https://julialang.org/downloads/). Start Julia in a writable folder and paste the following commands at the Julia prompt. The first run downloads the public package.

```julia
using Pkg
Pkg.activate("aimora-study")
Pkg.add(url="https://github.com/AIMORA-dev/AIMORA.jl")
using AIMORA
```

## Run the circuit example

[Download the Julia script](generated/rlc-step.jl) and save it in the folder printed by `pwd()`. Run this command in the same session.

```julia
include("rlc-step.jl")
```

The script evaluates the analytical step response with a 10 Ω resistor, a 5 mH inductor and a 5 μF capacitor. It prints the peak voltage and its time and saves **rlc-step.svg** beside the script.

## Read the waveform

Open **rlc-step.svg** in your browser. The voltage rises past 1 V because current in the inductor continues to charge the capacitor. Look for a first peak near **1.6 V at 0.5 ms**.

![Capacitor voltage rises above the applied step and oscillates toward 1 V.](generated/rlc-step.svg)

Change `R = 10.0` to `R = 20.0` in the script and run it again. The higher resistance reduces the peak. The [worked example](generated/rlc-step.md) explains the equations and both traces.

## Check solver access

```julia
AIMORA.solver_status()
```

A fresh public installation reports no active production solver. This is expected. The exercise above calculates the response directly in Julia. You can also [inspect recorded studies](example-catalog.md) and [prepare your own network](prepare-study.md).

## Apply for a license

Running production network studies requires an approved license. The Windows runtime is in pilot testing. There is no public installer.

- [Apply for noncommercial research access](https://aimora-access.ahmelkholy.workers.dev/research). Sign in, enter your university email, describe your research and its funding, and confirm noncommercial use.
- [Contact AIMORA about industrial use](https://aimora-access.ahmelkholy.workers.dev/contact).

## Where to go next

- [What you can run](generated/availability.md) lists the free, licensed and planned calculations.
- [Examples](example-catalog.md) answer real engineering questions step by step.
- [Prepare a study](prepare-study.md) explains which data to collect for your own network.
- [Troubleshooting](troubleshooting.md) helps when something does not work.
