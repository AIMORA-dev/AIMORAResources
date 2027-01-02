# Review an AI proposal in Studio

Use this procedure to review one annotation or one balanced load change in an open project. Studio shows the suggestion before you decide whether to apply it. Saving remains a separate action.

## Requirements

- [Install aimora-studio](ai-assistants.md) in a local assistant workspace.
- Sign in to a compatible Studio build with **Tools → Review AI proposal** and a connected AIMORA Service. Desktop installer distribution remains on hold.
- Studio and the assistant must use the same local temporary directory. A browser chat or a remote development container may be unable to read the folder.
- For a load change, open a writable balanced feeder with nominal load preview available. Start with a separate copy of the [400 V feeder project](https://github.com/AIMORA-dev/AIMORAResources/blob/c70646d63ce8dad9692d0cf338ac888858f6073d/AIMORACases/examples/core/balanced_feeder/feeder.aimora.yaml). Download the raw file.

## Change the Base demand of L35

The feeder has two operating points. Change the total three-phase demand of L35 in Base and keep Peak unchanged.

| Operating point | Before | Expected after applying |
|:--|--:|--:|
| Base | 35 kW, 15 kvar | 45 kW, 18 kvar |
| Peak | 60 kW, 25 kvar | 60 kW, 25 kvar |

1. Open the copy in Studio. Choose **Tools → Review AI proposal**.
2. Select **L35** in **Base**. Check the existing demand against the first row above. If it differs, check your project revision before continuing.
3. Review the visible corners, view, revision and selected values. Click **Start local review**. Keep the dialog open.
4. Copy the review folder path into a trusted local assistant and include the request below.

> Use aimora-studio to inspect this review folder. Confirm L35, Base, 35 kW and 15 kvar. If all four match, propose 45 kW and 18 kvar. Stop after submitting the proposal.

5. In Studio, choose **Review demand**. Confirm that the proposed values are three-phase totals. Positive kvar represents inductive demand. Check the nominal calculation against the selected load and bus.
6. Choose **Apply** to accept or **Cancel** to keep the current values. Verify both operating points in the load editor. Inspect any manually typed ratings on the drawing. Use Undo if needed.
7. Save the copy, close it and reopen it. Confirm the Base and Peak values again. A new network solution requires a separately authorized study.

The nominal preview uses the connected bus rating. It cannot establish the operating voltage, cable loading or network losses. Recalculate affected studies before relying on prior results.

## Add a drawing annotation

Open a new review and select **Drawing annotation**. Identify the desired location in drawing units. Give the assistant the temporary folder path and a request such as the following.

> Inspect the review. Propose a rectangle with opposite corners (10, 20) and (80, 60). Stop if the location is outside the visible view.

Inspect the overview and dashed detail before choosing **Apply annotation**. Check labels, conductors and equipment clearances. A line or rectangle creates no electrical connection. Use a fresh review for each additional change.

## Command reference

Run these commands from the installed skill directory. Replace `REVIEW_FOLDER` with the exact path Studio displays. On Windows, use `py -3` in place of `python3`.

### Inspect the selected target

```text
python3 -I scripts/propose.py "REVIEW_FOLDER" inspect
```

Check the returned view, revision, visible corners and selected load against your request. Keep the returned `stamp` for this review only. In the following examples, replace `REVIEW_STAMP` with its exact value. Submit **one** proposal per review.

### Change the demand of L35 in Base

Continue only if inspection shows L35 in Base at 35 kW and 15 kvar. The following command requests 45 kW and 18 kvar. If Studio shows Peak, cancel and start a new review for Base. Never change the target to match an unintended selection.

```text
python3 -I scripts/propose.py "REVIEW_FOLDER" demand 45 18 --expect "REVIEW_STAMP" --load L35 --scenario Base
```

### Draw a line or rectangle

Start a separate **Drawing annotation** review and inspect it first. Choose one command. Check that the endpoints are visible and the annotation leaves room for labels and conductors.

```text
python3 -I scripts/propose.py "REVIEW_FOLDER" line 10 20 80 20 --expect "REVIEW_STAMP"
python3 -I scripts/propose.py "REVIEW_FOLDER" rectangle 10 20 80 60 --expect "REVIEW_STAMP"
```

If the stamp, selection or coordinates are rejected, stop and inspect a new review. Keep all checks enabled. If inspection returns no stamp, update the installed skill before continuing.

| Argument | Meaning |
|:--|:--|
| `--expect` | Stamp for the exact inspected context. A changed context requires a new inspection. |
| `--load` and `--scenario` | Requested load ID and operating point. For demand, supply both with the stamp. |
| demand | Active kW followed by reactive kvar. Use decimal notation. Active demand must be nonnegative. |
| line | Two distinct endpoints in the order x1, y1, x2, y2. |
| rectangle | Two opposite corners with nonzero width and height. |
| Coordinates | Integers in drawing units between −1000000 and 1000000. |

A successful submission confirms delivery to the review folder. Only Studio can confirm that the edit took effect.

## Troubleshooting

| Symptom | Action |
|:--|:--|
| Review action missing | Check your build. Use the [saved-project workflow](https://github.com/AIMORA-dev/AIMORASkills/blob/main/skills/aimora-studio/references/commands.md) if the action is unavailable. |
| Only annotations appear | Check that the project is editable and supports balanced loads, Base and Peak, and nominal calculation previews. |
| Review folder rejected | Verify that both processes run as the same user and share a temporary root. Keep the existing file permissions. |
| Review expired or already used | Start a new review. The waiting period is five minutes. Review time continues after receipt without that deadline. |
| View or revision changed | Reopen the review and check the new values. Discard the previous proposal. |
| No nominal calculation | Check Service availability and the selected load. Stop if the calculation cannot be verified. |

### If the temporary folders differ

Check the parent directory of the review path Studio displays. Start your local assistant from a terminal configured to use that same trusted temporary root for this session. On macOS or Linux, set `TMPDIR`. On Windows, set both `TEMP` and `TMP`. Use the parent directory, never the temporary review folder itself. Start a new review. If your assistant is isolated by a sandbox, use the saved-project workflow and retain the sandbox restrictions.

## Data handling

The review folder contains a one-time identifier and the selected context. It excludes the full project, sign-in credentials and activation files. Studio removes the folder on receipt or normal exit from the review. Store no other files there. Check your assistant provider's data policy before sharing engineering values.

[AI assistants](ai-assistants.md) · [Solver and license](solver-reference.md) · [Studio project grammar](https://github.com/AIMORA-dev/AIMORASkills/blob/main/skills/aimora-studio/references/project-rules.md)
