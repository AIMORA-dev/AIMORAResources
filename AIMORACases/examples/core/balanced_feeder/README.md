# Balanced 400 V feeder

Open a writable copy of [feeder.aimora.yaml](feeder.aimora.yaml) in Studio with a configured local Service. Running power flow requires a compatible registered solver. The [Pump Station](../industrial_feeder/README.md) is a separate training drawing with open switches.

## Compare two operating points

1. Choose **Run Balanced Power Flow**, select **Base** and run it. Check the scenario and revision above the results. **Buses** shows line-to-line RMS voltages and phase angles. **Terminals** gives line current and total three-phase power. Positive power enters the equipment. The supplying grid therefore has negative active power.
2. Select W21 under **Loading and losses** and press Enter. In **View → Drawing Views**, follow W21 from 01/F4 to 02/A4. Both sheets refer to the same 85 m cable. The first shows its sending terminal and the second shows its receiving terminal at LP-2. Add the signed terminal powers to check the branch losses, allowing for display rounding.
3. Run **Peak**. Compare W21 loading and the voltage at the end of W35 with **Base**.
4. Choose **Edit Load Demand**, select **Base** and **L35**, enter 45 kW and 18 kvar, then apply. The previous result clears. Run **Base** again. The **Peak** demand for L35 stays at 60 kW and 25 kvar. Undo and redo change the demand as a pair.
5. Save and reopen the project. Choose the scenario again and run it before exporting with **Output → Export Sheet Set as PDF**. Check the scenario and revision on both sheets.

## Check an open outgoing way

On the LP-2 model sheet, select **Q35** in the project browser. In the Inspector, change **Model** to **Open breaker with nameplate** and choose **Apply**. The cable and load stay wired and the previous operating point clears. Choose **Run Balanced Power Flow** and try both scenarios. The dialog identifies the open branch and the two buses without a supply, `bus.w35` and `bus.load35`. Run is disabled in this state.

Select **Closed breaker with nameplate** and apply the change. Run the desired scenario again to refresh the drawing and table. Changing the contact state does not reset the load demand or the breaker rating.

## Supplied data

The synthetic network uses balanced ABC positive sequence at 50 Hz and a 0.63 MVA three-phase base. GRID01 fixes the 11 kV bus at 1 pu and 0°. T01 is an 11/0.4 kV, 0.63 MVA Yy0 transformer at nominal tap. Its primary–secondary short-circuit test at 75 °C and 0.63 MVA specifies 6.3 kW corrected load loss and an inductive impedance magnitude of 0.04609772228646444 pu. The equivalent series resistance and reactance are 0.01 and 0.045 pu on the rated bases.

| Way | Closed ideal breaker | Cable | Length | R1 at 75 °C | X1 | Cable rating |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| Incoming to LP-2 | Q21, 400 A | W21 | 85 m | 0.125 Ω/km | 0.080 Ω/km | 350 A |
| Outgoing from LP-2 | Q35, 160 A | W35 | 35 m | 0.320 Ω/km | 0.085 Ω/km | 145 A |

| Constant-power demand | Base kW | Base kvar | Peak kW | Peak kvar |
| --- | ---: | ---: | ---: | ---: |
| L21 at LP-2 | 90 | 30 | 125 | 45 |
| L35 beyond W35 | 35 | 15 | 60 | 25 |

Positive reactive demand is inductive. Each cable is one series circuit with supplied per-phase impedance and current rating. Drawing length does not determine electrical length. Opening Q35 disconnects L35 and prevents a supplied operating point. Restore the closed breaker before running both loads.

This radial calculation excludes cable shunts, thermal rating calculations, transformer excitation, core loss, neutral and earth paths, faults, protection and switching transients. The example uses specified data. It does not derive cable construction, grounding or test values from a drawing.

## Rebuild

Run from the workspace root with a configured Service environment and a new destination file.

```sh
julia --startup-file=no --project=AIMORAPlatform/AIMORAService AIMORAResources/AIMORACases/examples/core/balanced_feeder/build.jl supply.aimora.yaml
```
