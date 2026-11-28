# Transform & Reshape

**Tier:** [Intermediate](Tier-Legend)
**Commands covered:** `apply`, `applydp`, `behead`, `cat`, `datefmt`, `edit`, `enum`, `explode`, `fill`, `fixlengths`, `fmt`, `implode`, `input`, `pseudo`, `rename`, `replace`, `reverse`, `safenames`, `sort`, `sortcheck`, `transpose`

> [!NOTE]
> Per-command flag reference lives in [`/docs/help/`](https://github.com/dathere/qsv/tree/master/docs/help). This page is the *workflow* layer — when to reach for each command and how they compose.

These are the **pre-analysis** commands. Most data pipelines start by cleaning column names, fixing encoding, dropping bad rows, normalizing dates, and sorting — before any stats, joins, or validation.

## Quick decision table

| If you want to… | Use | Notes |
|---|---|---|
| Normalize encoding / skip preamble / strip BOM | `input` | Should be the first command in most pipelines |
| Make column names DB- or CKAN-safe | `safenames` | Lowercase, snake_case, dedupe, length cap |
| Rename specific columns | `rename` | Pair-wise or all-at-once |
| Drop columns the cheap way | `select '!cols'` | See [Selection & Inspection → select](Selection-and-Inspection#select) |
| Run NLP / dates / currency / sentiment transformations | `apply` | The Swiss-army knife |
| Slim version of `apply` for DataPusher+ | `applydp` | `qsvdp` only |
| Format dates to ISO 8601 | `datefmt` | 19 input formats auto-detected |
| Regex replace across fields | `replace` | Multithreaded with an index |
| Pseudonymize a column (stable mapping) | `pseudo` | Same input value always maps to the same ID |
| Forward-fill missing values | `fill` | With `--groupby` to scope to groups |
| Detect / blank null sentinels (`NULL`, `N/A`) | `denull` | Frees a numeric column mis-typed as String; `--apply` blanks per-column |
| Add row numbers / UUIDs / a constant column | `enum` | Supports uuid4 and uuid7 |
| Split a multi-valued column into rows | `explode` | E.g., `"red\|blue\|green"` → 3 rows |
| Collapse rows by key, joining a column | `implode` | The inverse of `explode` |
| Reshape: long ↔ wide | `transpose` | `--long <cols>` flips wide to long |
| Concatenate CSVs (rows or columns) | `cat` | Supports directory & `.infile-list` input |
| Repair ragged rows | `fixlengths` | Pads short rows; truncates long ones |
| Convert fixed-width text (no delimiters) → CSV | `fixedwidth` | Auto-detects a `#1,10,15` position comment; round-trips `table --align leftfwf` |
| Strip the header row | `behead` | For piping headerless data |
| Change delimiter / line endings / quoting | `fmt` | RFC 4180 by default; supports ASCII RS/US delimited |
| Edit a single cell at row × column | `edit` | Surgical fix |
| Sort by one or more columns | `sort` | Lex / natural / numeric / random / unique |
| Verify a file is already sorted | `sortcheck` | Cheap precondition for `dedup --sorted` |
| Reverse row order | `reverse` | Constant memory with an index |

## `input`

The "normalize my CSV before anything else" command. Handles non-UTF-8 encoding, BOM, preamble lines, custom quoting, custom escape characters, and trims whitespace.

**Example: a legacy export with 3 preamble lines and ISO-8859-1 encoding**

```bash
# Step 1: transcode to UTF-8 (input itself is lossy by default)
iconv -f ISO-8859-1 -t UTF-8 legacy.csv -o legacy-utf8.csv

# Step 2: skip the preamble, trim whitespace
qsv input --skip-lines 3 --trim-headers --trim-fields legacy-utf8.csv > clean.csv
```

**Example: a CSV with `#` comment lines and ragged whitespace**

```bash
qsv input --comment '#' --trim-fields data.csv > clean.csv
```

**Example: auto-detect and skip a preamble**

```bash
qsv input --auto-skip exports/2024-q4.csv > q4.csv
```

`--auto-skip` sniffs the file for preamble records — useful for inconsistent vendor exports.

See also: [`/docs/help/input.md`](https://github.com/dathere/qsv/blob/master/docs/help/input.md), [`sniff`](Selection-and-Inspection#sniff), [Troubleshooting → UTF-8](Troubleshooting).

## `safenames`

Make column headers safe for PostgreSQL, CKAN, BigQuery, and most other databases: lowercase, snake_case, deduplicate, cap at 60 bytes. Built for [DataPusher+](https://github.com/dathere/datapusher-plus) but generally useful.

**Example: clean headers from a NYC Open Data export**

```bash
qsv safenames "311_Service_Requests.csv" > clean_headers.csv
```

Header `"Complaint Type"` becomes `complaint_type`; `"Incident Address"` becomes `incident_address`; `"_id"` is reserved by CKAN and gets renamed to `reserved__id`.

**Example: audit how many unsafe headers exist (without rewriting)**

```bash
qsv safenames --mode V exports/messy.csv
# stderr: 6 header/s
# 1 duplicate/s: "c1:2"
# 4 unsafe header/s: ["12_col", "Col with Embedded Spaces", "", "Column!@Invalid+Chars"]
```

**Example: JSON audit for CI/CD gates**

```bash
qsv safenames --mode J exports/messy.csv | jq '.unsafe_headers | length'
```

**Modes** are selected by the first character of `--mode` (case matters for `s`/`S`, `v`/`V`, and `j`/`J`):

| Mode | What it does |
|------|--------------|
| `c`/`C` conditional | Check first before renaming; preserves "quoted identifiers" (mixed case with embedded spaces). |
| `a`/`A` always (default) | Rename every header, even safe ones. |
| `s` safer | Like always, but collapses runs of non-alphanumeric characters into a single `_` (ASCII-only). Equivalent to always + `--collapse`. |
| `S` Safer (unicode) | Like `s`, but preserves unicode letters & numbers instead of stripping to ASCII. Equivalent to always + `--collapse` + `--unicode`. |
| `v` verify | Count unsafe headers; result to stderr. |
| `V` Verbose | Like verify, but also lists header count, duplicates, and unsafe & safe headers. |
| `j` JSON | Verbose data as minified JSON to stdout. |
| `J` Pretty JSON | Verbose data as pretty-printed JSON. |

**Example: safer mode collapses repeated separators**

With the default `always` mode, `"Column!@Invalid+Chars"` becomes `column__invalid_chars` (double underscore). The `s` mode collapses the run into a single `_`:

```bash
qsv safenames --mode s data.csv
# "Column!@Invalid+Chars" -> column_invalid_chars
```

**Example: preserve unicode letters with Safer (`S`) mode**

The `S` mode keeps accented and non-ASCII letters/numbers instead of stripping them to ASCII. Given a header `"Café #5"`, `--mode S` yields `café_5`, whereas the ASCII `--mode s` strips the accent to `caf_5`:

```bash
qsv safenames --mode S data.csv
```

The `--collapse` and `--unicode` flags expose the same behavior independently and compose with **any** mode (including the verify & JSON report modes, so the report reflects the "safer" rewrite). `--collapse` is implied by `--mode s` and `--mode S`; `--unicode` is implied by `--mode S`:

```bash
qsv safenames --mode j --collapse --unicode data.csv
```

See also: [`/docs/help/safenames.md`](https://github.com/dathere/qsv/blob/master/docs/help/safenames.md), [Recipe: CKAN Integration](Recipe-CKAN-Integration), [`applydp`](#applydp).

## `rename`

Bulk rename columns. Takes a positional argument that is the new comma-separated header list (which replaces *all* headers), or `--pairwise old1,new1,old2,new2` for targeted renames.

**Example: rename two specific columns**

```bash
qsv rename --pairwise 'AccentCity,City,Population,Pop' wcp.csv > renamed.csv
```

**Example: replace all column names with generic `_col_1`, `_col_2`, …**

```bash
qsv rename _all_generic data.csv
```

**Example: add headers to a headerless CSV**

```bash
qsv rename 'id,timestamp,user,action' --no-headers events.csv
```

See also: [`/docs/help/rename.md`](https://github.com/dathere/qsv/blob/master/docs/help/rename.md), [`safenames`](#safenames), [`select`](Selection-and-Inspection#select).

## `apply`

The big toolbox: run a chain of operations (`trim`, `upper`, `lower`, `len`, `replace`, `mtrim`, `regex_replace`, …) against one or more columns. Its `operations` subcommand runs NLP operations for sentiment, similarity, eudex phonetic hashing, and name-gender inference (`gender_guess`), among ~40 others. For date arithmetic use [`datefmt`](#datefmt) or `apply calcconv`; for geocoding use the dedicated [`geocode`](Geospatial#geocode) command (`apply` has no geocode submodule).

**Example: clean a name column — trim, title-case, drop parentheticals**

```bash
qsv apply operations trim,titlecase 'Full Name' contacts.csv \
  | qsv apply operations mtrim 'Full Name' --comparand '()' > clean_contacts.csv
```

**Example: sentiment analysis on NYC 311 complaint descriptors**

```bash
qsv apply operations sentiment 'Descriptor' \
  --new-column sentiment_score \
  NYC_311_SR_2010-2020-sample-1M.csv > with_sentiment.csv
```

**Example: phonetic hash for fuzzy name matching**

```bash
qsv apply operations eudex 'Last Name' --new-column phonetic_key voters.csv > voters_keyed.csv
```

**Example: censor profanity in a feedback column**

```bash
qsv apply operations censor 'Feedback' feedback.csv > clean_feedback.csv
```

**Example: name-gender inference for demographic reporting (with disclaimers — see [`genai-disclaimer`](Claude-Cowork-Plugin))**

```bash
qsv apply operations gender_guess 'First Name' --new-column inferred_gender voters.csv
```

See also: [`/docs/help/apply.md`](https://github.com/dathere/qsv/blob/master/docs/help/apply.md), [`applydp`](#applydp) — slimmed-down for CKAN, [`luau`](Scripting-Luau-Python#luau), [`py`](Scripting-Luau-Python#py).

## `applydp`

`apply` without the NLP/AI features — purpose-built for [DataPusher+](https://github.com/dathere/datapusher-plus). Available only in the `qsvdp` binary variant. Use this when you need DataPusher+-compatible operations (trim, upper, lower, replace, mtrim, cast, calc) in a tiny binary.

**Example: typical CKAN cleanup pipeline**

```bash
qsvdp applydp operations trim,lower 'Email' contacts.csv \
  | qsvdp applydp operations cast 'Amount' --comparand integer > clean.csv
```

See also: [`/docs/help/applydp.md`](https://github.com/dathere/qsv/blob/master/docs/help/applydp.md), [Binary Variants](Binary-Variants), [Recipe: CKAN Integration](Recipe-CKAN-Integration).

## `datefmt`

Format dates. Recognizes [19 input formats](https://docs.rs/qsv-dateparser/latest/qsv_dateparser/#accepted-date-formats) automatically — no need to specify the input format.

**Example: normalize NYC 311 "Created Date" to ISO 8601**

```bash
qsv datefmt 'Created Date' NYC_311_SR_2010-2020-sample-1M.csv > iso.csv
```

The default output drops a midnight time: `08/25/2010 12:00:00 AM` becomes `2010-08-25`, while other rows keep theirs (`2019-04-18T21:55:45+00:00`). If a column mixes the two, `timebucketp` *(unreleased)* reads the dates as midnight. To keep the column uniform anyway, add `--keep-zero-time`, or a full `--formatstr` such as `'%Y-%m-%dT%H:%M:%S'`. See [Recipe: Time Buckets](Recipe-Time-Buckets).

**Example: extract year-month into a new column for grouping**

```bash
qsv datefmt 'Created Date' \
  --formatstr '%Y-%m' \
  --new-column year_month \
  NYC_311_SR_2010-2020-sample-1M.csv > with_ym.csv
```

**Example: format all columns ending in `_date` (case-insensitive)**

```bash
qsv datefmt '/(?i)_date$/' transactions.csv > transactions_iso.csv
```

**Example: ISO week number for weekly reporting**

```bash
qsv datefmt 'Created Date' --formatstr '%V' --new-column iso_week NYC_311.csv
```

See also: [`/docs/help/datefmt.md`](https://github.com/dathere/qsv/blob/master/docs/help/datefmt.md), [chrono strftime specifiers](https://docs.rs/chrono/latest/chrono/format/strftime/), [Recipe: Date Enrichment](Recipe-Date-Enrichment).

## `replace`

Regex find-and-replace. Multithreaded with an index. Applies to each field individually.

**Example: redact emails from a public release**

```bash
qsv replace '[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}' '<EMAIL>' raw.csv > public.csv
```

**Example: normalize phone formats**

```bash
qsv replace '\((\d{3})\)\s*(\d{3})-(\d{4})' '$1-$2-$3' contacts.csv > normalized.csv
```

**Example: case-insensitive cleanup of "N/A" sentinels into empty cells**

```bash
qsv replace -i '^(N/A|NA|null|none|-)$' '' messy.csv > cleaned.csv
```

See also: [`/docs/help/replace.md`](https://github.com/dathere/qsv/blob/master/docs/help/replace.md), [`search`](Selection-and-Inspection#search), [`apply operations regex_replace`](#apply).

## `pseudo`

Deterministic pseudonymization: the same input value always gets the same identifier, even across rows.

**Example: replace customer names with stable IDs for analytics export**

```bash
qsv pseudo 'Customer Name' \
  --start 1000 --increment 1 \
  --formatstr 'CUST-{}' \
  transactions.csv > pseudonymized.csv
```

Mary → `CUST-1000`, John → `CUST-1001`, Mary again → `CUST-1000` (same ID).

**Example: pseudonymize multiple columns**

```bash
qsv pseudo 'Patient ID' --formatstr 'PT-{}' raw.csv \
  | qsv pseudo 'Provider' --formatstr 'PRV-{}' > deidentified.csv
```

For irreversible (one-way) hashing, see [`blake3`](Indexing-Compression-Diff#blake3).

See also: [`/docs/help/pseudo.md`](https://github.com/dathere/qsv/blob/master/docs/help/pseudo.md), [`enum`](#enum), [`blake3`](Indexing-Compression-Diff#blake3), [Cookbook → Clean & Normalize](Recipe-Clean-and-Normalize).

## `fill`

Fill empty values. Forward-fill (default), first-value-fill, backfill, or constant default. Optional `--groupby` scopes the fill within group boundaries.

**Example: forward-fill a sparse "Region" column inside each "Country" group**

```bash
qsv fill --groupby Country Region wcp.csv > filled.csv
```

**Example: replace all empty `Population` cells with `0`**

```bash
qsv fill --default 0 Population wcp.csv > zerofilled.csv
```

**Example: backfill missing dates from the first valid value**

```bash
qsv fill --backfill 'Open Date' events.csv > backfilled.csv
```

See also: [`/docs/help/fill.md`](https://github.com/dathere/qsv/blob/master/docs/help/fill.md), [`apply`](#apply), [Recipe: Clean & Normalize](Recipe-Clean-and-Normalize).

## `denull`

Detect **null sentinels** — literal text like `NULL` or `N/A` standing in for a missing value. Because the cell holds a *value*, [`stats`](Aggregation-and-Statistics#stats) types the whole column as `String`: its `nullcount` stays 0, no quartiles are computed, and everything downstream degrades quietly — `viz smart` drops the column, `schema` calls it a string, and `describegpt` describes a category that isn't one.

`denull` scans each column **once, in bounded memory** (a 434 MB, 86-column file peaks at ~40 MB), and CONFIRMS a column only when every non-numeric value it holds is a known sentinel and at least two distinct numeric values remain. Columns are REJECTED — with the reason — when they can't be promoted anyway (an off-vocabulary value like `OK`, zero-padded codes like `007`, or more than `--max-distinct` distinct non-numeric values). Numeric sentinels (`-999`, `9999`) are deliberately **not** detected: they parse as valid numbers, so no scan can tell them from real data.

By default `denull` only **reports**; pass `--apply` to rewrite the data, blanking sentinels **per column** in the columns it confirmed — something a single [`replace`](#replace) pass can't do, since it applies one regex across all selected columns.

**Example: report sentinels (report to stdout, data untouched)**

```bash
qsv denull data.csv
```

**Example: scan specific columns and emit a JSON report**

```bash
qsv denull -s HoleDepth,WellDepth,CasingDepth --json data.csv
```

**Example: teach it a site-specific marker, then blank sentinels into a clean file**

```bash
qsv denull --add-vocab "no reading,not recorded" --apply data.csv -o clean.csv
```

Once blanked, `stats` treats those cells as genuinely missing (excluded from mean/stddev/quartiles, counted in `nullcount`/`sparsity`). `denull` is the detect-and-blank complement to [`describegpt --infer-null-values`](AI-and-Documentation#describegpt), which has an LLM *propose* sentinels (including numeric/categorical ones) for human confirmation without ever rewriting the data.

See also: [`/docs/help/denull.md`](https://github.com/dathere/qsv/blob/master/docs/help/denull.md), [`fill`](#fill), [`stats`](Aggregation-and-Statistics#stats), [Recipe: Clean & Normalize](Recipe-Clean-and-Normalize).

## `enum`

Add a column of incremental numbers, UUIDs, or a constant value. Also can copy an existing column.

**Example: add a UUID v7 (time-ordered) to NYC 311 rows for downstream joins**

```bash
qsv enum --uuid7 --new-column row_id NYC_311_SR_2010-2020-sample-1M.csv > with_id.csv
```

**Example: tag every row with a constant "import_batch" identifier**

```bash
qsv enum --constant 'batch-2024-12-01' --new-column batch raw.csv > tagged.csv
```

**Example: duplicate a column for a downstream tool that wants both raw and normalized**

```bash
qsv enum --copy 'Email' --new-column email_raw \
  contacts.csv \
  | qsv apply operations lower 'Email' > normalized.csv
```

See also: [`/docs/help/enum.md`](https://github.com/dathere/qsv/blob/master/docs/help/enum.md), [`pseudo`](#pseudo), [`blake3`](Indexing-Compression-Diff#blake3).

## `explode`

Split a column with multi-valued cells into multiple rows.

**Example: a CKAN dataset's "Tags" field is `|`-delimited**

```bash
# tags column: "energy|renewable|solar"
qsv explode Tags '|' datasets.csv > one_tag_per_row.csv
```

After exploding, you can run `frequency Tags` to see the tag distribution.

**Example: explode after splitting on commas (note: needs careful quoting)**

```bash
qsv explode 'Skills' ',' resumes.csv > one_skill_per_row.csv
```

See also: [`/docs/help/explode.md`](https://github.com/dathere/qsv/blob/master/docs/help/explode.md), [`implode`](#implode) — the inverse, [`frequency`](Aggregation-and-Statistics#frequency).

## `implode`

Inverse of `explode`: collapse rows sharing a key into a single row, joining a value column with a separator. Drops all other columns by default. Use `--sorted` if input is already key-sorted to stream with bounded memory.

**Example: rebuild a comma-separated tags column from exploded rows**

```bash
qsv implode -k dataset_id -v Tag ',' exploded.csv > recombined.csv
```

**Example: aggregate after group-wise stats**

```bash
# Get a per-Country list of cities in wcp
qsv implode --sorted -k Country -v AccentCity '; ' wcp_sorted.csv > cities_by_country.csv
```

See also: [`/docs/help/implode.md`](https://github.com/dathere/qsv/blob/master/docs/help/implode.md), [`explode`](#explode), [`sort`](#sort) (often a prerequisite).

## `transpose`

Swap rows and columns. Use `--multipass` for large datasets that don't fit in memory. Use `--long <cols>` (a column selection) to convert wide-format data into long-format with column-name identifiers.

**Example: convert a quarterly pivot (Region × Quarter columns) into long format**

```bash
qsv transpose --long 'Region' quarterly_pivot.csv > long.csv
```

**Example: rotate a small wcp slice for inspection**

```bash
qsv slice --len 1 wcp.csv | qsv transpose
```

See also: [`/docs/help/transpose.md`](https://github.com/dathere/qsv/blob/master/docs/help/transpose.md), [`pivotp`](SQL-and-Polars#pivotp) — the Polars-powered alternative.

## `cat`

Concatenate CSVs by row or by column. Supports a directory or an `.infile-list` as input.

**Example: concatenate 12 monthly NYC 311 exports**

```bash
qsv cat rows nyc311-2024-*.csv -o nyc311-2024.csv
```

**Example: same, but tag each row with its source filename**

```bash
qsv cat rowskey --group fname --group-name source_file \
  nyc311-2024-*.csv -o nyc311-2024-tagged.csv
```

**Example: a side-by-side join via column-wise concatenation (when row order matches)**

```bash
# leftside.csv has Country,City; rightside.csv has Country,Population
qsv cat columns leftside.csv rightside.csv -o side_by_side.csv
```

**Example: concat every CSV in a directory**

```bash
qsv cat rows exports/2024/ -o full_year.csv
```

See also: [`/docs/help/cat.md`](https://github.com/dathere/qsv/blob/master/docs/help/cat.md), [`join`](Joins-and-Set-Ops#join), [`sqlp`](SQL-and-Polars#sqlp) (use SQL `UNION ALL` if you want filtering+concat in one step).

## `fixlengths`

Pad short rows with empty fields or truncate long ones. Use when a CSV is ragged.

**Example: a legacy ERP export with inconsistent row widths**

```bash
qsv fixlengths legacy-erp.csv > fixed.csv
```

By default it pads up to the widest row. Use `--length N` to force a specific width.

See also: [`/docs/help/fixlengths.md`](https://github.com/dathere/qsv/blob/master/docs/help/fixlengths.md), [`input`](#input).

## `fixedwidth`

Convert **fixed-width text** — fields at fixed byte-column positions, with no delimiters at all — to CSV. This is the format mainframe and legacy-system extracts still arrive in, where a "column" is defined by where it *starts*, not by a comma.

By default `fixedwidth` expects the first line to be a **comment enumerating each column's 1-based starting byte position**, comma-separated and prefixed with `#` (e.g. `#1,10,15`). That is exactly the format [`table --align leftfwf`](Selection-and-Inspection#table) emits — so fixed-width output **round-trips** back to CSV with no manual measuring:

```bash
qsv table --align leftfwf data.csv | qsv fixedwidth > roundtrip.csv
```

Each field runs from its starting position up to (but not including) the next column's starting position — or to end-of-line for the last column. Trailing whitespace in each field is trimmed.

**Example: an extract from an external system, with no header comment**

When the input comes from somewhere that doesn't emit qsv's `#...` comment, state the layout explicitly. Give 1-based **start positions**:

```bash
qsv fixedwidth --positions 1,10,15 mainframe_extract.txt
```

…or give **widths** instead — the two are mutually exclusive:

```bash
qsv fixedwidth --widths 9,5,20 mainframe_extract.txt
```

`--positions` also **overrides** a `#...` header comment when the input has one but you know it's wrong.

> **Tip:** positions and widths are counted in **bytes**, not characters. For non-ASCII fixed-width data, make sure the byte offsets match what the producing system actually wrote.

See also: [`/docs/help/fixedwidth.md`](https://github.com/dathere/qsv/blob/master/docs/help/fixedwidth.md), [`fixlengths`](#fixlengths), [`fmt`](#fmt).

## `fmt`

Change output delimiter, line endings, or quoting style. Use to write TSV / SSV / Excel-friendly CSV / ASCII-delimited output.

**Example: TSV output**

```bash
qsv fmt --out-delimiter '\t' data.csv > data.tsv
```

**Example: Excel-friendly CSV (CRLF endings + quote everything)**

```bash
qsv fmt --crlf --quote-always data.csv > excel-friendly.csv
```

**Example: ASCII RS/US delimited output (for tools that can't handle commas in fields)**

```bash
qsv fmt --ascii data.csv > data.ascii
```

See also: [`/docs/help/fmt.md`](https://github.com/dathere/qsv/blob/master/docs/help/fmt.md), [Conversion & I/O](Conversion-and-IO).

## `behead`

Drop the header row. Useful before piping into commands that expect headerless input or before concatenating multiple files that share headers.

**Example: combine month-by-month exports, keeping only the first header**

```bash
qsv headers --just-names exports/2024-01.csv > combined.csv
for f in exports/2024-*.csv; do
  qsv behead "$f" >> combined.csv
done
```

(Prefer `qsv cat rows exports/2024-*.csv` — it does the same thing in one step. Use `behead` when you need more custom control.)

See also: [`/docs/help/behead.md`](https://github.com/dathere/qsv/blob/master/docs/help/behead.md), [`cat`](#cat), [`headers`](Selection-and-Inspection#headers).

## `edit`

Change a single cell at the given row and column. Surgical for those "fix one bad value" moments.

**Example: correct a typo in a known cell**

```bash
# Set row 0 (first data row), "color" column, to "green"
qsv edit items.csv color 0 green > fixed.csv
```

`color` can be the column name or 0-based index. If it's a number, it's interpreted as an index.

See also: [`/docs/help/edit.md`](https://github.com/dathere/qsv/blob/master/docs/help/edit.md), [`replace`](#replace), [`apply`](#apply).

## `sort`

Sort by one or more columns: lexicographically, numerically, naturally (`item1, item2, item10`), with reverse and unique modes, or randomly.

**Example: top-10 cities by population (used in [Getting Started](Getting-Started))**

```bash
qsv search --select Country '^us$' wcp.csv \
  | qsv sort --select Population --numeric --reverse \
  | qsv slice --len 10
```

**Example: natural sort on parcel keys like `BBL-1-100-12`**

```bash
qsv sort --select BBL --natural parcels.csv > sorted_parcels.csv
```

**Example: random shuffle with a seed (reproducible)**

```bash
qsv sort --random --seed 42 wcp.csv > shuffled.csv
```

**Example: sort then dedup in a single pipeline**

```bash
qsv sort --select Email contacts.csv | qsv dedup --select Email --sorted > unique_contacts.csv
```

For files > RAM, use [`extsort`](Aggregation-and-Statistics#extsort).

See also: [`/docs/help/sort.md`](https://github.com/dathere/qsv/blob/master/docs/help/sort.md), [`sortcheck`](#sortcheck), [`extsort`](Aggregation-and-Statistics#extsort).

## `sortcheck`

Verify a CSV is sorted (cheap precondition for `dedup --sorted` and the `--sorted` flag on `implode`).

**Example: gate `dedup --sorted` on a precondition**

```bash
qsv sortcheck --numeric file.csv && qsv dedup --numeric --sorted file.csv
```

**Example: emit JSON sort stats for CI**

```bash
qsv sortcheck --json --select id file.csv
```

See also: [`/docs/help/sortcheck.md`](https://github.com/dathere/qsv/blob/master/docs/help/sortcheck.md), [`sort`](#sort), [`dedup`](Aggregation-and-Statistics#dedup).

## `reverse`

Reverse row order. With an index, runs in constant memory. Unlike `sort --reverse`, this preserves the order of rows with the same key (it just flips the file).

**Example: reverse a date-sorted log to put newest events first**

```bash
qsv index events.csv
qsv reverse events.csv > events_newest_first.csv
```

See also: [`/docs/help/reverse.md`](https://github.com/dathere/qsv/blob/master/docs/help/reverse.md), [`sort --reverse`](#sort), [`index`](Indexing-Compression-Diff#index).

## See also

- [Command Reference (index)](Command-Reference)
- [Selection & Inspection](Selection-and-Inspection) — the preceding category in a typical pipeline
- [Aggregation & Statistics](Aggregation-and-Statistics) — comes after Transform
- [Cookbook → Clean & Normalize](Recipe-Clean-and-Normalize)
- [Cookbook → Date Enrichment](Recipe-Date-Enrichment)
- [Cookbook → CKAN Integration](Recipe-CKAN-Integration)
- [Performance Tuning](Performance-Tuning)
