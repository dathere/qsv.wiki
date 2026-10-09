# qsv Wiki

> **qsv** is a blazing-fast, composable data-wrangling toolkit for CSV, TSV, SSV, Excel, JSON/JSONL, Parquet and more. 80 commands across five binary variants, and a single binary that fits in your toolbox.

**Latest release: [24.0.0](https://github.com/dathere/qsv/releases/tag/24.0.0) — the "Evidence Act" release** — ~160 commits since 23.0.1, and the theme is **evidence**: the plumbing that lets agencies build policy on data that is open, machine-readable and described in a public inventory. The inventory first: `profile` now emits **canonical DCAT-US v3** that passes data.gov's own validator, and [`--validate`](Metadata-Profiling#validation) asserts formats and is tested against GSA's 23 conformance fixtures. Then the evidence itself: one new command, **[`writestat`](Conversion-and-IO#writestat)**, writes CSV back out as SPSS, Stata or SAS transport, and [`readstat --dictionary`](Conversion-and-IO#a-data-dictionary-from-the-files-own-metadata) writes a JSON Schema data dictionary from the file's own labels and missing-value codes — so a SAS/Stata/SPSS file **round-trips with its metadata**, and `readstat` no longer drops user-defined missing values silently. [`moarstats`](Aggregation-and-Statistics#moarstats) grows from 56 to **73** measures, each checked against scipy (Jarque-Bera, the Bimodality Coefficient and kurtosis are corrected, so their values change). Every command now [describes itself](AI-and-Documentation#machine-readable-command-definitions) (`--help --format json|md`), `frequency` is 1.5–2× faster, the un-indexed `count` regression is fixed, and new Linux ARM64 musl and Windows ARM64 GNU prebuilts round out the [platforms](Installation). See the [full changelog](https://github.com/dathere/qsv/blob/master/CHANGELOG.md).

> [!IMPORTANT]
> **24.0.0 breaking changes.** Its x86_64 prebuilts **require AVX2** (all variants except `qsvdp`) — don't `qsv --update` on an older CPU ([check first](Installation#sigill-illegal-instruction-on-x86_64)). The `profile` DCAT-US v3 projection switched to [canonical unprefixed keys](Metadata-Profiling#choosing-a-profile). Some [`sqlp` queries](SQL-and-Polars#sqlp) change behavior after the Polars bump. Several `moarstats --advanced` values change ([Aggregation & Statistics](Aggregation-and-Statistics#moarstats)). Pages flag each one with its 24.0.0 label.

Welcome! This wiki is the **workflow + discoverability layer** for qsv. Use it to learn how the commands fit together and find recipes for real-world tasks. For per-command flag references, follow the deep-links into [`/docs/help/`](https://github.com/dathere/qsv/tree/master/docs/help) — that's the canonical reference.

## Three ways to start

| Path | When |
|---|---|
| [Try it in your browser](https://qsv.dathere.com) | You want to evaluate qsv before installing anything |
| [Install qsv](Installation) | You're ready to run it locally |
| [Read the Whirlwind Tour](https://github.com/dathere/qsv/blob/master/docs/whirlwind_tour.md) | You want a guided 2.7M-row walkthrough |

Then jump to **[Getting Started](Getting-Started)** for a hands-on tutorial, or **[Why qsv?](Why-qsv)** for the elevator pitch.

## Where things live

qsv documentation lives on several surfaces. Each has a different job:

| Surface | Job |
|---|---|
| [`README.md`](https://github.com/dathere/qsv/blob/master/README.md) | Project overview, command catalog with legend, install options, feature flags |
| [`/docs/`](https://github.com/dathere/qsv/tree/master/docs) (canonical reference) | The source of truth: `PERFORMANCE.md`, `BENCHMARKS.md`, `ENVIRONMENT_VARIABLES.md`, `STATS_DEFINITIONS.md`, `Validate.md`, `Fetch.md`, `Describegpt.md`, `INTERPRETERS.md`, plus the [whirlwind tour](https://github.com/dathere/qsv/blob/master/docs/whirlwind_tour.md) |
| [`/docs/help/`](https://github.com/dathere/qsv/tree/master/docs/help) | Per-command help — flags, arguments, examples |
| **This wiki** | Workflow & discoverability: getting started, cookbook recipes, command-reference category guides, tuning, integrations, troubleshooting |
| [100.dathere.com](https://100.dathere.com) | Interactive lessons & exercises (WIP) |
| [Discussions](https://github.com/dathere/qsv/discussions) | Q&A, FAQ, announcements, ideas |
| [![Ask DeepWiki](https://deepwiki.com/badge.svg)](https://deepwiki.com/dathere/qsv) | LLM-generated Wiki that crawls the codebase once a week, that you can chat with! |

## Browse by tier

Every wiki page has a **Tier** badge — Beginner, Intermediate, or Advanced. See the **[Tier Legend](Tier-Legend)** for what each tier assumes.

### Beginner
[Installation](Installation) · [Getting Started](Getting-Started) · [Why qsv?](Why-qsv) · [Command Reference (index)](Command-Reference) · [Cookbook](Cookbook) · [Troubleshooting](Troubleshooting) · [FAQ](FAQ) · [Glossary](Glossary) · [External Resources](External-Resources) · [qsv pro](qsv-pro-Spotlight)

### Intermediate
[Binary Variants](Binary-Variants) · [Transform & Reshape](Transform-and-Reshape) · [Aggregation & Statistics](Aggregation-and-Statistics) · [Joins & Set Ops](Joins-and-Set-Ops) · [Validation & Schema](Validation-and-Schema) · [Conversion & I/O](Conversion-and-IO) · [Geospatial](Geospatial) · [HTTP & Web](HTTP-and-Web) · [Indexing, Compression & Diff](Indexing-Compression-Diff) · [AI & Documentation](AI-and-Documentation) · [Comparison vs others](Comparison) · [Integrations](Integrations) · [US Census Integration](US-Census-Integration) · [Claude Cowork Plugin](Claude-Cowork-Plugin) · [MCP Server](MCP-Server)

### Advanced
[SQL & Polars](SQL-and-Polars) · [Scripting (Luau / Python)](Scripting-Luau-Python) · [Performance Tuning](Performance-Tuning) · [Environment Variables](Environment-Variables) · [Stats Cache & Caching](Stats-Cache-and-Caching) · [Lookup Tables](Lookup-Tables) · [Contributing to the Wiki](Contributing-to-the-Wiki)

## Anchor datasets used across this wiki

Examples in this wiki reach for a small set of datasets repeatedly, so you build mental models:

- **`wcp.csv`** — World Cities Population, 2.7M rows / 124 MB. Used in [Getting Started](Getting-Started) and many command-reference examples. Available in [`files/wcp.zip`](files/wcp.zip).
- **NYC 311 Service Requests** — public dataset, available as a 1M-row sample and a full 16 GB / 27M-row export. Used in [Validation](Recipe-JSON-Schema-Validate), [SQL & Polars](SQL-and-Polars), [Geographic Enrichment](Recipe-Geographic-Enrichment), [Larger-than-RAM](Recipe-Larger-than-RAM).
- **Boston 311** — small (100 rows) and in many compression formats (`.csv`, `.gz`, `.zst`, `.parquet`). Used in [Clean & Normalize](Recipe-Clean-and-Normalize) and conversion demos.
- **Allegheny County property sales** — mid-size, already indexed. Used in [Build a Data Pipeline](Recipe-Build-a-Data-Pipeline) and [Stats → Insights](Recipe-Stats-to-Insights).
- **NOAA GHCN-Daily** — weather time-series, fetched via `qsv fetch`. Used in [Fetch & Cache](Recipe-Fetch-and-Cache) and [Multi-table Joins](Recipe-Multi-Table-Joins) (asof joins).
- **GitHub stargazers** — qsv's own stars, fetched via `qsv fetch`. Used in [HTTP & Web](HTTP-and-Web) demos.

## Try it in your browser

No install required: visit [**qsv.dathere.com**](https://qsv.dathere.com) to try qsv against a sample CSV right now.

## Talks & blog series

- "Have we achieved ACI?" series: [1](https://dathere.com/2026/01/the-peoples-api-is-finally-here/) · [2](https://dathere.github.io/NYC-Snow-Analysis-2010-2026-Claude-Cowork/) · [3](https://dathere.github.io/peoples-api-demos/NYC-Housing-Policy-SOD2026/)
- [NYC SOD 2026](https://docs.google.com/presentation/d/e/2PACX-1vTobPFucA1QO6u8dF3CyHjOctoom1DBmgQF558I_gx5e8cWPr0HLvJISvoaZyCMwLZZdDHlhK2cil0o/pub) · [csv,conf,v9](https://docs.google.com/presentation/d/1j-S0q5gqR8agsqIPBVXabGEntMlc4FDTwb4r-v8-9tA/edit) · [PyCon US 2025](https://docs.google.com/presentation/d/e/2PACX-1vRKFnU0Hm8oDrtCYbxcf96kHVsPcoLU05jPVNYaAs09D05gPMWDJ96q_4_zgUvadGro4deohisy-XtY/pub) · [csv,conf,v8](https://docs.google.com/presentation/d/10T_3MyIqS5UsKxJaOY7Ktrd-GfhJelQImlE_qYmtuis/edit) · [NYC SOD 2022](https://docs.google.com/presentation/d/e/2PACX-1vQ12ndZL--gkz0HLQRaxqsNOwzddkv1iUKB3sq661yA77OPlAsmHJHpjaqt9s9QEf73VqMfb0cv4jHU/pub)
- Full list: [External Resources](External-Resources)

## Legacy pages (preserved during wiki rewrite)

These pages predate the wiki rewrite. Their content has been integrated into the new structure but the originals are kept for backwards-compatibility with external links:

- [Cookbook (legacy)](Cookbook) — original recipes; new Cookbook expands them
- [qsv cheat sheet](qsv-cheat-sheet) — pre-rewrite infographic & quick reference (WIP)
- [Luau Development](Luau-Development) — folded into [Scripting (Luau / Python)](Scripting-Luau-Python)
- [Luau Helper Functions Examples](Luau-Helper-Functions-Examples) — referenced from [Scripting (Luau / Python)](Scripting-Luau-Python)
- [`describegpt` model notes](describegpt-model-notes) — folded into [AI & Documentation](AI-and-Documentation)
- [xsv 0.13.0 `stats` vs qsv 1.0.0 `stats`](xsv-0.13.0-%60stats%60-compared-with-qsv-1.0.0-%60stats%60) — referenced from [Comparison vs others](Comparison)

## Contributing to this wiki

This wiki is itself a git repo at `https://github.com/dathere/qsv.wiki.git`. See **[Contributing to the Wiki](Contributing-to-the-Wiki)** for clone/edit/push instructions and the verification checklist.
