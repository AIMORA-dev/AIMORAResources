# Use AIMORA with an AI assistant

Use [AIMORA Skills](https://github.com/AIMORA-dev/AIMORASkills) to search cases, prepare inputs or review a Studio drawing. Each skill gives your assistant a specific procedure and identifies the AIMORA files it should use.

## Add skills to a workspace

1. Download the [skills repository](https://github.com/AIMORA-dev/AIMORASkills) and review the instructions and scripts.
2. In your working repository, place the complete skill folders under `.agents/skills/` for Codex or `.claude/skills/` for Claude Code. Keep them outside any AIMORA project package.
3. Start a new session. Select **aimora-cases** and try the question below. This example needs Python 3 and uses bundled data.

## Find the highest recorded voltage

> In case 0007, when does the magnitude of the voltage across pole C reach its largest recorded value? Give the signed value, the other close crest and the source file.

The largest sample is **+2.51503658046 pu at 44.45 ms**. An earlier crest reaches +2.51503000073 pu at 11.10 ms. Rounded to three decimals, both read 2.515 pu. Keep the original precision when selecting the largest sample.

[Open the switching record](https://aimora-dev.github.io/switching/) to inspect the trace. Samples are 50 μs apart. The voltage record alone cannot establish the instant of current interruption.

## Choose a task

| Skill | Try asking |
|:--|:--|
| aimora-cases | Show which transformer cases have recorded samples and which require licensed execution. |
| aimora-study | Prepare a winding calculation for a 132/33 kV transformer. List the missing test data before writing the script. |
| aimora-studio | Inspect the feeder overview. Move the legend on a separate copy and verify that the electrical connections are unchanged. |
| aimora-access | Explain which parts of my workflow need an account or a license. |

## Review a drawing

The Studio skill works on saved projects with the [development tools](https://github.com/AIMORA-dev/AIMORASkills/tree/main/skills/aimora-studio). It needs Julia and the specified public package revisions. Select the compact project file or the folder containing `project.aimora.yaml`. Ask for a view and object ID before requesting an edit.

Review the new copy in Studio. Check labels, crossings and terminal positions. Keep the original folder with its scripts, data and results. The exported drawing project omits ancillary files.

## Before running a study

Inspect generated code, units and model assumptions. Share only information permitted by your organization's data policy. Keep credentials and activation files out of chat. The skills grant no execution rights.

[Prepare a study](prepare-study.md) · [What you can run](generated/availability.md) · [Solver and license](solver-reference.md)
