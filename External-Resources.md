# External Resources

**Tier:** [Beginner](Tier-Legend)

Curated links to learning material, community Q&A, and adjacent projects.

## Try qsv in your browser

- **[qsv.dathere.com](https://qsv.dathere.com)** — run qsv against a sample CSV in your browser. No install required.

## Interactive lessons

- **[100.dathere.com](https://100.dathere.com)** — interactive lessons and exercises. Progressive — start at lesson 1, work your way up.
- **[100.dathere.com exercises-setup](https://100.dathere.com/exercises-setup.html#optional-set-up-qsv-completions)** — set up shell completion for the exercises.

## Conference talks (slides)

- **[NYC School of Data 2026](https://docs.google.com/presentation/d/e/2PACX-1vTobPFucA1QO6u8dF3CyHjOctoom1DBmgQF558I_gx5e8cWPr0HLvJISvoaZyCMwLZZdDHlhK2cil0o/pub?start=false&loop=false&delayms=5000)** — most recent qsv overview
- **[csv,conf,v9](https://docs.google.com/presentation/d/1j-S0q5gqR8agsqIPBVXabGEntMlc4FDTwb4r-v8-9tA/edit?usp=sharing)**
- **[PyCon US 2025](https://docs.google.com/presentation/d/e/2PACX-1vRKFnU0Hm8oDrtCYbxcf96kHVsPcoLU05jPVNYaAs09D05gPMWDJ96q_4_zgUvadGro4deohisy-XtY/pub?start=false&loop=false&delayms=3000)**
- **[csv,conf,v8](https://docs.google.com/presentation/d/10T_3MyIqS5UsKxJaOY7Ktrd-GfhJelQImlE_qYmtuis/edit#slide=id.g2e0f1e7aa0e_0_62)**
- **[NYC School of Data 2022](https://docs.google.com/presentation/d/e/2PACX-1vQ12ndZL--gkz0HLQRaxqsNOwzddkv1iUKB3sq661yA77OPlAsmHJHpjaqt9s9QEf73VqMfb0cv4jHU/pub?start=false&loop=false&delayms=3000)** — the introductory talk

## datHere blog series — "Have we achieved ACI?"

A four-part series exploring AI-augmented Civic Intelligence with qsv at the center:

1. **[The People's API is finally here](https://dathere.com/2026/01/the-peoples-api-is-finally-here/)** (Jan 2026)
2. **[NYC Snow Analysis 2010–2026 with Claude Cowork](https://dathere.github.io/NYC-Snow-Analysis-2010-2026-Claude-Cowork/)**
3. **[NYC Housing Policy SOD 2026](https://dathere.github.io/peoples-api-demos/NYC-Housing-Policy-SOD2026/)**
4. **[Data Schematic: A Neuro-symbolic, Visual, Story-telling Data Explorer/Dictionary](https://dathere.com/2026/08/data-schematic-a-neuro-symbolic-visual-story-telling-data-explorer-dictionary/)** (Aug 2026) — reimagining data dictionaries in the age of AI; see [`viz smart`](Visualization#viz-smart--the-data-schematic)

These walk through real analyses using qsv + Claude Cowork end-to-end. Excellent reading if you're new to the AI-augmented workflow.

## Canonical docs (in the qsv repo)

- **[`/docs/whirlwind_tour.md`](https://github.com/dathere/qsv/blob/master/docs/whirlwind_tour.md)** — the original hands-on guided tour through `wcp.csv`
- **[`/docs/PERFORMANCE.md`](https://github.com/dathere/qsv/blob/master/docs/PERFORMANCE.md)** — performance tuning
- **[`/docs/BENCHMARKS.md`](https://github.com/dathere/qsv/blob/master/docs/BENCHMARKS.md)** — benchmark methodology
- **[`/docs/STATS_DEFINITIONS.md`](https://github.com/dathere/qsv/blob/master/docs/STATS_DEFINITIONS.md)** — every stats metric defined
- **[`/docs/ENVIRONMENT_VARIABLES.md`](https://github.com/dathere/qsv/blob/master/docs/ENVIRONMENT_VARIABLES.md)** — every env var
- **[`/docs/Validate.md`](https://github.com/dathere/qsv/blob/master/docs/Validate.md)** — JSON Schema validation deep-dive
- **[`/docs/Fetch.md`](https://github.com/dathere/qsv/blob/master/docs/Fetch.md)** — HTTP fetching deep-dive
- **[`/docs/Describegpt.md`](https://github.com/dathere/qsv/blob/master/docs/Describegpt.md)** — describegpt deep-dive
- **[`/docs/INTERPRETERS.md`](https://github.com/dathere/qsv/blob/master/docs/INTERPRETERS.md)** — Luau / Python integration

## Live benchmark dashboard

- **[qsv.dathere.com/benchmarks](https://qsv.dathere.com/benchmarks)** — live benchmark results across qsv versions, hardware, and workloads. The numbers cited in `docs/BENCHMARKS.md` and across this wiki link here.

## Community

- **[GitHub Discussions](https://github.com/dathere/qsv/discussions)** — Q&A, FAQ, announcements, show-and-tell
  - [FAQ category](https://github.com/dathere/qsv/discussions/categories/faq) — the evolving canonical Q&A
  - [Q&A category](https://github.com/dathere/qsv/discussions/categories/q-a) — ask anything
  - [Show & Tell](https://github.com/dathere/qsv/discussions/categories/show-and-tell) — share your workflows
  - [Ideas](https://github.com/dathere/qsv/discussions/categories/ideas) — feature requests
- **[GitHub Issues](https://github.com/dathere/qsv/issues)** — confirmed bugs only

## Adjacent projects

### datHere ecosystem

- **[qsv pro](https://qsvpro.dathere.com)** — desktop GUI companion
- **[qsv-recipes](https://github.com/dathere/qsv-recipes)** — community Luau scripts (ISBN, unemployment, stemming, geographic, time-series, …)
- **[qsv-lookup-tables](https://github.com/dathere/qsv-lookup-tables)** — curated reference CSVs accessible via the `dathere://` URL scheme
- **[qsv-cookiecutter](https://github.com/dathere/qsv-cookiecutter)** — project scaffold for qsv-based pipelines
- **[DataPusher+](https://github.com/dathere/datapusher-plus)** — CKAN extension powered by `qsvdp`

### Notebooks

- **[contrib/notebooks/](https://github.com/dathere/qsv/tree/master/contrib/notebooks)** — Jupyter / Colab notebooks
  - `qsv-colab-quickstart.ipynb`
  - `Whirlwindtour.ipynb`
  - `intro-to-count.ipynb`
  - `qsv_benchmark.ipynb`

### Packaging

- **[repology](https://repology.org/project/qsv/versions)** — packaging status across 30+ Linux distros and package managers
- **[crates.io: qsv](https://crates.io/crates/qsv)** — Cargo package page
- **[Homebrew formula](https://formulae.brew.sh/formula/qsv#default)** — `brew install qsv`
- **[Arch packages](https://archlinux.org/packages/extra/x86_64/qsv/)** — `pacman -S qsv`
- **[Scoop](https://scoop.sh/#/apps?q=qsv)** — `scoop install qsv`
- **[MacPorts](https://ports.macports.org/port/qsv/)** — `sudo port install qsv`
- **[conda-forge](https://anaconda.org/conda-forge/qsv)** — `conda install conda-forge::qsv`
- **[Nixpkgs](https://search.nixos.org/packages?channel=unstable&show=qsv)** — `nix-shell -p qsv`
- **[Mise](https://mise.jdx.dev)** — `mise use -g qsv@latest`
- **[Void Linux](https://voidlinux.org/packages/?arch=x86_64&q=qsv)** — `sudo xbps-install qsv`

### Underlying libraries (worth knowing)

- **[Polars](https://pola.rs)** — vectorized query engine; powers `sqlp`, `joinp`, `pivotp`
- **[csvlens](https://github.com/YS-L/csvlens)** — TUI viewer; powers `lens`
- **[jaq](https://github.com/01mf02/jaq)** — jq-clone JSON query; powers `fetch --jaq`
- **[MiniJinja](https://docs.rs/minijinja/latest/minijinja/)** — Jinja2 templating; powers `template`, `fetchpost --payload-tpl`, `describegpt` prompts
- **[Geonames](https://www.geonames.org/)** — places gazetteer; powers `geocode`
- **[MaxMind GeoLite2](https://www.maxmind.com/en/geolite-free-ip-geolocation-data)** — IP geolocation; powers `geocode iplookup`
- **[BLAKE3](https://github.com/BLAKE3-team/BLAKE3/)** — cryptographic hash; powers `blake3`
- **[jsonschema-rs](https://github.com/Stranger6667/jsonschema-rs)** — fastest Rust JSON Schema validator; powers `validate`
- **[Apache DataSketches](https://datasketches.apache.org/)** — approximate algorithms; powers `--cardinality-method approx` / `--quantile-method approx` / `--sketch-method frequent_items`
- **[Pragmastat](https://pragmastat.dev/)** — robust statistics library; powers `pragmastat`

### Works well with

- **[squidmaps](https://squidmaps.io)** — free browser map maker for shareable, embeddable maps. It imports CSVs with `latitude`/`longitude` columns and GeoJSON, but doesn't geocode, so prepare the data with `geocode` and `geoconvert`. See [Recipe: Map a CSV with squidmaps](Recipe-Map-with-squidmaps)

## Cited in academic / industry work

- **[Zenodo DOI](https://doi.org/10.5281/zenodo.17851335)** — cite qsv in publications
- **[FOSSA license report](https://app.fossa.com/projects/git%2Bgithub.com%2Fjqnatividad%2Fqsv)** — license / dependency audit
- **[DeepWiki: dathere/qsv](https://deepwiki.com/dathere/qsv)** — AI-generated overview of the codebase

## Sponsor / support

If qsv saves you time, consider [sponsoring datHere](https://github.com/sponsors/jqnatividad) — that's what keeps development active.

## See also

- [Home](Home)
- [FAQ](FAQ)
- [Comparison vs others](Comparison)
- [Why qsv?](Why-qsv)
- [Integrations](Integrations)
- [Contributing to the Wiki](Contributing-to-the-Wiki)
