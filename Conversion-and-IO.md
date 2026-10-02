# Conversion & I/O

**Tier:** [Intermediate](Tier-Legend)
**Commands covered:** `excel`, `readstat`, `to`, `json`, `jsonl`, `tojsonl`, `snappy`, `geoconvert`, `prompt`, `clipboard`

> [!NOTE]
> Per-command flag reference lives in [`/docs/help/`](https://github.com/dathere/qsv/tree/master/docs/help). This page is the *workflow* layer — when to reach for each command and how they compose.

These commands bridge between CSV and **other formats**: Excel/ODS, the SAS/Stata/SPSS statistical formats, JSON (array & JSONL), Parquet, SQLite, PostgreSQL, Snappy-compressed, GeoJSON/SHP, plus the OS clipboard and file picker dialogs.

The `clipboard` command is also covered in [Selection & Inspection → clipboard](Selection-and-Inspection#clipboard). The `geoconvert` command is also covered in [Geospatial → geoconvert](Geospatial#geoconvert). This page focuses on the *I/O* angle.

## Quick decision table

| If you want to… | Use | Notes |
|---|---|---|
| Convert Excel / ODS sheet → CSV | `excel` | Pick sheet by name (case-insensitive) or index |
| Convert SAS / Stata / SPSS file → CSV | `readstat` | `.sas7bdat`, `.xpt`/`.xpt5`/`.xpt8`, `.dta`, `.sav`/`.zsav`/`.por` (new in 23.0.1) |
| CSV → Parquet / SQLite / Postgres / Excel / ODS / Data Package | `to` | Parquet supports zstd / gzip / snappy / lz4raw |
| JSON array → CSV | `json` | Use `--jaq` for nested / awkward JSON |
| JSONL → CSV | `jsonl` | First line determines headers |
| CSV → JSONL with smart type inference | `tojsonl` | Uses the stats cache for type inference |
| Streaming Snappy compress / decompress | `snappy` | Most qsv commands auto-handle `.sz` |
| CSV ↔ GeoJSON / SHP / SVG | `geoconvert` | See [Geospatial](Geospatial) |
| OS file picker for input or output | `prompt` | Pairs well with `clipboard` and `lens` |
| Read/write the OS clipboard | `clipboard` | See [Selection & Inspection](Selection-and-Inspection#clipboard) |

## `excel`

Export an Excel (`.xls`, `.xlsx`, `.xlsm`, `.xlsb`) or LibreOffice (`.ods`) sheet to CSV. The first non-empty row is treated as the header.

**Example: export the first sheet of a workbook**

```bash
qsv excel input.xlsx --output output.csv
```

**Example: export by sheet name (case-insensitive)**

```bash
qsv excel --sheet 'Sheet 3' input.xlsx > sheet3.csv
```

**Example: export a sheet by negative index (last sheet)**

```bash
qsv excel --sheet -1 input.xlsx > last_sheet.csv
```

**Example: export every sheet to its own CSV (one shell loop)**

```bash
for i in $(qsv excel --metadata input.xlsx | qsv select sheet_name | qsv behead); do
  qsv excel --sheet "$i" input.xlsx --output "${i}.csv"
done
```

The MCP server and Claude Cowork plugin auto-convert Excel inputs via this command — see [MCP Server](MCP-Server).

See also: [`/docs/help/excel.md`](https://github.com/dathere/qsv/blob/master/docs/help/excel.md), [`to xlsx`](#to) — the inverse (CSV → Excel), [`sniff`](Selection-and-Inspection#sniff).

## `readstat`

**New in 23.0.1.** Convert SAS, Stata & SPSS binary files to CSV.

Decades of public-sector and academic data — health surveys, labor statistics, longitudinal panels, replication archives — are published *only* in the proprietary formats of the big statistical packages. `readstat` opens them with **no SAS/Stata/SPSS licence required**, and without the ReadStat C library or `pyreadstat`: it is powered by [`polars-readstat-rs`](https://crates.io/crates/polars-readstat-rs), which is **pure Rust**.

> [!WARNING]
> **EXPERIMENTAL.** The readers this command is built on are young. Spot-check the output against your source files before relying on a conversion, and please [report anything that looks wrong](https://github.com/dathere/qsv/issues).

### Supported inputs

| Package | Extensions | Memory |
|---|---|---|
| SAS | `.sas7bdat` | streams — constant memory |
| SAS transport | `.xpt`, `.xpt5`, `.xpt8` | streams — constant memory |
| Stata | `.dta` | streams — constant memory |
| SPSS | `.sav`, `.zsav` | streams — constant memory |
| SPSS portable | `.por` | 🤯 read whole — see the warning below |

The format is picked from the **file extension**, so **stdin is not supported** — `readstat` needs a real path. Piping *out* of it works normally. Passing a `.sas7bcat` (a SAS *format catalog*, not a dataset) errors with a pointer to the `.sas7bdat` file instead.

### Flags

| Flag | Type | Description | Default |
|---|---|---|---|
| `--metadata <fmt>` | string | Dump variable metadata instead of the data. Valid values: `none`, `csv`, `json`, `pretty-json`. | `none` |
| `--value-labels` | flag | Decode coded values to their label strings (e.g. `1` becomes `"Male"`) instead of writing the underlying codes. **Stata & SPSS only** — SAS keeps its value labels in a separate `.sas7bcat` catalog, which this command does not read yet. **Unreleased (after 23.0.1):** SAS `.sas7bdat` files too, using the format catalog named by `--sas7bcat`, else `<name>.sas7bcat` or `formats.sas7bcat` beside the data file. Still not supported for `.xpt`. | |
| `--sas7bcat <file>` | string | **Unreleased (after 23.0.1).** Names the SAS format catalog holding a `.sas7bdat` file's value labels, for `--value-labels`, `--sentinels-as label` or `--metadata`. On its own it is refused for the data. | |
| `--compress-numeric` | flag | **Unreleased (after 23.0.1).** Write float variables that only ever hold whole numbers as integers (`3.0` becomes `3`). Decided per variable over the whole file, so the file is read twice. | |
| `-j, --jobs <arg>` | integer | Number of reader threads. Raising it speeds up large uncompressed files at the cost of memory, as out-of-order chunks have to be buffered to keep the rows in source order. **Row order is preserved either way.** | `1` |
| `-b, --batch <size>` | integer | Number of rows to read into memory at a time. Does **not** apply to SPSS portable (`.por`) files — they have no chunked reader upstream, so they are read whole & memory scales with the file. **Unreleased (after 23.0.1):** nor to SPSS `.sav`/`.zsav` files while their sentinels are tracked (see below), which also reads them whole. | `50000` |
| `-o, --output <file>` | string | Write output to `<file>` instead of stdout. | |
| `-d, --delimiter <arg>` | string | The delimiter to use when writing CSV data. Must be a single character. | `,` |

**Example: convert a SAS dataset, then profile it**

```bash
qsv readstat nhanes.sas7bdat --output nhanes.csv
qsv stats nhanes.csv | qsv table
```

**Example: a coded SPSS survey — codes by default, labels on request**

```bash
# default: the underlying codes survive, so `frequency`/`stats` see real numbers
qsv readstat survey.sav | qsv frequency --select sex

# --value-labels decodes them to "Male"/"Female" instead (Stata & SPSS; SAS too, unreleased)
qsv readstat --value-labels survey.sav --output survey_labelled.csv
```

**Example: dump the variable dictionary as a browsable table**

```bash
qsv readstat --metadata csv panel.dta | qsv table
```

**Example: straight into a pipeline, no temp file**

```bash
qsv readstat data.sas7bdat | qsv stats --everything
```

### Codes vs. labels — why codes are the default

These formats store a coded value (`1`) alongside a *value label* (`"Male"`) held in a separate dictionary. `readstat` writes **the code**, not the label. That is deliberate, and lossless:

- `stats`, `schema`, `frequency` and `describegpt` then see the numbers the file actually stores, so type inference is correct and the coding survives a round trip.
- The labels are not lost — `--metadata` dumps the full value-label map for every variable.

Pass `--value-labels` when you want the human-readable strings instead. It is **Stata & SPSS only**: SAS keeps value labels in a separate `.sas7bcat` catalog that is not wired into the data path, so the command **errors on a SAS file** rather than silently ignoring the flag.

**Unreleased (after 23.0.1):** SAS labels are supported ([#4626](https://github.com/dathere/qsv/issues/4626)). `--value-labels` on a `.sas7bdat` file uses its format catalog: `<name>.sas7bcat`, then `formats.sas7bcat`, beside the data file. `--sas7bcat <file>` names one explicitly. If no catalog is found, the command fails with a hint instead of silently writing codes. `--metadata` then includes each labeled SAS variable's `value_labels`. `--sentinels-as label` uses the same catalog to label only the sentinels `.A`-`.Z` & `._`, leaving the values as codes unless `--value-labels` is also given. `--metadata` lists sentinel labels as `MISSING_A`, etc.

```bash
qsv readstat --sas7bcat formats.sas7bcat survey.sas7bdat --output survey_labelled.csv
```

> [!NOTE]
> **Numeric variables arrive as floats.** These formats store every numeric as a double, so an integer-looking column converts with a decimal point — a `YEAR` of `1948` becomes `1948.0`, and a coded `sex` of `1` becomes `1.0`. `QSV_POLARS_FLOAT_PRECISION` controls how many decimal places are written (see [Environment Variables](Environment-Variables)).
>
> **Unreleased (after 23.0.1):** `--compress-numeric` writes such variables as integers (`1948`, `1`) when every value in them is a whole number ([#4661](https://github.com/dathere/qsv/issues/4661)).

### Variable metadata

`--metadata csv|json|pretty-json` dumps what these files carry *about* their variables — variable labels, value labels, missing-value codes, measure & display settings, file encoding — instead of the data itself.

```bash
# machine-readable, for a documentation pipeline
qsv readstat --metadata pretty-json panel.dta > panel_dictionary.json
```

> [!NOTE]
> In the JSON forms the per-variable array is named **`columns` for SAS** and **`variables` for Stata/SPSS**, and the keys inside it differ by family too. The `csv` form flattens whichever shape it finds, deriving its columns from the data, so you do not have to branch on the source package.

### Memory & ordering

> [!WARNING]
> **SPSS portable (`.por`) files are read whole.** There is no chunked reader for `.por` upstream, so `--batch` does **not** bound its memory — peak usage scales with the file size. This is the only reason the command is marked 🤯; every other supported format streams with constant memory. For a large `.por`, convert on a machine with headroom (or ask the publisher for a `.sav`).
>
> **Unreleased (after 23.0.1):** SPSS `.sav`/`.zsav` files are also read whole while their user-defined missing values are tracked: with `--sentinels-as value|label`, or by the default sentinel check below when a variable declares missing values. Pass `--sentinels-as none` to stream them.

**`--jobs` trades memory, not order.** Row order is preserved at *any* `--jobs` setting. Above one thread the readers take a chunk-interleaving path, and out-of-order chunks are buffered back into source order — which costs memory, not correctness. The default of `1` therefore keeps memory flat; raise it to speed up large uncompressed files.

> [!NOTE]
> **Stata extended missing values** (`.a` through `.z`) render as `NaN`, not as empty cells. Ordinary missing values do come out empty.
>
> **Unreleased (after 23.0.1):** fixed upstream in polars-readstat-rs 0.23.2 ([#4627](https://github.com/dathere/qsv/issues/4627)). Stata `.a`-`.z` now come out as empty cells in every storage type. To keep them, use `--sentinels-as value|label`, which also works for SAS and SPSS user-defined missing values ([#4625](https://github.com/dathere/qsv/issues/4625)).
>
> **Unreleased (after 23.0.1): dropped sentinels are reported** ([#4708](https://github.com/dathere/qsv/issues/4708)). Without `--sentinels-as`, `readstat` still writes them as empty cells, but warns at the end how many it dropped, in which variables, with an example:
> ```
> 5 sentinels (user-defined missing values) in 3 variables (income, rating, name) were written as empty cells, e.g. 99 in income. Use --sentinels-as value to keep them, or --sentinels-as none to skip this check.
> ```
> The output is unchanged. `--sentinels-as none` skips the check. It is also skipped at `--jobs` above 1, because tracking sentinels reads the file on a single thread. For SPSS files that declare missing values, the check costs about +76% time and reads the file whole (see above).

### Current limitation — conversion only

> [!NOTE]
> **`readstat` is a standalone conversion command** ([#4542](https://github.com/dathere/qsv/issues/4542) remains open). SAS/Stata/SPSS files are **not** yet transparently readable as input by other qsv commands the way `.zip` / `.gz` / Parquet inputs are — `qsv stats data.sas7bdat` will not work. Convert to CSV first. The variable metadata is likewise not yet fed into `schema` / `describegpt`; use `--metadata` and supply it yourself in the meantime.

`readstat` rides on the `polars` feature (✨🤯🐻‍❄️🚀) — it is in `qsv`, `qsvpy*` and `qsvmcp`, but **not** in `qsvlite` or `qsvdp`, and like `viz` it is absent from the big-endian targets (s390x, ppc64 BE). See [Binary Variants](Binary-Variants).

See also: [`/docs/help/readstat.md`](https://github.com/dathere/qsv/blob/master/docs/help/readstat.md), [`excel`](#excel) — the spreadsheet equivalent, [`stats`](Aggregation-and-Statistics#stats), [`describegpt`](AI-and-Documentation#describegpt), [MCP Server](MCP-Server) — exposed to LLM clients as the `qsv_readstat` tool.

## `to`

CSV → other formats. Subcommands: `parquet`, `xlsx`, `ods`, `sqlite`, `postgres`, `datapackage`. Each can take multiple input CSVs (or a directory, or a `.infile-list`).

**Example: convert NYC 311 to Parquet with zstd compression**

```bash
qsv to parquet output_dir/ NYC_311_SR_2010-2020-sample-1M.csv
ls output_dir/
# NYC_311_SR_2010-2020-sample-1M.parquet
```

The `parquet` subcommand needs the `polars` feature. Default compression is zstd; override with `--compression {zstd,gzip,snappy,lz4raw,uncompressed}` and `--compress-level N`.

**Example: load wcp.csv into a fresh PostgreSQL database**

```bash
qsv to postgres 'postgresql://user:pass@host/db' wcp.csv
# Creates a table named "wcp"
```

**Example: load multiple related CSVs into a single SQLite database**

```bash
qsv to sqlite analytics.db nyc311.csv weather.csv stations.csv
# Tables: nyc311, weather, stations
```

**Example: Excel workbook with one sheet per CSV**

```bash
qsv to xlsx report.xlsx q1.csv q2.csv q3.csv q4.csv
# Sheet names match file stems
```

**Example: Frictionless Data Package — CSV + JSON metadata**

```bash
qsv to datapackage datapackage.json wcp.csv country_continent.csv
```

**Example: include stats in the Data Package**

```bash
qsv to datapackage --stats datapackage.json wcp.csv
```

`--stats` runs `qsv stats` against each CSV and embeds the result in the Data Package descriptor.

See also: [`/docs/help/to.md`](https://github.com/dathere/qsv/blob/master/docs/help/to.md), [`sqlp`](SQL-and-Polars#sqlp) — read Parquet inline with `read_parquet`, [`schema --polars`](Validation-and-Schema#schema), [Integrations: DuckDB](Integrations).

## `json`

JSON **array** → CSV. The input must be a flat array (or single object) — no nested arrays/objects without a `--jaq` flatten step.

**Example: simple JSON array of fruit records**

```json
[
  {"fruit":"apple","price":2.50,"calories":95},
  {"fruit":"banana","price":1.00,"calories":105}
]
```

```bash
qsv json fruits.json > fruits.csv
```

**Example: extract a nested array with jaq**

```bash
# response.json has structure: { "data": { "items": [ {...}, {...} ] } }
qsv json --jaq '.data.items' response.json > items.csv
```

See also: [`/docs/help/json.md`](https://github.com/dathere/qsv/blob/master/docs/help/json.md), [`jsonl`](#jsonl), [`tojsonl`](#tojsonl), [jaq syntax](https://github.com/01mf02/jaq).

## `jsonl`

JSONL / NDJSON → CSV. The first JSON line determines the headers; subsequent lines must be consistent.

**Example: GitHub events stream**

```bash
qsv jsonl events.jsonl > events.csv
```

**Example: pipe an API response through jaq, then `jsonl`**

```bash
curl -s 'https://api.github.com/events' \
  | jaq -c '.[]' \
  | qsv jsonl > events.csv
```

See also: [`/docs/help/jsonl.md`](https://github.com/dathere/qsv/blob/master/docs/help/jsonl.md), [`fetch`](HTTP-and-Web#fetch) — `fetch` writes JSONL by default.

## `tojsonl`

CSV → JSONL with **smart type inference**. Runs `stats` first to determine the right JSON type (string, number, boolean, null) for each column. Reuses an existing stats cache.

Booleans are inferred when cardinality = 2 and values match `t/f`, `1/0`, `y/n`, or `<value>/null` patterns.

**Example: convert wcp.csv to JSONL with typed values**

```bash
qsv tojsonl wcp.csv > wcp.jsonl
head -1 wcp.jsonl
# {"Country":"ad","City":"aixas","AccentCity":"Aixàs","Region":"06","Population":null,"Latitude":42.4833333,"Longitude":1.4666667}
```

Note `Population` is `null` (not `""`) and the coordinates are numbers (not strings).

**Example: pre-populate the stats cache, then convert (skips the type-inference scan)**

```bash
qsv stats --cardinality --infer-dates --stats-jsonl wcp.csv
qsv tojsonl wcp.csv > wcp.jsonl
```

See also: [`/docs/help/tojsonl.md`](https://github.com/dathere/qsv/blob/master/docs/help/tojsonl.md), [`jsonl`](#jsonl), [`stats`](Aggregation-and-Statistics#stats), [Stats Cache & Caching](Stats-Cache-and-Caching).

## `snappy`

Streaming Snappy compression / decompression. Four subcommands: `compress`, `decompress`, `check` (first 50 bytes), `validate` (whole file).

Most qsv commands **already** handle `.sz` files transparently — the `snappy` command is the explicit interface when you need:
- Multithreaded compression (5–6× faster than the auto-compression)
- Compression of non-CSV files (it's format-agnostic)
- Integrity check / validation of an existing `.sz`

**Example: compress a 15 GB NYC 311 export (multithreaded)**

```bash
qsv snappy compress nyc311-full.csv > nyc311-full.csv.sz
```

**Example: decompress to stdin for inline pipelines**

```bash
qsv snappy decompress nyc311-full.csv.sz | qsv slice --len 100 | qsv table
```

**Example: validate a `.sz` file is well-formed**

```bash
qsv snappy validate suspicious.csv.sz && echo "OK" || echo "Corrupt"
```

**Example: implicit compression via output filename**

```bash
qsv slice --len 1000 wcp.csv --output sample.csv.sz
# qsv compresses on write (single-threaded). Use `qsv snappy compress` for multithreaded.
```

See also: [`/docs/help/snappy.md`](https://github.com/dathere/qsv/blob/master/docs/help/snappy.md), [Performance Tuning](Performance-Tuning) — when streaming compression pays off, [Indexing, Compression & Diff](Indexing-Compression-Diff).

## Special-format detection & auto-decompression

qsv inspects each input and, when it recognizes a non-CSV "special format," converts it to delimited text before the command runs. As of v21.1.0 this layer became both **more convenient** and **stricter**.

**Transparent auto-decompression (more convenient).** Compressed inputs now just work — no manual unpack step:

- **Local `.zip` inputs** (and lookup tables) — the first tabular entry is extracted automatically.
- **Compressed remote sources** (`.gz` / `.zlib` / `.zst`) for lookup tables and `get` / `dc:` ingests — streamed and decompressed on the fly.
- `.sz` (Snappy) was already auto-handled by most commands.

**Zip selection is now consistent.** The command-level "extract all entries" path (`cat`, `sqlp`, `to`, `validate`, `scoresql`) and the reader-level "first tabular entry" path (every other command) share one zip module with a single rule: entries are returned **tabular-first** (CSV/TSV/TAB/SSV before other supported formats), so a single-input command and a `Config`-only command (`stats`, `count`, …) pick the *same* entry from a mixed multi-entry zip. A zip with **no supported entry now errors clearly**.

**Conversion failures are now errors (stricter).** When a detected special-format input — Avro, Parquet, Arrow IPC, JSON, JSONL, or a gzip/zlib/zstd/snappy-compressed CSV/TSV/SSV — fails to convert, qsv previously fell back to reading the original (often binary) bytes as delimited text, emitting garbage with a **success** exit code. That silent fallback is gone: a conversion failure is now reported and qsv exits **non-zero** (matching the long-standing behavior for `.zip`).

If you genuinely want the old "read raw bytes as delimited text" behavior, opt in explicitly with the `QSV_SKIP_FORMAT_CHECK` environment variable (see [Environment Variables](Environment-Variables)).

See also: [Indexing, Compression & Diff → Transparent input decompression](Indexing-Compression-Diff#transparent-input-decompression).

## `geoconvert`

Convert between CSV (or SVG) and various spatial formats — GeoJSON, SHP, KML, GPX, and more. Pairs nicely with [`geocode`](Geospatial#geocode).

**Example: GeoJSON → CSV**

```bash
qsv geoconvert nta_boundaries.geojson geojson csv > nta.csv
```

**Example: CSV with WKT geometry → GeoJSON for QGIS**

```bash
qsv geoconvert parcels.csv csv geojson --geometry geometry > parcels.geojson
```

**Example: stdin input via `prompt`**

```bash
qsv prompt -m 'Choose a GeoJSON file' -F geojson | qsv geoconvert - geojson csv
```

See also: [`/docs/help/geoconvert.md`](https://github.com/dathere/qsv/blob/master/docs/help/geoconvert.md), [Geospatial](Geospatial), [`geocode`](Geospatial#geocode).

## `prompt`

OS-native file dialog (input or output). Useful for ad-hoc analyses where you don't want to copy-paste paths.

**Example: pick a file, summarize it, view results**

```bash
qsv prompt | qsv stats | qsv lens
```

**Example: pick a spreadsheet → CSV → save dialog for the result**

```bash
qsv prompt -m 'Select a spreadsheet' -F xlsx,xls,ods \
  | qsv excel - \
  | qsv prompt -m 'Save exported CSV to...' --fd-output
```

`prompt` is part of the UI feature group (✨🐻‍❄️🖥️) — not available in `qsvlite` / `qsvdp` / `qsvmcp`.

See also: [`/docs/help/prompt.md`](https://github.com/dathere/qsv/blob/master/docs/help/prompt.md), [`clipboard`](#clipboard), [`lens`](Selection-and-Inspection#lens).

## `clipboard` (cross-reference)

See [Selection & Inspection → clipboard](Selection-and-Inspection#clipboard). TL;DR:

```bash
# Read from clipboard
qsv clipboard | qsv stats | qsv table

# Write to clipboard
qsv stats wcp.csv | qsv table | qsv clipboard --save
```

## See also

- [Command Reference (index)](Command-Reference)
- [Selection & Inspection → clipboard](Selection-and-Inspection#clipboard)
- [Geospatial](Geospatial) — `geocode` companion to `geoconvert`
- [Binary Variants](Binary-Variants) — which builds include `readstat`
- [SQL & Polars](SQL-and-Polars) — `sqlp` reads Parquet / Arrow / JSONL inline
- [Stats Cache & Caching](Stats-Cache-and-Caching) — `tojsonl` benefits from the cache
- [Integrations](Integrations) — using `to postgres` with DataPusher+, DuckDB workflows
- [Cookbook → Build a Data Pipeline](Recipe-Build-a-Data-Pipeline)
