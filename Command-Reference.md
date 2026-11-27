# Command Reference

**Tier:** [Beginner](Tier-Legend)

Every qsv command, grouped by category. This page is the **index** — each row links to the category page (workflow-level discussion + non-trivial real-world example) and to the canonical per-command help in [`/docs/help/`](https://github.com/dathere/qsv/tree/master/docs/help) (flags, arguments, full examples).

The exact set of commands in your binary depends on the [variant](Binary-Variants) and its enabled feature flags — run `qsv --list` to see what's available.

> [!NOTE]
> **How to read this table.** The category page tells you *when* to reach for a command and *how* it composes. The `/docs/help/<cmd>.md` page tells you *exactly which flags exist*. Use both. The binary can also print it: `qsv <command> --help --format md` (help Markdown) or `--format json` (a JSON tool definition) — see [AI & Documentation](AI-and-Documentation#machine-readable-command-definitions).

## Legend

The symbols match the [README legend](https://github.com/dathere/qsv/blob/master/README.md#legend_deeplink):

- ✨ Enabled by a feature flag — see [Binary Variants](Binary-Variants) and [`docs/FEATURES.md`](https://github.com/dathere/qsv/blob/master/docs/FEATURES.md).
- 📇 Uses an index when available. Create one with `qsv index <file>`.
- 🤯 Loads the entire CSV into memory, though `dedup`, `stats` & `transpose` have "streaming" modes as well.
- 😣 Uses additional memory proportional to the cardinality of the columns in the CSV.
- 🧠 Expensive operations are memoized, with inter-session Redis/Disk caching for fetch commands.
- 🗄️ [Extended input support](https://github.com/dathere/qsv/blob/master/README.md#extended-input-support).
- 🗃️ [Limited extended input support](https://github.com/dathere/qsv/blob/master/README.md#limited-extended-input-support).
- 🐻‍❄️ Powered/accelerated by the [Polars](SQL-and-Polars) vectorized query engine.
- 🤖 Uses Natural Language Processing or Generative AI.
- 🏎️ Multithreaded and/or faster when an index (📇) is available.
- 🚀 Multithreaded even without an index.
- ![CKAN](https://raw.githubusercontent.com/dathere/qsv/master/docs/images/ckan.png) Has [CKAN](https://ckan.org)-aware integration options.
- 🌐 Has web-aware options.
- 🔣 Requires UTF-8 encoded input.
- 👆 Has powerful column selector support — see [`select`](Selection-and-Inspection#select).
- 🪄 "Automagical": uses stats and/or frequency tables to work "smarter" & "faster".
- 📚 Has [lookup table](Lookup-Tables) support, for runtime "lookups" against local or remote reference CSVs.
- 🌎 Has [geospatial](Geospatial) capabilities.
- ⛩️ Uses the [MiniJinja](MiniJinja-Templating) template engine.
- ![Luau](https://raw.githubusercontent.com/dathere/qsv/master/docs/images/luau.png) Uses [Luau](https://luau.org/) as an embedded scripting DSL — see [Scripting](Scripting-Luau-Python).
- 🎲 Randomly generated or randomized output, with a `--seed` option for reproducibility.
- 🖥️ Part of the User Interface (UI) feature group.

## Selection & Inspection — [category page](Selection-and-Inspection)

Daily-driver commands for looking at and slicing a CSV.

| Command | Symbols | One-liner | Help |
|---|---|---|---|
| [headers](Selection-and-Inspection#headers) | 🗄️ | Show column names (and union across many files) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/headers.md) |
| [count](Selection-and-Inspection#count) | 📇🐻‍❄️🏎️ | Row count (instant with an index) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/count.md) |
| [sample](Selection-and-Inspection#sample) | 📇🏎️🌐🎲🪄 | Random sample with 10 methods (reservoir, indexed, bernoulli, systematic, stratified, weighted, varopt, mergeable-reservoir, cluster, timeseries); mergeable sketch I/O | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/sample.md) |
| [slice](Selection-and-Inspection#slice) | 📇🗃️🏎️ | Slice by row range | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/slice.md) |
| [select](Selection-and-Inspection#select) | 👆 | Pick / re-order / drop columns | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/select.md) |
| [search](Selection-and-Inspection#search) | 📇🏎️👆 | Filter rows by regex | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/search.md) |
| [searchset](Selection-and-Inspection#searchset) | 📇🏎️👆 | Run many regexes in a single pass (PII scanning) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/searchset.md) |
| [flatten](Selection-and-Inspection#flatten) | | Show one record per line (vertical view) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/flatten.md) |
| [table](Selection-and-Inspection#table) | 🤯 | Elastic-tab table view + leftendtab / Fixed-Width output | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/table.md) |
| [color](Selection-and-Inspection#color) | ✨🤯🐻‍❄️🖥️ | Colorized `table` — type-coded, terminal-fit, light/dark theme auto | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/color.md) |
| [lens](Selection-and-Inspection#lens) | ✨🗃️🐻‍❄️🖥️ | Interactive viewer (csvlens) — CSV, Parquet, Arrow, JSONL | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/lens.md) |
| [clipboard](Selection-and-Inspection#clipboard) | ✨🖥️ | Read from / write to OS clipboard | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/clipboard.md) |
| [sniff](Selection-and-Inspection#sniff) | 📇🤖🌐 ![CKAN](https://raw.githubusercontent.com/dathere/qsv/master/docs/images/ckan.png) | Infer delimiter, headers, schema, MIME type — even for remote files | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/sniff.md) |

## Transform & Reshape — [category page](Transform-and-Reshape)

Clean, rename, sort, reshape — the pre-analysis layer.

| Command | Symbols | One-liner | Help |
|---|---|---|---|
| [apply](Transform-and-Reshape#apply) | ✨📇🧠🤖🚀🔣👆⛩️ | String/date/math/currency/NLP transformations | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/apply.md) |
| [applydp](Transform-and-Reshape#applydp) | ✨📇🚀🔣👆 ![CKAN](https://raw.githubusercontent.com/dathere/qsv/master/docs/images/ckan.png) | Slim `apply` for DataPusher+ (`qsvdp` only) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/applydp.md) |
| [behead](Transform-and-Reshape#behead) | | Drop the header row | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/behead.md) |
| [cat](Transform-and-Reshape#cat) | 🗄️ | Concatenate CSVs by row or column | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/cat.md) |
| [datefmt](Transform-and-Reshape#datefmt) | 📇🚀👆 | Reformat dates (19 input formats recognized) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/datefmt.md) |
| [denull](Transform-and-Reshape#denull) |  | Detect null sentinels (`NULL`/`N/A`) that block numeric typing; `--apply` blanks them per-column | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/denull.md) |
| [edit](Transform-and-Reshape#edit) | | Update a single cell at row × column | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/edit.md) |
| [enum](Transform-and-Reshape#enum) | 👆 | Add a row-number / UUID / constant column | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/enum.md) |
| [explode](Transform-and-Reshape#explode) | 🔣👆 | Split a multi-valued column into multiple rows | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/explode.md) |
| [fill](Transform-and-Reshape#fill) | 👆 | Fill missing values (forward, backward, constant) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/fill.md) |
| [fixedwidth](Transform-and-Reshape#fixedwidth) | | Fixed-width text → CSV; positions auto-detected from a `#1,10,15` header comment | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/fixedwidth.md) |
| [fixlengths](Transform-and-Reshape#fixlengths) | | Pad or truncate ragged rows | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/fixlengths.md) |
| [fmt](Transform-and-Reshape#fmt) | | Reformat delimiters / terminators / quoting | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/fmt.md) |
| [implode](Transform-and-Reshape#implode) | 😣👆 | Inverse of explode — collapse rows by key | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/implode.md) |
| [input](Transform-and-Reshape#input) | | Normalize: encoding, comments, trim, skip preamble | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/input.md) |
| [pseudo](Transform-and-Reshape#pseudo) | 🔣👆 | Pseudonymize a column with incremental IDs | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/pseudo.md) |
| [rename](Transform-and-Reshape#rename) | | Rename columns | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/rename.md) |
| [replace](Transform-and-Reshape#replace) | 📇🏎️👆 | Regex replace across fields | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/replace.md) |
| [reverse](Transform-and-Reshape#reverse) | 📇🤯 | Reverse row order (constant memory with index) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/reverse.md) |
| [safenames](Transform-and-Reshape#safenames) | ![CKAN](https://raw.githubusercontent.com/dathere/qsv/master/docs/images/ckan.png) | Make column names DB-/CKAN-safe | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/safenames.md) |
| [sort](Transform-and-Reshape#sort) | 🤯🚀👆🎲 | Lex / natural / numeric / unique / random sort | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/sort.md) |
| [sortcheck](Transform-and-Reshape#sortcheck) | 👆 | Verify sort order; report duplicates and breaks | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/sortcheck.md) |
| [transpose](Transform-and-Reshape#transpose) | 🤯👆 | Swap rows ↔ columns | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/transpose.md) |

## Aggregation & Statistics — [category page](Aggregation-and-Statistics)

Numbers, distributions, dedup, ext-* commands.

| Command | Symbols | One-liner | Help |
|---|---|---|---|
| [stats](Aggregation-and-Statistics#stats) | 📇🤯🏎️👆🪄 | 48 summary stats + guaranteed type inference | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/stats.md) |
| [moarstats](Aggregation-and-Statistics#moarstats) | 📇🏎️ | +73 more stats (outliers, robust, L-moments, Benford, bivariate) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/moarstats.md) |
| [frequency](Aggregation-and-Statistics#frequency) | 📇😣🏎️👆🪄 ![Luau](https://raw.githubusercontent.com/dathere/qsv/master/docs/images/luau.png) | Frequency distribution per column | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/frequency.md) |
| [pragmastat](Aggregation-and-Statistics#pragmastat) | 📇🤯🎲🪄 | Pragmatic stats (date/datetime aware) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/pragmastat.md) |
| [dedup](Aggregation-and-Statistics#dedup) | 🤯🚀👆 | Drop duplicate rows (streaming & full) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/dedup.md) |
| [extdedup](Aggregation-and-Statistics#extdedup) | 👆 | On-disk dedup for files > RAM | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/extdedup.md) |
| [extsort](Aggregation-and-Statistics#extsort) | 📇🚀👆 | Multithreaded external merge sort | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/extsort.md) |

## Joins & Set Ops — [category page](Joins-and-Set-Ops)

Combine, exclude, partition, split.

| Command | Symbols | One-liner | Help |
|---|---|---|---|
| [join](Joins-and-Set-Ops#join) | 📇😣👆 | In-memory inner/outer/cross/anti/semi joins | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/join.md) |
| [joinp](Joins-and-Set-Ops#joinp) | ✨🐻‍❄️🚀🪄 | Polars-powered: non-equi, asof, larger-than-RAM | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/joinp.md) |
| [exclude](Joins-and-Set-Ops#exclude) | 👆 | Remove rows of one CSV from another | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/exclude.md) |
| [partition](Joins-and-Set-Ops#partition) | 👆 | Split into one file per value of a column | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/partition.md) |
| [split](Joins-and-Set-Ops#split) | 📇🏎️ | Split by rows / chunks / size (multithreaded with index) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/split.md) |

## SQL & Polars — [category page](SQL-and-Polars)

Polars LazyFrame, SQL, pivots, score-before-run.

| Command | Symbols | One-liner | Help |
|---|---|---|---|
| [sqlp](SQL-and-Polars#sqlp) | ✨📇🗄️🐻‍❄️🚀🪄 | Polars SQL across CSVs/Parquet/JSONL/Arrow | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/sqlp.md) |
| [joinp](SQL-and-Polars#joinp-cross-reference) | ✨🐻‍❄️🚀🪄 | Polars joins (see Joins category) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/joinp.md) |
| [pivotp](SQL-and-Polars#pivotp) | ✨🐻‍❄️🚀🪄 | Pivot with smart aggregation auto-selection | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/pivotp.md) |
| [scoresql](SQL-and-Polars#scoresql) | ✨🐻‍❄️🪄 | Score a SQL query BEFORE running it (Polars / DuckDB modes) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/scoresql.md) |
| [timebucketp](SQL-and-Polars#timebucketp) | ✨🤯🐻‍❄️🚀 | *(Unreleased, after 29.0.0: [dathere/qsv#5112](https://github.com/dathere/qsv/pull/5112))* Bucket time series into windows (15-minute, overlapping, weekly from Monday) or rolling look-back windows, optionally per group | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/timebucketp.md) |

## Validation & Schema — [category page](Validation-and-Schema)

Infer, validate, sniff.

| Command | Symbols | One-liner | Help |
|---|---|---|---|
| [validate](Validation-and-Schema#validate) | 📇🗄️🚀🌐📚 ![CKAN](https://raw.githubusercontent.com/dathere/qsv/master/docs/images/ckan.png) | JSON Schema 2020-12 validation (up to 780k rows/sec) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/validate.md) |
| [schema](Validation-and-Schema#schema) | 📇😣🐻‍❄️🏎️👆🪄 | Infer JSON Schema 2020-12 or Polars schema | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/schema.md) |
| [profile](Metadata-Profiling) | ✨📇🧠🤖🌐📚🌎⛩️ ![CKAN](https://raw.githubusercontent.com/dathere/qsv/master/docs/images/ckan.png) | Profile a CSV → DCAT-US v3 / DCAT-AP v3 / Croissant / Geoconnex / CKAN metadata (FAIRification) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/profile.md) |
| [sniff](Validation-and-Schema#sniff) | 📇🤖🌐 ![CKAN](https://raw.githubusercontent.com/dathere/qsv/master/docs/images/ckan.png) | Quick metadata inference (see Selection category) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/sniff.md) |

## Conversion & I/O — [category page](Conversion-and-IO)

Move between formats: Parquet, Excel, ODS, SAS/Stata/SPSS, JSON, JSONL, SQLite, Postgres, GeoJSON, Snappy.

| Command | Symbols | One-liner | Help |
|---|---|---|---|
| [excel](Conversion-and-IO#excel) | 🚀 | Export Excel/ODS sheets to CSV | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/excel.md) |
| [readstat](Conversion-and-IO#readstat) | ✨🤯🐻‍❄️🚀 | SAS/Stata/SPSS → CSV — codes by default, `--value-labels` to decode, `--metadata` to dump the variable metadata, `--dictionary` to write a JSON Schema data dictionary; streams except SPSS portable `.por`, which is read whole | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/readstat.md) |
| [writestat](Conversion-and-IO#writestat) | ✨🤯🐻‍❄️ | CSV → SPSS (`.sav`/`.por`), Stata (`.dta`) or SAS transport (`.xpt`); with a `readstat --dictionary`, restores labels & missing values | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/writestat.md) |
| [to](Conversion-and-IO#to) | ✨🗄️🐻‍❄️🚀 | CSV → Parquet, SQLite, Postgres, Excel, ODS, Data Package | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/to.md) |
| [json](Conversion-and-IO#json) | 👆 | JSON array → CSV | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/json.md) |
| [jsonl](Conversion-and-IO#jsonl) | 🚀🔣 | JSONL → CSV | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/jsonl.md) |
| [tojsonl](Conversion-and-IO#tojsonl) | 📇😣🗃️🚀🔣🪄 | CSV → JSONL with smart type inference | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/tojsonl.md) |
| [snappy](Conversion-and-IO#snappy) | 🚀🌐 | Streaming Snappy compress/decompress | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/snappy.md) |
| [geoconvert](Conversion-and-IO#geoconvert) | ✨🌎 | Spatial formats ↔ CSV (GeoJSON, SHP, SVG…) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/geoconvert.md) |
| [prompt](Conversion-and-IO#prompt) | ✨🐻‍❄️🖥️ | OS file-picker dialog | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/prompt.md) |
| [clipboard](Conversion-and-IO#clipboard-cross-reference) | ✨🖥️ | OS clipboard I/O (see Selection category) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/clipboard.md) |

## Geospatial — [category page](Geospatial)

| Command | Symbols | One-liner | Help |
|---|---|---|---|
| [geocode](Geospatial#geocode) | ✨📇🧠🚀🌐🔣👆🌎 | Forward / reverse geocode — offline (Geonames + Maxmind), 360k/sec, or online via the OpenCage API | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/geocode.md) |
| [geoconvert](Geospatial#geoconvert) | ✨🌎 | Spatial format conversions | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/geoconvert.md) |

## Visualization — [category page](Visualization)

| Command | Symbols | One-liner | Help |
|---|---|---|---|
| [viz](Visualization) | ✨🪄📇🏎️👆🤖🌐🌎 | Interactive Plotly charts (bar/line/scatter/scatter3d/histogram/box/violin/pie/heatmap/contour/candlestick/ohlc/sankey/ radar/treemap/sunburst/icicle/splom/parcats/funnel/map/geo/choropleth) + a `smart` auto-dashboard that produces a [Data Schematic](Visualization#viz-smart--the-auto-dashboard) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/viz.md) |

## HTTP & Web — [category page](HTTP-and-Web)

| Command | Symbols | One-liner | Help |
|---|---|---|---|
| [get](Get-and-Disk-Cache#get) | ✨📇🧠🌐 ![CKAN](https://raw.githubusercontent.com/dathere/qsv/master/docs/images/ckan.png) | Fetch local/URL/CKAN/cloud data into a managed disk cache (delimiter sniffing, glob batch fetch, `--sample` preview); read back via the `dc:` prefix | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/get.md) |
| [fetch](HTTP-and-Web#fetch) | ✨📇🧠🌐 | HTTP GET per row, HTTP/2 flow control, jaq, Redis/disk cache | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/fetch.md) |
| [fetchpost](HTTP-and-Web#fetchpost) | ✨📇🧠🌐⛩️ | HTTP POST per row, MiniJinja body templating | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/fetchpost.md) |

## Scripting (Luau / Python) — [category page](Scripting-Luau-Python)

| Command | Symbols | One-liner | Help |
|---|---|---|---|
| [luau](Scripting-Luau-Python#luau) | ✨📇🌐🔣📚 ![CKAN](https://raw.githubusercontent.com/dathere/qsv/master/docs/images/ckan.png) ![Luau](https://raw.githubusercontent.com/dathere/qsv/master/docs/images/luau.png) | Luau 0.720 DSL: BEGIN/MAIN/END, lookup tables, random access | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/luau.md) |
| [py](Scripting-Luau-Python#py) | ✨📇🔣 | Python expression per row (requires Python 3.10+) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/py.md) |
| [foreach](Scripting-Luau-Python#foreach) | ✨ | Run a shell command per row | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/foreach.md) |
| [template](Scripting-Luau-Python#template) | 📇🚀🔣📚⛩️ ![CKAN](https://raw.githubusercontent.com/dathere/qsv/master/docs/images/ckan.png) | MiniJinja-render CSV rows into any text format | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/template.md) |

## Indexing, Compression & Diff — [category page](Indexing-Compression-Diff)

Performance primitives.

| Command | Symbols | One-liner | Help |
|---|---|---|---|
| [index](Indexing-Compression-Diff#index) | | Build an index for instant random access | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/index.md) |
| [clean](Indexing-Compression-Diff#clean) | | Remove qsv-generated cache files (index/stats/frequency; `--stale`, `--dry-run` default) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/clean.md) |
| [diff](Indexing-Compression-Diff#diff) | 🚀 | Diff two CSVs (1M × 9 in <600 ms); `--drop-equal-columns` to focus on what changed | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/diff.md) |
| [blake3](Indexing-Compression-Diff#blake3) | 🚀 | BLAKE3 hash for cache keys / pipeline gating | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/blake3.md) |
| [extsort](Indexing-Compression-Diff#extsort-cross-reference) | 📇🚀👆 | External merge sort (see Aggregation category) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/extsort.md) |
| [extdedup](Indexing-Compression-Diff#extdedup-cross-reference) | 👆 | On-disk dedup (see Aggregation category) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/extdedup.md) |
| [snappy](Indexing-Compression-Diff#snappy-cross-reference) | 🚀🌐 | Streaming Snappy compression (see Conversion category) | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/snappy.md) |

## AI & Documentation — [category page](AI-and-Documentation)

| Command | Symbols | One-liner | Help |
|---|---|---|---|
| [describegpt](AI-and-Documentation#describegpt) | 📇🗃️🤖🌐🪄📚⛩️ ![CKAN](https://raw.githubusercontent.com/dathere/qsv/master/docs/images/ckan.png) | Neuro-symbolic data dictionary + SQL RAG via any OpenAI-compatible LLM; Markdown/JSON/TOON/JSONSchema/SemanticMd output | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/describegpt.md) |
| [synthesize](AI-and-Documentation#synthesize) | ✨📇🎲🤖 | Generate a statistically-faithful synthetic CSV from a source CSV | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/synthesize.md) |

## Integrations & Bridges — [category page](Integrations)

| Command | Symbols | One-liner | Help |
|---|---|---|---|
| [pro](Integrations#qsv-pro-bridge) | | Bridge to the [qsv pro](https://qsvpro.dathere.com) desktop API | [docs/help](https://github.com/dathere/qsv/blob/master/docs/help/pro.md) |

## Built-in

| Command | One-liner |
|---|---|
| `help` | Show qsv's top-level usage (run `qsv help` or `qsv --help`) |

## See also

- [README — full command catalog with legend](https://github.com/dathere/qsv/blob/master/README.md#available-commands)
- [`/docs/help/TableOfContents.md`](https://github.com/dathere/qsv/blob/master/docs/help/TableOfContents.md) — alphabetical command index
- [Cookbook](Cookbook) — task-oriented recipes
- [Binary Variants](Binary-Variants) — which commands exist in which build
- [Performance Tuning](Performance-Tuning)
- [Environment Variables](Environment-Variables)
