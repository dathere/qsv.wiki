# Conversion & I/O

**Tier:** [Intermediate](Tier-Legend)
**Commands covered:** `excel`, `readstat`, `writestat`, `to`, `json`, `jsonl`, `tojsonl`, `snappy`, `geoconvert`, `prompt`, `clipboard`

> [!NOTE]
> Per-command flag reference lives in [`/docs/help/`](https://github.com/dathere/qsv/tree/master/docs/help). This page is the *workflow* layer — when to reach for each command and how they compose.

These commands bridge between CSV and **other formats**: Excel/ODS, the SAS/Stata/SPSS statistical formats (both directions), JSON (array & JSONL), Parquet, SQLite, PostgreSQL, Snappy-compressed, GeoJSON/SHP, plus the OS clipboard and file picker dialogs.

The `clipboard` command is also covered in [Selection & Inspection → clipboard](Selection-and-Inspection#clipboard). The `geoconvert` command is also covered in [Geospatial → geoconvert](Geospatial#geoconvert). This page focuses on the *I/O* angle.

## Quick decision table

| If you want to… | Use | Notes |
|---|---|---|
| Convert Excel / ODS sheet → CSV | `excel` | Pick sheet by name (case-insensitive) or index |
| Convert SAS / Stata / SPSS file → CSV | `readstat` | `.sas7bdat`, `.xpt`/`.xpt5`/`.xpt8`, `.dta`, `.sav`/`.zsav`/`.por`; `--dictionary` also writes a JSON Schema data dictionary |
| Write a CSV as SPSS / Stata / SAS transport | `writestat` | `.sav`/`.por`, `.dta`, `.xpt` — restores labels & missing values from a `readstat --dictionary` |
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

> [!NOTE]
> In 29.0.0, a failed `excel` run empties an existing `--output` file ([#5142](https://github.com/dathere/qsv/issues/5142)), so write to a new file and rename it once the command succeeds. *Unreleased (after 29.0.0):* fixed in [#5143](https://github.com/dathere/qsv/pull/5143). An error found before writing (a missing table or sheet, an invalid range, `--fill-merged` on ODS) leaves the file intact; an error while writing, such as a full disk, can still leave partial output.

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

**Example: repeat merged-cell values instead of leaving them empty** *(Unreleased, after 29.0.0: [#5141](https://github.com/dathere/qsv/pull/5141))*

```bash
qsv excel --fill-merged input.xlsx > output.csv
```

By default only a merged region's top-left cell has a value; its other cells export empty. `--fill-merged` copies that value into the whole region, so a category label merged down rows, or a heading merged across columns, repeats on every row or column it covers.
- Works for XLS, XLSX, XLSM and XLSB, with `--sheet`, `--range` and `--table`.
- Only the part of a region inside the exported cells is filled. A region whose top-left cell is outside them stays empty.
- A header merged across columns repeats its name (`Q1,Q1,Q1`). Pipe the output to `qsv safenames` to make the names unique (it also lowercases the ones it renames).
- ODS exports are rejected because calamine can't read ODS merged regions (`--metadata` on ODS still works). Overlapping merged regions within the exported cells, which Excel never writes, are an error.

**Unreleased `excel` changes (after 29.0.0, calamine 0.39, [#5140](https://github.com/dathere/qsv/pull/5140))**
- **Behavior change:** `--table` no longer drops the table's first data row, so a table exports one more row than in 29.0.0. A script that added the missing row back will get it twice.
- XLSB formula cells with a cached error (e.g. a `VLOOKUP` returning `#N/A`) export their error code instead of an empty cell.
- Many crashes and hangs on malformed workbooks are fixed, but some malformed files that used to load may now be rejected.

The MCP server and Claude Cowork plugin auto-convert Excel inputs via this command — see [MCP Server](MCP-Server).

See also: [`/docs/help/excel.md`](https://github.com/dathere/qsv/blob/master/docs/help/excel.md), [`to xlsx`](#to) — the inverse (CSV → Excel), [`sniff`](Selection-and-Inspection#sniff).

## `readstat`

> [!TIP]
> New to qsv from SPSS, SAS or Stata? Start with [qsv for SAS / Stata / SPSS Users](qsv-for-SAS-Stata-SPSS-Users), which maps everyday tasks to qsv commands.

Convert SAS, Stata & SPSS binary files to CSV.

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
| `--value-labels` | flag | Decode coded values to their label strings (e.g. `1` becomes `"Male"`) instead of writing the underlying codes. For SAS `.sas7bdat` files, the labels come from the format catalog named by `--sas7bcat`, else `<name>.sas7bcat` or `formats.sas7bcat` beside the data file. Not supported for `.xpt`. | |
| `--sas7bcat <file>` | string | Names the SAS format catalog holding a `.sas7bdat` file's value labels, for `--value-labels`, `--sentinels-as label` or `--metadata`. On its own it is refused for the data. | |
| `--dictionary <file>` | string | Also write a **JSON Schema data dictionary** of the CSV, built from the file's own metadata — see [below](#a-data-dictionary-from-the-files-own-metadata). | |
| `--compress-numeric` | flag | Write float variables that only ever hold whole numbers as integers (`3.0` becomes `3`). Decided per variable over the rows written, so the file is read twice. | |
| `--sentinels-as <mode>` | string | Keep user-defined missing values ("sentinels") instead of writing empty cells: `value` (the code, e.g. `.A` or `99`), `label` (its value label), or `none` (empty cells, and skip the dropped-sentinel check). Each eligible variable gets a `<name>_null` column. | |
| `--sentinels-embedded` | flag | Write each sentinel into its variable's own column instead of a `<name>_null` column. Requires `--sentinels-as`. | |
| `--sentinels-columns <list>` | string | Only keep sentinels for these variables. Requires `--sentinels-as`. | |
| `--select <cols>` | string | Read only these variables, in this order, using qsv's [select syntax](Selection-and-Inspection#select) (names, indices, `q1-q20`, `/regex/`, `!` to exclude). Skipped variables are never decoded. Also narrows `--metadata`. | |
| `--offset <n>` / `--limit <n>` | integer | Read a window of rows. Stata, uncompressed SPSS & SAS transport files jump straight to the offset. | `0` / |
| `--sample <n>` / `--seed <n>` | integer | Write a random sample of `n` rows from that window, in file order; `--seed` makes it reproducible. | |
| `-j, --jobs <arg>` | integer | Number of reader threads. Raising it speeds up large uncompressed files at the cost of memory, as out-of-order chunks have to be buffered to keep the rows in source order. **Row order is preserved either way.** | `1` |
| `-b, --batch <size>` | integer | Number of rows to read into memory at a time. Does **not** apply to SPSS portable (`.por`) files — they have no chunked reader upstream, so they are read whole & memory scales with the file. Nor to SPSS `.sav`/`.zsav` files while their sentinels are tracked (see below), which also reads them whole. | `50000` |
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

# --value-labels decodes them to "Male"/"Female" instead (Stata, SPSS & SAS)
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

**Example: peek at part of a large file**

```bash
qsv readstat --select id,age,income --limit 1000 survey.sav
qsv readstat --sample 500 --seed 42 data.sas7bdat
```

### Codes vs. labels — why codes are the default

These formats store a coded value (`1`) alongside a *value label* (`"Male"`) held in a separate dictionary. `readstat` writes **the code**, not the label. That is deliberate, and lossless:

- `stats`, `schema`, `frequency` and `describegpt` then see the numbers the file actually stores, so type inference is correct and the coding survives a round trip.
- The labels are not lost — `--metadata` dumps the full value-label map for every variable.

Pass `--value-labels` when you want the human-readable strings instead.

For SAS ([#4626](https://github.com/dathere/qsv/issues/4626)), `--value-labels` on a `.sas7bdat` file uses its format catalog: `<name>.sas7bcat`, then `formats.sas7bcat`, beside the data file. `--sas7bcat <file>` names one explicitly. If no catalog is found, the command fails with a hint instead of silently writing codes. `--metadata` then includes each labeled SAS variable's `value_labels`. `--sentinels-as label` uses the same catalog to label only the sentinels `.A`-`.Z` & `._`, leaving the values as codes unless `--value-labels` is also given. `--metadata` lists sentinel labels as `MISSING_A`, etc.

```bash
qsv readstat --sas7bcat formats.sas7bcat survey.sas7bdat --output survey_labelled.csv
```

> [!NOTE]
> **Numeric variables arrive as floats.** These formats store every numeric as a double, so an integer-looking column converts with a decimal point — a `YEAR` of `1948` becomes `1948.0`, and a coded `sex` of `1` becomes `1.0`. `QSV_POLARS_FLOAT_PRECISION` controls how many decimal places are written (see [Environment Variables](Environment-Variables)).
>
> `--compress-numeric` writes such variables as integers (`1948`, `1`) when every value in them is a whole number ([#4661](https://github.com/dathere/qsv/issues/4661)).

### Variable metadata

`--metadata csv|json|pretty-json` dumps what these files carry *about* their variables — variable labels, value labels, missing-value codes, measure & display settings, file encoding — instead of the data itself.

```bash
# machine-readable, for a documentation pipeline
qsv readstat --metadata pretty-json panel.dta > panel_dictionary.json
```

> [!NOTE]
> In the JSON forms the per-variable array is named **`columns` for SAS** and **`variables` for Stata/SPSS**, and the keys inside it differ by family too. The `csv` form flattens whichever shape it finds, deriving its columns from the data, so you do not have to branch on the source package.

### A data dictionary from the file's own metadata

`--dictionary <file>` writes, alongside the CSV, a draft 2020-12 **JSON Schema data dictionary** in the same shape `describegpt --dictionary` writes — but built from the file's own metadata, **with no LLM involved** ([#4728](https://github.com/dathere/qsv/issues/4728)). Name it `<stem>.schema.json` after the CSV and `viz smart` finds it on its own.

```bash
qsv readstat --dictionary survey.schema.json survey.sav -o survey.csv
qsv validate survey.csv survey.schema.json      # validate against it
qsv viz smart survey.csv                        # picks up survey.schema.json
```

- Variable labels become each column's `title`; value labels go under `x-qsv.value_labels`; SPSS declared missing values under `x-qsv.missing_values`; SPSS measure becomes `x-qsv.role` (`measure` / `dimension`).
- `enum` is added only when the labels cover every value written, so `validate` never rejects the data the dictionary describes.
- It describes the CSV **as written** — `--value-labels`, `--compress-numeric`, `--select`/`--limit`/`--sample` all shape it — and records the options used under `x-qsv.readstat_flags`, which is what lets [`writestat`](#writestat) undo them.

### Memory & ordering

> [!WARNING]
> **SPSS portable (`.por`) files are read whole.** There is no chunked reader for `.por` upstream, so `--batch` does **not** bound its memory — peak usage scales with the file size. This is the only reason the command is marked 🤯; every other supported format streams with constant memory. For a large `.por`, convert on a machine with headroom (or ask the publisher for a `.sav`).
>
> SPSS `.sav`/`.zsav` files are also read whole while their user-defined missing values are tracked: with `--sentinels-as value|label`, or by the default sentinel check below when a variable declares missing values. Pass `--sentinels-as none` to stream them.

**`--jobs` trades memory, not order.** Row order is preserved at *any* `--jobs` setting. Above one thread the readers take a chunk-interleaving path, and out-of-order chunks are buffered back into source order — which costs memory, not correctness. The default of `1` therefore keeps memory flat; raise it to speed up large uncompressed files.

> [!NOTE]
> **Stata extended missing values** (`.a` through `.z`) come out as empty cells in every storage type, like ordinary missing values ([#4627](https://github.com/dathere/qsv/issues/4627)). To keep them, use `--sentinels-as value|label`, which also works for SAS and SPSS user-defined missing values ([#4625](https://github.com/dathere/qsv/issues/4625)).
>
> **Dropped sentinels are reported** ([#4708](https://github.com/dathere/qsv/issues/4708)). Without `--sentinels-as`, `readstat` still writes them as empty cells, but warns at the end how many it dropped, in which variables, with an example:
> ```
> 5 sentinels (user-defined missing values) in 3 variables (income, rating, name) were written as empty cells, e.g. 99 in income. Use --sentinels-as value to keep them, or --sentinels-as none to skip this check.
> ```
> The CSV output is the same either way. `--sentinels-as none` skips the check. It is also skipped at `--jobs` above 1, because tracking sentinels reads the file on a single thread. For SPSS files that declare missing values, the check costs about +76% time and reads the file whole (see above).

### Current limitation — conversion only

> [!NOTE]
> **`readstat` is a standalone conversion command** ([#4542](https://github.com/dathere/qsv/issues/4542) remains open). SAS/Stata/SPSS files are **not** yet transparently readable as input by other qsv commands the way `.zip` / `.gz` / Parquet inputs are — `qsv stats data.sas7bdat` will not work. Convert to CSV first. To carry the variable metadata along, use `--dictionary`, which `validate`, `viz smart` and `writestat` read.

`readstat` rides on the `polars` feature (✨🤯🐻‍❄️🚀) — it is in `qsv`, `qsvpy*` and `qsvmcp`, but **not** in `qsvlite` or `qsvdp`, and like `viz` it is absent from the big-endian targets (s390x, ppc64 BE). See [Binary Variants](Binary-Variants).

See also: [`/docs/help/readstat.md`](https://github.com/dathere/qsv/blob/master/docs/help/readstat.md), [`excel`](#excel) — the spreadsheet equivalent, [`stats`](Aggregation-and-Statistics#stats), [`describegpt`](AI-and-Documentation#describegpt), [MCP Server](MCP-Server) — exposed to LLM clients as the `qsv_readstat` tool, [Recipe: Round-Trip SAS / Stata / SPSS](Recipe-Round-Trip-SAS-Stata-SPSS).

## `writestat`

The inverse of [`readstat`](#readstat): write a CSV as an SPSS (`.sav`, `.por`), Stata (`.dta`) or SAS transport (`.xpt`) file ([#4728](https://github.com/dathere/qsv/issues/4728)).

> [!WARNING]
> **EXPERIMENTAL.** Check the files it writes in the package that will read them before relying on them.

The format comes from the `--output` extension, or `--format sav|por|dta|xpt|xpt5|xpt8` (`.xpt` is transport v8 by default). `--compress` writes a bytecode-compressed `.sav`. Compressed `.zsav` files and `.sas7bdat` datasets can't be written. `--output` is required; the CSV can come from stdin.

**The round trip.** Hand `writestat` the dictionary [`readstat --dictionary`](#a-data-dictionary-from-the-files-own-metadata) wrote, and the file comes back **with its metadata**: variable labels, value labels, SPSS missing values (discrete, range and string), measures, alignments, display widths & formats, the file label and SAS dataset name — each where the output format can hold it. What `readstat` did to write the CSV is undone: values decoded by `--value-labels` go back to their codes, and `--sentinels-as` sentinels become declared missing values again. Round trips are identical for every SPSS `.sav` fixture and for the SAS fixtures written as transport v5 and v8.

```bash
# SPSS → CSV (+ dictionary) → back to SPSS, metadata intact
qsv readstat --dictionary survey.schema.json survey.sav -o survey.csv
qsv writestat --dictionary survey.schema.json survey.csv -o survey2.sav

# the same data as a Stata file
qsv writestat --dictionary survey.schema.json survey.csv -o survey.dta

# no dictionary: column types are inferred from the CSV
qsv writestat data.csv -o data.xpt
```

A dictionary from `describegpt --dictionary` works too — its titles become variable labels.

For a worked, verified example — edit the CSV in between, prove the metadata survived, and see what `--lossy` drops going to Stata — see [Recipe: Round-Trip SAS / Stata / SPSS](Recipe-Round-Trip-SAS-Stata-SPSS).

**Refuses rather than silently dropping.** Metadata the output format can't hold — value labels & missing values in SAS transport and SPSS portable files, missing values & file labels in Stata, labels too long for SAS transport, column names Stata would rename, Stata tagged missing values — is an error. So are numbers a format would lose: in a SAS transport (`.xpt`) file, numbers beyond ±7.2e75 and *(Unreleased, after 29.0.0: [dathere/qsv#5103](https://github.com/dathere/qsv/pull/5103))* non-zero numbers closer to 0 than ±5.4e-79 (16^-65, the smallest IBM float), which it would write as missing (or, below ±2.2e-308, as 0). *(Unreleased, after 29.0.0: [dathere/qsv#5103](https://github.com/dathere/qsv/pull/5103).)* SPSS portable (`.por`) files have no such floor: they keep numbers this small, even below ±2.2e-308. `--lossy` writes the file anyway and warns about each thing left out; for numbers, the warning names the column and an example value. Names a format can't hold at all (too long, or not valid SPSS variable names in `.sav`/`.por`) are always an error; fix them first with [`rename`](Transform-and-Reshape) or `safenames`.

| Flag | Description |
|---|---|
| `--dictionary <file>` | JSON Schema data dictionary giving the variable metadata & types |
| `--format <fmt>` | `sav`, `por`, `dta`, `xpt`, `xpt5`, `xpt8` — when not implied by `--output` |
| `--lossy` | Write even if metadata has to be left out, warning about each |
| `--compress` | Bytecode-compress an SPSS `.sav` |
| `--table-name <name>` | Dataset name in a SAS transport file |

`writestat` is gated with `readstat` (✨🤯🐻‍❄️) — the same binaries carry it. See [`/docs/help/writestat.md`](https://github.com/dathere/qsv/blob/master/docs/help/writestat.md).

## `to`

CSV → other formats. Subcommands: `parquet`, `xlsx`, `ods`, `sqlite`, `postgres`, `datapackage`. Each can take multiple input CSVs (or a directory, or a `.infile-list`).

**Example: convert NYC 311 to Parquet with zstd compression**

```bash
qsv to parquet --infer-len 0 output_dir/ NYC_311_SR_2010-2020-sample-1M.csv
ls output_dir/
# NYC_311_SR_2010-2020-sample-1M.parquet
```

The `parquet` subcommand needs the `polars` feature. Default compression is zstd; override with `--compression {zstd,gzip,snappy,lz4raw,uncompressed}` and `--compress-level N`.

Column types are inferred from the first 1,000 rows by default (or taken from a current `<file>.pschema.json`, e.g. from `qsv schema --polars`). If a later value doesn't fit an inferred type, the whole conversion fails — on this file, a ZIP+4 such as `48090-2123` deep in the `Incident Zip` column, which the first rows make look like integers. `--infer-len 0` scans every row before choosing types; a larger `--infer-len N` is the cheaper middle ground. `to parquet` also refuses to overwrite an existing `.parquet` file in the output directory — delete it first when re-running.

> [!NOTE]
> `--all-strings` writes every column as text by reading it as text from the start, so type inference can't fail and leading zeros (`00501`) are kept; `--infer-len`, any `.pschema.json` and `--try-parse-dates` are not used with it ([#4807](https://github.com/dathere/qsv/pull/4807)).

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

> The two-value check is case- and whitespace-insensitive, so `True`/`False`/`false`/`TRUE` is a boolean column, and a padded value like ` True ` converts to `true` even without `--trim` ([#4830](https://github.com/dathere/qsv/pull/4830)).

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

qsv inspects each input and, when it recognizes a non-CSV "special format," converts it to delimited text before the command runs.

**Transparent auto-decompression.** Compressed inputs just work — no manual unpack step:

- **Local `.zip` inputs** (and lookup tables) — the first tabular entry is extracted automatically.
- **Compressed remote sources** (`.gz` / `.zlib` / `.zst`) for lookup tables and `get` / `dc:` ingests — streamed and decompressed on the fly.
- `.sz` (Snappy) is auto-handled by most commands.

**Zip selection is consistent.** The command-level "extract all entries" path (`cat`, `sqlp`, `to`, `validate`, `scoresql`) and the reader-level "first tabular entry" path (every other command) share one zip module with a single rule: entries are returned **tabular-first** (CSV/TSV/TAB/SSV before other supported formats), so a single-input command and a `Config`-only command (`stats`, `count`, …) pick the *same* entry from a mixed multi-entry zip. A zip with **no supported entry errors clearly**.

**Conversion failures are errors.** When a detected special-format input — Avro, Parquet, Arrow IPC, JSON, JSONL, or a gzip/zlib/zstd/snappy-compressed CSV/TSV/SSV — fails to convert, qsv reports it and exits **non-zero**, as it does for `.zip`, rather than reading the original (often binary) bytes as delimited text.

**JSONL keys that appear late become columns.** A JSONL/NDJSON input's columns are inferred from the whole file, so a key that first appears deep in the file (e.g. on row 150) becomes a column, empty in the rows without it. In 29.0.0 only the first 100 rows were used, and such a key was silently dropped. A current `<file>.pschema.json` still decides the columns; keys it doesn't list are ignored. *(Unreleased, after 29.0.0: [dathere/qsv#5125](https://github.com/dathere/qsv/pull/5125).)* Object and array values are written as their JSON text (`{"k": 1}`, `["a", "b"]`), so files with nested values convert instead of failing with "CSV format does not support nested data". *(Unreleased, after 29.0.0: [dathere/qsv#5127](https://github.com/dathere/qsv/pull/5127).)*

**`sqlp` and `joinp` refuse JSONL inputs.** They read their positional inputs with Polars' CSV reader rather than through this conversion, so a `.jsonl`/`.ndjson` input (also `.jsonl.sz`) is an error. For `sqlp`, query the file with [`read_ndjson()`](SQL-and-Polars#reading-other-formats-table-functions) and `SKIP_INPUT`. For `joinp`, convert it with [`jsonl`](#jsonl) first. In 29.0.0 the file was read as CSV without a warning, so the first JSON line became the header. *(Unreleased, after 29.0.0: [dathere/qsv#5128](https://github.com/dathere/qsv/pull/5128).)*

If you genuinely want to read the raw bytes as delimited text, opt in explicitly with the `QSV_SKIP_FORMAT_CHECK` environment variable (see [Environment Variables](Environment-Variables)).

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
- [Binary Variants](Binary-Variants) — which builds include `readstat` / `writestat`
- [SQL & Polars](SQL-and-Polars) — `sqlp` reads Parquet / Arrow / JSONL inline
- [Stats Cache & Caching](Stats-Cache-and-Caching) — `tojsonl` benefits from the cache
- [Integrations](Integrations) — using `to postgres` with DataPusher+, DuckDB workflows
- [Cookbook → Build a Data Pipeline](Recipe-Build-a-Data-Pipeline)
