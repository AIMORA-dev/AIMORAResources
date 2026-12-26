# Distribution network checks

These inputs are for power-frequency comparisons in the phase domain. Use RMS phasors with the positive exponential convention, current into each element, and complex power equal to voltage times conjugate current. The feeder study is a prototype. The inputs do not require a published solver and do not establish support for arbitrary DSS files.

## IEEE 13-node feeder, buses 645 and 646

Use the [IEEE13_Assets.dss file from PowerModelsDistribution.jl](https://github.com/lanl-ansi/PowerModelsDistribution.jl/blob/87dc18b00964d7fb5de8f48da40043968f2667b0/test/data/opendss/IEEE13_Assets.dss) unchanged. Its SHA-256 is `3556483bb7a4cef9f1d11554d96bd21920cb56d8e97f10080df2f7e7385e916e`. Retrieve the raw bytes to preserve line endings. The source carries the Electric Power Research Institute, Inc. 2008–2021 OpenDSS copyright, redistribution conditions and disclaimer. Keep the notice with any copy. No IEEE publication, third-party feeder file or simulator is bundled here.

For a local conversion use the [raw input](https://raw.githubusercontent.com/lanl-ansi/PowerModelsDistribution.jl/87dc18b00964d7fb5de8f48da40043968f2667b0/test/data/opendss/IEEE13_Assets.dss). Verify the hash before opening the file. The [complete notices](IEEE13_Assets.NOTICE.txt) preserve the file-specific OpenDSS terms and the source repository licence. Keep the notices with source and derived project copies, and include them in the documentation or other materials accompanying binary distributions. Identify modifications and follow the restrictions on endorsement.

Use a fresh 60 Hz DSS session. Redirect the entire file, including its initial solution and later tap assignments. Keep control mode off at the final tap positions 1.0625, 1.0500 and 1.06875. Issue `set controlmode=off tolerance=1e-12 maxiterations=100` and `solve`. Require convergence. Read line 645646 in terminal order 645.3.2 and 646.3.2. These matrices use C then B, whereas the load is oriented from B to C.

Use the actual complex voltages of the first terminal as a fixed boundary. Predict the voltages at 646 and both terminal currents. The explicit line declaration overrides a commented geometry alternative. Preserve the entered length of 0.0568 miles and the full resistance and reactance matrices in ohms per mile. When explicit matrices set the runtime unit field to none, verify that the conversion factor remains one. Do not apply a second unit conversion. Read the actual shunt matrix because the file omits it. Report it in nF per matching unit. Convert all three matrices to SI per metre, with one mile equal to 1609.344 m. Split the capacitive admittance equally between both terminals.

The 646 load is model 2. At 4160 V it consumes 230 kW and 132 kvar. Multiply both by the squared per-unit magnitude of the B to C voltage. No neutral conductor or additional load is connected at 646. This comparison checks the lateral conditional on the upstream voltage. It cannot verify upstream controls, source regulation, neutral potentials, the whole feeder or an official IEEE solution.

## Original four-wire loop

[loop.dss](loop.dss) is an original synthetic 50 Hz example. Redirect it in a fresh session and require convergence. Read the sending voltages of Line.head as the boundary because the three sources have finite impedance. Use separate phase, neutral and earth nodes. Node zero is earth and the solid source neutral. Node four is the neutral elsewhere. At left, the reactor connects the neutral to earth through 0.46 + j0.05 Ω. The tie uses N, B, A, C order. All other lines use A, B, C, N. Keep every mutual term and both halves of each shunt. The three loads are constant complex power within the specified voltage range. The load rightBC is connected across B and C.

Compare the four complex currents and voltages at both ends of each line and the two terminals of each load. For the reactor, compare neutral voltage and current plus the equal and opposite earth current at zero potential. The sending source boundary is an input. Record the model and library version, binary hashes, input bytes, convergence settings and actual shunt matrix for reproducibility. DSS-Extensions and its language wrappers share an implementation. Their results cannot count as independent evidence of each other or of a specific EPRI executable.

## Whole IEEE feeder with supplied terminal admittances

Use the same file and final fixed-control solution. Record the DSS implementation, version and binary hashes. Check that capacitor Cap1 is open and Cap2 closed. As a second operating point, change the secondary taps of Reg1, Reg2 and Reg3 to 1.025, 1.05 and 1.03125 respectively. Keep the primary taps at unity, leave both capacitor states unchanged, solve again and require convergence. Re-export the matrices for each operating point.

For each of the twelve lines, five transformers, two capacitor banks and one voltage source, read the complex terminal admittance matrix (Yprim) in siemens, the ordered bus names and the conductor indices at each terminal. Keep repeated earth pins and every phase permutation. Index zero is the ideal common earth. Indices 1, 2 and 3 denote A, B and C. Keep the finite admittance of the closed switch and the exported leakage of the open capacitor. Evaluate the matrix on the ordered pin voltages and accumulate each pin current into its bus and conductor.

For the source, connect the three return pins of its passive matrix to a separate fixed internal bus. Set the phase magnitudes there to 115000/√3 V and the angles to 30°, −90° and −210° respectively. Compare sending-terminal currents and power at the external source bus. The internal bus supplies the source impedance losses too. Its pin voltages cannot be compared directly to the exported grounded return voltages.

Model the fifteen demands separately from the passive matrices. Use the specified complex powers and terminal pairs. Split the balanced delta at bus 671 equally across AB, BC and CA. Keep BC at 646 and CA at 692. Use 4160 V per phase pair, 277 V per grounded leg at 634 and 2400 V for the other grounded legs. In the 0.95 to 1.05 per-unit range, models 1, 2 and 5 scale nominal complex power by 1, squared voltage magnitude and voltage magnitude respectively, with magnitudes in per unit. Below 0.5 per unit use nominal impedance. Between 0.5 and 0.95 interpolate the complex current in the leg voltage reference frame between the two boundary values. Above 1.05 use the impedance implied by the upper boundary.

For intermediate checks use the measured sending voltages at 632 for the 645–646 branch, then at RG60 for the downstream distribution circuit. For the complete feeder use only the internal voltage declaration. Check signed complex voltages, currents, per-terminal powers, bus current balance and total complex power. Keep raw discrepancies visible. Subtracting nearly equal voltages across a 10⁷ S switch amplifies voltage rounding into microampere current differences. Source angle conversion can also affect small residuals.

This procedure compares the solution of a circuit with supplied parameters and frozen controls. It does not independently validate the conductor geometry, transformer parameters, control sequence, an official IEEE solution or a general DSS importer.

## Open the fixed-control project in Studio

Copy [IEEE13_Assets.aimora.yaml](IEEE13_Assets.aimora.yaml) and [the accompanying notices](IEEE13_Assets.NOTICE.txt) into a writable directory and open the project in Studio. The project already contains the engineering inputs. Opening and editing require no DSS installation. Running the study requires a compatible solver. The original DSS file and simulator binaries are excluded.

## Rebuild the input locally

Use a workspace with the terminal-network Project and Service readers installed. This conversion is specific to the pinned file above. The converter reads a local copy of that file, checks its SHA-256 and uses a separately installed DSS C-API library. It does not download software. Run the following from the workspace root with a new directory as the final argument.

```sh
julia --startup-file=no --project=AIMORAPlatform/AIMORAService \
  AIMORAResources/references/distribution/build_fixed_feeder.jl \
  /path/to/IEEE13_Assets.dss /path/to/libdss_capi.so ./fixed-feeder
```

The converter currently accepts one Linux x86-64 build. Its C-API version string reports DEV, unknown revision, FPC 3.2.2, build 20260813170722. The SHA-256 of libdss_capi.so is `b519c7f6e60585f5c0f18c7b03a168cbefdb433b63e8562a1b1f2b56347ff6d9`. Its sibling libklusolvex.so must match `39b5efc90a7be232b817690a82139cbafc3733c76244f19a151de3c29c6b0639`. A version label alone cannot identify these builds. Neither library is included. Use a fresh process with trusted libraries. The converter disables external commands, directory changes, editors and forms before redirecting an isolated copy of the input. The reviewed deck declares the circuit, calculates voltage bases, solves, fixes the taps, disables control and solves again. Its bus coordinate import is commented out.

The generated `feeder.aimora.yaml` corresponds to `IEEE13_Assets.aimora.yaml` above. Keep `feeder.aimora.yaml` and `IEEE13_Assets.NOTICE.txt` together. The schematic uses a new layout, an internal source, the ordered passive matrices from both fixed states, and 17 demand legs. The Base and Peak demand fields start equal. The two tap settings are independent of demand scenario. No solved voltages, currents or powers are imported. The open capacitor retains the exported residual admittance. The closed 671–692 link has finite conductance.

Open the project in Studio with a compatible unbalanced solver. Choose Base and run the phase-domain study. Select a terminal row to locate its equipment. The drawing shows first-end phase magnitudes and signed active power into each device. The table retains both ends and earth returns. Change the fixed secondary ratios of Reg1 and Reg3 to 1.025 and 1.03125 in the Inspector, keep Reg2 at 1.05 and rerun. Opening the 671–692 link removes the supply to loads at 692 and 675. Reclose it before rerunning. The stored matrices support only the supplied settings. The project does not simulate automatic regulation.
