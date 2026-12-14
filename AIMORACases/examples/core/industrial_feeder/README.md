# Pump station distribution

Open [pump_station.aimora.yaml](pump_station.aimora.yaml) in AIMORAStudio with a configured local AIMORAService. Work on a copy if you want to keep the original issue. The project opens on the incoming supply. Use **View → Drawing Views** to switch between the two editable models and their paper sheets.

Follow Q01 to the 11 kV bus, Q11 to the 630 kVA transformer and Q22 to the panel feeder. The arrow at 01/F4 continues at 02/A4. W21 appears in both models as one cable with the same two terminals and an 85 m specified length. Select **W21** in the Project Browser, then choose **View → Drawing Views → Panel LP-2 outgoing ways · model** and select **W21** there. The arrows are printed references. Edit **Designator** in the Inspector and check the other model. Moving the symbol changes its drawing and leads. It leaves the specified cable length unchanged.

Use **Output → Export Sheet Set as PDF** and choose monochrome to issue the pair. Check the revision and the two continuation tags before sharing.

Select **T01** to inspect its 11 kV and 0.4 kV winding ratings and 0.63 MVA per winding. Both rated currents are unknown. The two-winding test model requires the winding pair, tap positions, reference power and short-circuit impedance. Enter a per-unit ratio such as `0.05` or append a percent sign as in `5%`. A three-winding model adds an open tertiary terminal. Supply its voltage and rating before applying. Clear incompatible test values before switching. Select **M01** to edit the motor’s 30,000 W rated output.

Select **L12** on the overview or **L31** on LP-2. The basic static load has one three-phase supply and no assigned ratings. Choose **Static load with nameplate** to record line-to-line RMS voltage in kV, frequency in Hz and total three-phase active input in W. Positive input means power absorbed. No reactive demand, power factor or study behavior follows from this entry.

Use **Model** on **Q01** for an open breaker with line voltage in kV and continuous current in A. **W21** accepts conductor-to-earth and conductor-to-conductor RMS voltages independently in kV. Its physical length stays at 85 m unless edited. The cage choice for **M01** requires line voltage and frequency in addition to the existing shaft output. The example leaves rotor construction and these ratings unknown. Enter values only when available. Clear incompatible fields before switching back or use **Undo** to reverse the whole edit.

This is an original, isolated training drawing. All breakers are depicted open. Bus strokes and panel annotations are drafting graphics. Equipment records store drawing connections and user-entered nameplate data. No protection response, motor dynamics, transformer performance, power flow or live operating state is represented. The project has no study realization.

## Rebuild and check

Run from the workspace root with a configured Service environment. Give the builder a new destination file.

```sh
julia --startup-file=no --project=AIMORAPlatform/AIMORAService AIMORAResources/AIMORACases/examples/core/industrial_feeder/build.jl station.aimora.yaml
julia --startup-file=no --project=AIMORAPlatform/AIMORAService AIMORAResources/AIMORACases/examples/core/industrial_feeder/verify.jl
```

The check uses a temporary copy of the supplied project.

## Draw the lighting way from blank

Create a new compact circuit drawing. In **Equipment Library**, search for a busbar, two circuit breakers, a power cable and a static load. Place them with room for captions on the right. Use **Rotate 90 Degrees** once on the breakers and cable and twice on the load so its terminal faces up. In the Inspector, set the designators to LP-2, Q31, Q35 SPARE, W31 and L31 Lighting. Set **Cable length (m)** to 35 and apply the edit.

With **Wire**, start at the busbar’s right pin, click a bend above Q31 and finish at Q31’s incoming pin. Start a wire at Q35’s incoming pin, click a bend above it and finish on the junction above Q31. Leave Q35’s outgoing pin open. Connect Q31 to W31 and W31 to L31. Select the conductors on either side of the junction to inspect the shared node.

This exercise uses the single bus terminal. The compact circuit has no supported study for these devices.

## Connect two ways to a busbar span

On a blank circuit or in a clear area of LP-2, type **busbar span** on the canvas and press Enter. Use **Wire** to connect **tap1** to the first incoming terminal and **tap5** to the second. Select the bar and check the common node in the Inspector. The middle three taps stay open. Crossing the bar between taps creates no connection.

Use **Scale** with the centre tap as the pivot and a factor of **1.5** to spread out the ways. Check the lead endpoints after resizing and reopening. The five positions scale together. The original feeder’s drawn bus strokes remain separate from this new equipment.
