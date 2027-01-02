# Use AIMORA with an AI assistant

Use [AIMORA Skills](https://github.com/AIMORA-dev/AIMORASkills) to search cases, prepare inputs or review a Studio drawing. Each skill gives your assistant a specific procedure and identifies the AIMORA files it should use.

[AIMORA Skills guide](https://aimora-dev.github.io/ai/) · [Review a Studio proposal](ai-studio.md) · [Source and license](https://github.com/AIMORA-dev/AIMORASkills)

## Install in one workspace

Use Git and Python 3.9 or later. Open a terminal in the working folder where you use your assistant. Choose a directory **outside** any AIMORA project package. For example, keep your feeder in a subdirectory and install skills in the parent workspace.

The skills use the [PolyForm Noncommercial 1.0.0 license](https://github.com/AIMORA-dev/AIMORASkills/blob/main/LICENSE). For commercial use, [contact AIMORA Center](https://aimora-access.ahmelkholy.workers.dev/contact).

Clone the public repository once. Review the instructions and scripts before installation.

```text
git clone https://github.com/AIMORA-dev/AIMORASkills.git
```

Choose the command for your client. On Windows, replace `python3` with `py -3`.

### Codex

```text
python3 AIMORASkills/tools/install.py codex
```

### Claude Code

```text
python3 AIMORASkills/tools/install.py claude
```

The installer copies the four skills into `.agents/skills/` for Codex or `.claude/skills/` for Claude Code. To install just one, append its folder name to the command. If the destination already exists, preserve local changes and review the new version before replacing your existing copy. Restart the assistant in that workspace.

## Verify the installation

For Codex, run this from the same directory. For Claude Code, substitute `.claude` for `.agents`.

```text
python3 .agents/skills/aimora-cases/scripts/cases.py find 0007
```

Expect one matching ID, `classic_case0007_capacitor_bank_recovery_voltage`. The output says `Licensed` because running this network study requires approved access. The final `true` means archived samples are available to inspect offline. No sign-in or solver is needed for this lookup.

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

## Prepare transformer inputs

> Use aimora-study to prepare a two-winding transformer calculation. The ratings are 132/33 kV and 100 MVA. List missing test values before writing code.

The voltage and rating alone do not determine the winding parameters. Supply the short-circuit impedance in percent, measured load loss in kW, magnetizing current in percent and their respective test bases. Check that the input order matches the winding order. Follow [Calculate transformer parameters](getting-started.md#Calculate-transformer-parameters) for a runnable example. Ask the assistant to distinguish unexecuted code from actual output.

## Review a drawing

For a project already open in Studio, follow [Review a Studio proposal](ai-studio.md). For a saved file, follow the procedure below.

The saved-file workflow operates on exported projects with the [development tools](https://github.com/AIMORA-dev/AIMORASkills/tree/main/skills/aimora-studio). It needs Julia and the specified public package revisions. Select the compact project file or the folder containing `project.aimora.yaml`. Ask for a view and object ID before requesting an edit.

Review the new copy in Studio. Check labels, crossings and terminal positions. Keep the original folder with its scripts, data and results. The exported drawing project omits ancillary files.

## Read execution status

| Recorded status | Meaning |
|:--|:--|
| Public run passed | A previous public run passed at a recorded revision. Check compatibility before rerunning. |
| Licensed | A production run requires appropriate access. Existing samples may still be available. |
| Script unavailable | The recorded inventory could not execute the script. Its source may still exist. |
| Source only | Inspect the supplied material. Execution has not been established by the inventory. |

## Before running a study

Inspect generated code, units and model assumptions. Share only information permitted by your organization's data policy. Keep credentials and activation files out of chat. The skills grant no execution rights.

[Prepare a study](prepare-study.md) · [What you can run](generated/availability.md) · [Solver and license](solver-reference.md)
