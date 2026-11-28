# Recipe: Synthesize Fake Data

**Tier:** [Intermediate](Tier-Legend)
**Commands used:** `stats`, `describegpt`, `synthesize`
**Anchor dataset:** a small `customers.csv` you build inline (so the recipe runs without external downloads)

## Problem

You need to share a CSV with a partner, a contractor, an interview candidate, or a public demo — but it contains real customer data. You want the *shape* of the data preserved (distributions, null rates, value cardinality, column types) and the *content* faked-but-realistic (`email` columns get real-looking emails, `state_abbr` columns get real US state abbreviations, `zip_code` columns get five digits).

> [!WARNING]
> `synthesize` output is **not anonymized**. Real values and whole real `joint` tuples can be copied into it. By default, values, tuples and `correlated` strata *(Unreleased, after 29.0.0)* seen in fewer than 5 rows are dropped (`--min-count`; it counts rows, not people, so one person with many rows can pass it alone), and numeric/date range ends are trimmed so a lone outlier can't reappear, but commoner values, and real values inside numeric/date ranges, can still appear. Use `--consistent-fakes` for structured columns, and review the output before sharing it. See the [privacy warning](AI-and-Documentation#synthesize) for the full list.

Concretely:

- the synthetic file should statistically resemble the source — so models trained on it behave similarly, dashboards look the same, query plans hit the same indexes
- no real records leak through — every row is independently generated
- output is **reproducible** — re-running with the same seed produces the same fake file
- the workflow stays on your machine — no source data leaves the host

## Data

A tiny inline-built `customers.csv` is enough to demonstrate every moving part. Run:

```bash
cat > customers.csv <<'EOF'
customer_id,first_name,last_name,email,phone,street_address,city,state_abbr,zip_code,signup_date,plan,monthly_spend_usd,is_active
C-0001,Alice,Nguyen,alice.nguyen@example.com,415-555-0102,742 Evergreen Terrace,San Francisco,CA,94110,2024-03-12,Pro,49.00,true
C-0002,Bob,Garcia,bob.g@example.org,212-555-0188,221B Baker Street,New York,NY,10001,2024-04-02,Free,0.00,true
C-0003,Carol,Tanaka,carol.t@example.com,503-555-0144,1600 Pennsylvania Ave NW,Portland,OR,97205,2024-04-19,Pro,49.00,false
C-0004,Dan,Müller,dan.m@example.net,,500 South Buena Vista St,Burbank,CA,91521,2024-05-05,Enterprise,499.00,true
C-0005,Eve,Williams,eve.w@example.com,617-555-0123,1 Cyclotron Rd,Berkeley,CA,94720,2024-05-28,Pro,49.00,true
C-0006,Frank,O'Connor,,415-555-0181,1 Hacker Way,Menlo Park,CA,94025,2024-06-14,Free,0.00,true
EOF
```

The shape: 13 columns, mix of ID / PII / categorical / numeric / boolean / date / nullable. `customer_id` is ALL-UNIQUE (qsv will tag it `unique_id` deterministically — no LLM guess required). The 100-row scaling story is the same for a 100 million-row source.

## Solution

### 1. Build the stats cache once

```bash
qsv stats --everything --cardinality --infer-dates --infer-boolean --stats-jsonl customers.csv
```

This drops `customers.stats.csv` and `customers.stats.csv.data.jsonl` next to the source. Every downstream command in this recipe — `describegpt`, `synthesize`, and any verification `frequency` / `stats` run — reuses that cache. See [Stats Cache & Caching](Stats-Cache-and-Caching) for the deeper reasoning.

### 2. Generate a Content-Type-tagged Data Dictionary with `describegpt --two-pass`

```bash
qsv describegpt customers.csv \
  --dictionary \
  --infer-content-type \
  --two-pass \
  --format JSON \
  -u http://localhost:11434/v1 \
  --model deepseek-r1:14b \
  -o customers.dict.json
```

What the flags do:

- `--dictionary` — emit a Data Dictionary (one entry per column).
- `--infer-content-type` — ask the LLM to tag each column with a [semantic Content Type](AI-and-Documentation#content-types--semantic-column-labels) from the curated 50-token vocabulary (`email`, `phone`, `street_address`, `city`, `state_abbr`, `zip_code`, `first_name`, `last_name`, …). `customer_id` gets `unique_id` *deterministically*, before the LLM sees it.
- `--two-pass` — re-run the LLM over the full first-pass dictionary so it can refine labels, descriptions and Content Types with cross-field context. Doubles dictionary LLM cost — worth it when realism matters. It does not change relationships: the `relationships` array that tells `synthesize` to keep `state_abbr` + `zip_code` together (a `joint` relationship) is inferred by `--infer-content-type` in the first pass, with or without `--two-pass`.
- `--format JSON` — `synthesize` needs the JSON form.
- `-u … --model …` — point at a local Ollama / Jan / LM Studio so the data stays on-device. For OpenAI-compatible API endpoints, set `QSV_LLM_APIKEY` instead.

For a hosted endpoint:

```bash
QSV_LLM_APIKEY="$OPENAI_API_KEY" qsv describegpt customers.csv \
  --dictionary --infer-content-type --two-pass --format JSON \
  -o customers.dict.json
```

### 3. Synthesize the fake CSV

```bash
qsv synthesize customers.csv \
  --dictionary customers.dict.json \
  --locale en \
  --seed 42 \
  -n 1000 \
  > customers-fake.csv
```

What happens:

- `--dictionary customers.dict.json` plugs in the Content Types from step 2, so columns get realistic fakes from [fake-rs](https://github.com/cksac/fake-rs) (real-looking emails, names, addresses, phone numbers).
- `--locale en` picks US-flavored fakes. Switch to `fr_fr`, `de_de`, `ja_jp`, `pt_br`, etc. for regional flavors (14 locales supported).
- `--seed 42` — fully reproducible: same seed, same input, same output, at any `--jobs` setting. Rows are generated in parallel, in fixed blocks of 8,192 rows. The one exception: if `stats` uses approximate estimators (asked for via `--stats-options`, or switched on by `stats` itself when the input won't fit in memory), rows can differ between `--jobs` settings.
- For very large outputs, add `--shard k/N` (with `--seed`) to generate slice k of N on separate machines, then join the slices in order with `qsv cat rows`; the result is byte-identical to one unsharded run. Every slice must use the same input, options, qsv version and `--dictionary` file (`--infer-content-type` is refused with `--shard`). *(Unreleased, after 29.0.0)*
- To profile the source only once, add `--save-model model.json` to one run, then generate elsewhere with `qsv synthesize --model model.json -n <rows> --seed <seed>` (no input file). With the same `--rows` and `--seed` the output is byte-identical to the run that saved the model, so `--shard` slices from one model always join to the same dataset. The model holds real values from the source (such as enumerated values, quartile boundaries and range ends), some of which the output may never show, so share it at least as carefully as the output; its format is internal to qsv, and a model from another format version must be fitted again. *(Unreleased, after 29.0.0)*
- For training pipelines, add `--format parquet -o synthetic.parquet` (or `--format jsonl`): integers, floats and dates keep their types and empty values become nulls (true/false columns become booleans only with `--stats-options --infer-boolean`). A column sampled from real values keeps its `stats` type only if every value converts unchanged, so zero-padded codes such as ZIPs stay text. Parquet needs `--output` and a qsv built with the `polars` feature; Parquet `--shard` slices are separate files, while JSONL slices join by plain concatenation. Models saved before this option must be fitted again. *(Unreleased, after 29.0.0)*
- To split the output into several files, add `--rows-per-file <n>` with a `{}` in the output name, e.g. `--rows-per-file 100000 -o synthetic_{}.parquet`. As in `qsv split`, `{}` becomes each file's zero-based first row number, zero-padded (`synthetic_000000.parquet`, `synthetic_100000.parquet`, …), and the files join back into the same rows a single run writes. *(Unreleased, after 29.0.0)*
- `-n 1000` — produce 1,000 synthetic rows from the 6-row source. Numeric and date columns are reproduced from quartile buckets of the source's distribution, so larger N just gets a denser sample of the same shape.
- To follow a skewed or long-tailed column more closely, add `--quantiles 20` (or 10, 25, 50, 100). The default of 4 cuts at the quartiles; more buckets cut at real percentiles of the source. A column with too few values for each bucket to hold more than `--min-count` of them gets fewer buckets. *(Unreleased, after 29.0.0)*
- Float columns keep the source's decimal places: each synthetic value is rounded to the most places the column shows (a 2-place price prints `106.86`, not `106.85678552041723`), in its shortest form, so trailing zeros are dropped. *(Unreleased, after 29.0.0)*

### 4. Verify the shape matches

```bash
qsv stats --everything --cardinality customers-fake.csv | qsv color
```

You should see:

- the same per-column types as the source
- `is_active` cardinality of 2 (`true` / `false`) — categorical columns are reproduced by frequency-weighted sampling
- `monthly_spend_usd` mean / median in the same neighborhood as the source
- the null rate on `phone` and `email` matches the source proportions

Spot-check by eye:

```bash
qsv slice --start 0 --len 5 customers-fake.csv | qsv color
```

The `email` column should look like real-looking emails (not `String#1`), `state_abbr` should be 2-letter US state codes that *match* their row's `zip_code`, `customer_id` should be unique-per-row.

### 5. Check what the run reproduced (`--report`)

```bash
qsv synthesize customers.csv --dictionary customers.dict.json \
  --seed 42 -n 1000 --report customers-fake.report.json \
  > customers-fake.csv
jq .privacy customers-fake.report.json
```

`privacy.exact_matches` counts synthetic rows identical to a source row (numbers and dates compared by value), and `privacy.suppressed` lists the values and `joint` tuples `--min-count` dropped. A low match rate is not proof of privacy: a row with a free-text or faker column rarely matches exactly. Float columns no longer prevent a match: floats are rounded to the source's decimal places, so they can land exactly on real values. *(Unreleased, after 29.0.0)* The CSV is the same with or without `--report`.

## Variations

### Stable source → fake mapping (`--consistent-fakes`)

```bash
qsv synthesize customers.csv \
  --dictionary customers.dict.json \
  --consistent-fakes \
  --seed 42 \
  -n 1000 \
  > customers-fake.csv
```

For deidentified synthesis where you want **stable joins** on the faked columns: with `--consistent-fakes`, the same source value always produces the same fake (for structured-faker columns with bounded cardinality). Useful when you want to share a synthetic CSV that two parties can still join on a faked key.

### Keep distributions within each class (`--target`)

*(Unreleased, after 29.0.0)*

To train a classifier on synthetic data, the other columns must keep their distributions *within* each class of the label, not just overall. `--target <col>` does this: each synthetic row first draws a class of `<col>` by its share of the source rows, then fills every other column from that class's own profile.

```bash
qsv synthesize transactions.csv --target is_fraud --seed 42 -n 20000 > transactions-fake.csv
```

On a 10%-fraud source where fraud rows have about 10× larger amounts (mean `amount` 50 vs 466), the synthetic rows keep that split (50 vs 472). Without `--target`, both classes come out near 150, because `amount` is drawn from the whole column.

- **Classes:** a column with at most 50 distinct values is split by value, and an empty value is a class of its own. A numeric column with more values is split by its quantile buckets (see `--quantiles`). Any other column is refused.
- **Small classes:** a class seen in fewer than `--min-count` rows is dropped and its share redistributed; `--report` lists it. A numeric or date column needs at least 2k−1 values in a class (k = `--min-count`), so at the default of 5 a class of fewer than 9 rows takes those columns from the whole input instead. Lower `--min-count` to profile small classes only if that is acceptable for privacy.
- **Fakes and relationships:** fake-value columns use the whole-input generator, so `--consistent-fakes` keeps one fake per source value across classes. A column that is blank throughout a class stays blank. Relationships that name `<col>` drop it from their members, and each class fits them (and, with `--strict-relationships`, enforces them) on its own rows.
- **Cost:** `stats` and `frequency` run once more per class.
- **Models:** a model saved with `--save-model` holds the per-class profiles and class values, so share it as carefully as the output. Generate from it with `--model` alone: `--target` can't be combined with `--model`, because the model already carries it.

### Skip the LLM entirely

```bash
qsv synthesize customers.csv --seed 42 -n 1000 > customers-fake.csv
```

Without a dictionary, `synthesize` falls back to pure type/frequency-based generation: distributions and null rates are preserved, but PII columns get generic strings instead of realistic fakes. Useful when the source is non-sensitive and you just need shape-faithful test data.

### Let `synthesize` build the dictionary itself

```bash
QSV_LLM_APIKEY="$OPENAI_API_KEY" qsv synthesize customers.csv \
  --infer-content-type \
  --seed 42 \
  -n 1000 \
  > customers-fake.csv
```

One-shot equivalent of steps 2 + 3. Note this runs `describegpt --dictionary --infer-content-type` internally (without `--two-pass`). That still infers the `relationships` array, so related columns stay consistent. Generate the dictionary explicitly as in step 2 if you want `--two-pass`'s refined Content Types, or want to review the relationships before synthesizing.

### Find relationships without an LLM (`--discover-relationships`)

*(Unreleased, after 29.0.0)*

```bash
qsv synthesize NYC311-500.csv --seed 42 -n 1000 \
  --discover-relationships nyc311.dict.json -o nyc311-fake.csv
```

`--discover-relationships <file>` scores column pairs in the source, uses the groups it finds in this run, and writes them to `<file>` for review, each with a `score`. `<file>` is your `--dictionary` (or the `--infer-content-type` one) with the groups appended to its `relationships`; without a dictionary it holds only the groups. Rerunning with `--dictionary <file>` writes the same bytes, so you can review or edit the groups and keep using the file.

On [`NYC311-500.csv`](https://github.com/dathere/qsv/blob/master/resources/test/NYC311-500.csv) (500 rows of NYC 311 data) it finds:

- `ordered`: `Created Date` → `Due Date` (score 0.9972), so no synthetic row is due before it was created. `Due Date` is blank in about two thirds of the source rows, and stays blank at that rate
- `correlated`: `Borough` with `Incident Zip`, `BBL`, both State Plane coordinates, `Latitude` and `Longitude` (0.7603), so each borough keeps its own coordinates and zip codes. `Borough` also stays in its `joint` group below, which joins the strata, so `City` and `Park Borough` stay real combinations with it
- `joint`: `City`/`Borough`/`Park Borough` (0.81), `Agency`/`Agency Name`/`Facility Type` (0.7459)

How pairs are scored:

- **`joint`:** bias-corrected Cramér's V of 0.7 or more, between columns that sample 2 to 50 enumerated values. The group must keep 80% of rows in value-tuples seen at least `--min-count` times.
- **`correlated`** (numeric) and **`ordered`** (dates): an absolute Spearman's rho of 0.7 or more, over at least 2k−1 sampled rows holding both (k = `--min-count`, and never fewer than 3). An `ordered` pair also needs the later date to come first in at most 1% of the sampled rows holding both, overlapping ranges, and the same dictionary date format, or none on either, because the group writes every member in its anchor's format.
- Columns with a faker Content Type, filler text, constant and all-unique integer columns, and the [`--target`](#keep-distributions-within-each-class---target) are never proposed. Relationships the dictionary already declares win, and discovery leaves their columns alone. A `joint` candidate also joins a `correlated` group as a stratum when its values explain a numeric member by a rank-based correlation ratio of 0.7 or more, and stays in its `joint` group too. Otherwise groups don't share columns. Each group holds up to 8 of its own members; the `joint` columns its strata take in don't count toward that 8.
- Scores read at most 100,000 rows (at a fixed stride beyond that) and 64 columns of each kind, with no randomness, so the result is the same at any `--jobs` and in every `--shard` slice.

`--discover-relationships` can't be combined with `--model`, `--no-relationships` or `--strict-relationships`; the last would abort on a found group the source only nearly satisfies. It is a CLI option only; the MCP server doesn't expose it.

### Locale switching

```bash
qsv synthesize customers.csv --dictionary customers.dict.json --locale ja_jp --seed 42 -n 1000 > customers-jp.csv
qsv synthesize customers.csv --dictionary customers.dict.json --locale fr_fr --seed 42 -n 1000 > customers-fr.csv
```

Supported locales: `en`, `fr_fr`, `de_de`, `it_it`, `pt_br`, `pt_pt`, `ja_jp`, `zh_cn`, `zh_tw`, `ar_sa`, `cy_gb`, `fa_ir`, `nl_nl`, `tr_tr`. Sparse locales fall back to `en` data for missing categories.

## Performance notes

- `synthesize` is a single source-read plus an N-row write, so cost scales linearly with `-n`. On a 100 M-row source, the source-read dominates — use [`index`](Indexing-Compression-Diff#index) to multithread it.
- The expensive step is the LLM call in `describegpt`. `--two-pass` roughly **doubles** dictionary cost (two passes over the dictionary) — opt in when accuracy matters more than throughput. For interactive development, start with single-pass, then turn on `--two-pass` for the final dictionary.
- The Data Dictionary is reusable. Run `describegpt` once, save `customers.dict.json`, then re-run `synthesize` with different `--seed` / `--locale` / `-n` values for free.
- Columns are generated independently — there's no per-row LLM call. The synthetic CSV writes at near-CSV-writer speed.

## Caveats

- **Only declared or discovered relationships are modeled.** Columns outside the dictionary's `relationships` array, and outside the groups [`--discover-relationships`](#find-relationships-without-an-llm---discover-relationships) finds *(Unreleased, after 29.0.0)*, are generated independently: if `monthly_spend_usd` and `plan` are related in the source but no relationship names them, `synthesize` won't preserve that. A `joint` relationship keeps real categorical combinations (e.g. `state_abbr` + `zip_code`), and a `correlated` one preserves correlation between numeric columns, and can keep them apart by categorical members (each borough its own coordinates) *(Unreleased, after 29.0.0)* — see [AI & Documentation → `synthesize`](AI-and-Documentation#synthesize). To keep every column's distribution within the classes of one column, such as a label, use [`--target`](#keep-distributions-within-each-class---target). *(Unreleased, after 29.0.0)*
- **Non-UTF8 input works, but invalid bytes are replaced.** They are written as U+FFFD (`�`), as `stats` reports them, so `--report` still counts a copied row as an exact match. A non-UTF8 header is refused by `stats`. *(Unreleased, after 29.0.0)*
- **High-cardinality faker columns** (cardinality above the internal 100,000 cap) generate a fresh fake per row, so distinct count is approximate rather than exact for those columns.
- **Structured fakers ignore length stats.** A `length`-stat truncation rule only applies to unstructured text columns (`lorem_*`, `free_text`, no-faker fallback). Structured fakers (`email`, `uuid`, `phone`, address parts) emit their natural format unmodified — truncating them would break the format.

## See also

- [AI & Documentation → `synthesize`](AI-and-Documentation#synthesize)
- [AI & Documentation → `describegpt`](AI-and-Documentation#describegpt) — Content Types, `--two-pass`, `--markdown-template`
- [`/docs/help/synthesize.md`](https://github.com/dathere/qsv/blob/master/docs/help/synthesize.md) — full flag reference
- [`/docs/help/describegpt.md`](https://github.com/dathere/qsv/blob/master/docs/help/describegpt.md)
- [`src/cmd/synthesize/faker_map.rs`](https://github.com/dathere/qsv/blob/master/src/cmd/synthesize/faker_map.rs) — every Content Type token and the faker it maps to
- [Stats Cache & Caching](Stats-Cache-and-Caching) — why step 1 makes step 3 cheap
- [tests/test_synthesize.rs](https://github.com/dathere/qsv/blob/master/tests/test_synthesize.rs) — the in-repo test suite is itself a worked-example gallery
