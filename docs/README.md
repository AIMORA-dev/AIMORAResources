# AIMORA Documentation

This directory builds the [AIMORA engineering manual](https://aimora-dev.github.io/AIMORAResources/). Start with [network study setup](src/getting-started.md), then use the [study guide](src/study-reference.md) to check model availability and limits.

[Worked examples](https://aimora-dev.github.io/AIMORAResources/example-catalog/) · [Search cases](https://aimora-dev.github.io/AIMORAResources/generated/case-library/) · [API reference](https://aimora-dev.github.io/AIMORAResources/api/)

The color selector in the main header follows your system by default. Choose **Light** or **Dark** to use the same setting throughout the website and manual. The settings menu also offers additional code themes.

On desktop, select **Hide chapters** for full-width plots and tables. Select **Show chapters** to restore navigation. Long articles also show section links on wide displays.

The documentation consumes an external `AIMORA.jl` checkout through `AIMORA_DOCS_ENGINE_PATH` or a sibling directory. It does not duplicate public packages as nested submodules.

## Structure

```text
src/                  public Markdown documentation
src/assets/           AIMORA styles, page navigation and case filters
worked_examples.jl    downloadable lessons and expected results
case_library.jl       searchable index from the case catalog
pack_examples.py      offline lesson archive
make.jl               Documenter build entrypoint
check.jl              links, structure, API, and publication-boundary checks
Makefile              local check and build commands
```

## Local build

```bash
git clone https://github.com/AIMORA-dev/AIMORAResources.git
git clone https://github.com/AIMORA-dev/AIMORA.jl.git
cd AIMORAResources/docs
julia --project=. -e 'using Pkg; Pkg.instantiate()'
make check
make build
```

Open `build/index.html`. The build runs the lesson scripts. To also create the downloadable ZIP, run `python3 pack_examples.py` after the build. GitHub Actions performs both steps before deployment.

Place both clones in the same parent directory, or set `AIMORA_DOCS_ENGINE_PATH` explicitly. Only public repositories and public product information are inputs to this website. Internal source, repository names, paths, validation records, and development instructions are rejected by `check.jl`.

## Licence

This repository's AIMORA-authored content is distributed under the PolyForm Noncommercial License 1.0.0. Research, education, personal study, public-interest noncommercial use, and other purposes permitted by that licence are free; commercial use requires a separate written agreement with Ahmed Elkholy. Contact AIMORA at https://aimora-access.ahmed-elkholy.workers.dev/contact. There is no licence key, activation, telemetry, or technical feature restriction. Clearly identified third-party material retains its own terms, and copies received under an earlier licence retain those prior grants.
