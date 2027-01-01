# Get started

See a result, run a free example, then decide whether you need a license. The first two steps need no account.

## 1. See what AIMORA does

Open the [capacitor bank switching study](https://aimora-dev.github.io/switching/). Play the recording and see which breaker pole gets the highest voltage. There is nothing to install.

## 2. Run a free example

1. Install [Julia](https://julialang.org/downloads/) 1.10 or later.
2. Open the [series RLC circuit](generated/rlc-step.md) and download its script.
3. In a terminal, go to the folder with the script and run:

```
julia rlc-step.jl
```

The script prints the first voltage peak and its time. Change the resistance and run it again to see the peak change. This script uses Julia alone.

## 3. Install the AIMORA package

Start Julia in a folder you can write to and run:

```julia
using Pkg
Pkg.activate("aimora-study")
Pkg.add(url="https://github.com/AIMORA-dev/AIMORA.jl")
using AIMORA
AIMORA.solver_status()
```

You can now build models, prepare study data and browse the study list. The status shows that no solver is active. This is normal for the public package.

## 4. Run your own network

Network simulations need the licensed solver.

| You are | What to do |
| :--- | :--- |
| A university researcher | [Apply for a free research license](https://aimora-access.ahmelkholy.workers.dev/research) for noncommercial work. |
| A company or consultant | [Request a quote](https://aimora-access.ahmelkholy.workers.dev/contact). |

The Windows version is in pilot testing and there is no public installer yet. AIMORA arranges delivery with each approved user.

## Where to go next

- [What you can run](generated/availability.md) lists the free, licensed and planned calculations.
- [Examples](example-catalog.md) answer real engineering questions step by step.
- [Prepare a study](prepare-study.md) explains which data to collect for your own network.
- [Troubleshooting](troubleshooting.md) helps when something does not work.
