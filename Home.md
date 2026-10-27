# qsv Wiki

> **qsv** is a blazing-fast, composable data-wrangling toolkit for CSV, TSV, SSV, Excel, JSON/JSONL, Parquet and more. 80 commands across five binary variants, and a single binary that fits in your toolbox.

**Latest release: [27.0.1](https://github.com/dathere/qsv/releases/tag/27.0.1) — the "Live Data Schematics" release** — ~119 commits since 26.0.0, and the banner feature is **[Live Data Schematics](Visualization#live-mode-with-qsv-clientd)**. Open a [Data Schematic](Visualization#viz-smart--the-data-schematic) from disk with [qsv-clientd](https://github.com/dathere/qsv-client) running, approve a one-time pairing code in your shell, and the page itself can drill into the rows behind a frequency bar, refresh its stats, fetch the latest copy of the data, re-render itself and run read-only queries. Point `qsv-clientd viz` at a public CKAN resource to get a live schematic of it. Also in this release: Polars 2.1.0, streamed (`sqlp --streaming` and `joinp --streaming` write results batch by batch, [`sqlp`](SQL-and-Polars#ctes-subqueries--window-functions) gains recursive CTEs, and `pivotp` handles wide pivots in a fraction of the memory); a correctness sweep across [`validate`](Validation-and-Schema#validate), `stats`, `frequency`, `schema`, `viz` and `writestat`; compressed CSVs decompressed byte-for-byte; [`get`](Get-and-Disk-Cache) in the prebuilt `qsv` binaries; and private caches on shared machines. (27.0.0 was withdrawn before release.) See the [full changelog](https://github.com/dathere/qsv/blob/master/CHANGELOG.md#v27-changes).

> [!IMPORTANT]
> **27.0.1 breaking changes.** [`sqlp`](SQL-and-Polars#ctes-subqueries--window-functions): a subquery's alias in `FROM` can no longer be read as a table. [`validate`](Validation-and-Schema#validate): numeric text in a column that also allows strings is now read as a number, `dynamicEnum` no longer rejects empty cells in a nullable column, and `uniqueCombinedWith` must name columns the CSV has. [`QSV_SNIFF_PREAMBLE`](Environment-Variables#io--format) now skips the preamble rows it finds, so commands can return fewer rows and a different header. `--low-memory` is gone from `sqlp`, `joinp` and `count`. Two security fixes also change behavior: a [`get`](Get-and-Disk-Cache) cache shared with a group on purpose becomes owner-only, and `dc:` inputs stop with an error if another user has taken their temp folder. Details in the changelog's [Breaking Changes](https://github.com/dathere/qsv/blob/master/CHANGELOG.md#v27-breaking-changes). (Since 24.0.0, the x86_64 prebuilts **require AVX2**, all variants except `qsvdp` — [check first](Installation#sigill-illegal-instruction-on-x86_64) before `qsv --update` on an older CPU.)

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
