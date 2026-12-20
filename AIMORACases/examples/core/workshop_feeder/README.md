# Workshop supply

Open a writable copy of `workshop.aimora.yaml` in Studio. Select **Run Unbalanced Power Flow** and choose Base or Peak. A compatible phase-domain solver is required for a study. The saved project itself opens without a solver.

The synthetic source supplies 230 V RMS phase to neutral at 50 Hz. The sending neutral is solidly grounded. The workshop neutral returns through the fourth overhead wire and has no local earth bond. The 160 m span has a 20 A rating on each phase. Its neutral rating is unknown.

| Load | Connection | Base W | Base var | Peak W | Peak var |
| --- | --- | ---: | ---: | ---: | ---: |
| lights | A–N | 3600 | 540 | 5400 | 810 |
| machine | B–C | 5100 | 1900 | 6100 | 2200 |

Both loads absorb constant power. The equipment names identify the loads. No rotating-machine dynamics are represented. The terminal table shows earth-referenced voltage and inward current as signed RMS phasors. Sum the powers of both terminals on a load to recover its demand. A missing rating leaves the corresponding loading percentage unknown. Voltage unbalance uses the negative-to-positive sequence magnitude ratio in percent for ABC phase order.

Select a terminal row and press Return to locate the equipment. Use **Edit Leg Demand** to change the Base demand of lights to 4200 W and 630 var. Run Base again and compare with Peak. Save and reopen the project to verify the edited demand. Run the study again before printing the sheet because operating results are specific to the current revision and scenario.

## Change a connection

Choose **Edit Leg Demand** and select Base and lights. Check the saved A–N connection at the shop bus. To edit demand alone, keep the existing connection. To move the load to another phase, choose C–N under **Both scenarios** and select **Reconnect and apply**. Base and Peak now share that physical connection. Only Base receives the demand you entered. The wire stays on the same bus. Check the changed caption, run both cases and inspect the signed C and N terminal values. Undo restores the previous pair and demand in one edit.

A project without a bound connection caption allows demand changes only. A drawing label alone never rewires the load.
