# Stats Cache & Caching

**Tier:** [Advanced](Tier-Legend)

qsv caches at four levels. The flagship is the **stats cache** — feeding pre-computed statistics into "smart" downstream commands so they don't redo work. The other three are the **frequency cache**, the **fetch / fetchpost / describegpt HTTP cache**, and the **Luau lookup-table cache**.

This page explains the file layouts, who reads them, when they invalidate, and how to deliberately bust them.

## The big idea

qsv leans heavily on **sidecar files** next to your CSV. Run `stats` once, and downstream commands get smarter and faster without re-reading the source file. The convention is:

| File | Producer | Consumers |
|---|---|---|
| `<csv>.idx` | `qsv index` | `count`, `sample`, `slice`, `stats`, `frequency`, `split`, `schema`, `luau` |
| `<csv>.stats.csv` | `qsv stats` | Human-readable; not parsed by other commands |
| `<csv>.stats.csv.data.jsonl` | `qsv stats --stats-jsonl` | The actual cache used by `frequency`, `schema`, `validate`, `pragmastat`, `pivotp`, `sqlp scoresql`, `tojsonl`, `sample`, `describegpt` |
| `<csv>.stats.csv.json` | `qsv stats` | `stats` itself — records the arguments and qsv version used to build the cache; checked on the next run to decide whether the cache is still valid or must be recomputed |
| `<csv>.freq.csv.data.jsonl` | `qsv frequency --frequency-jsonl` | `frequency` itself (cache hits), `describegpt`, `scoresql`, `viz` |
| `<csv>.schema.json` | `qsv schema` | `validate` |
| `<csv>.pschema.json` | `qsv schema --polars` | `sqlp`, `joinp`, `pivotp` |

## The stats cache

### Layout

```
my_file.csv                        — source
my_file.csv.idx                    — row-offset index
my_file.stats.csv                  — human-readable stats CSV
my_file.stats.csv.data.jsonl       — machine-readable JSONL (the actual cache)
my_file.stats.csv.json             — cache signature (args + qsv version) used for invalidation
```

### Producing it

The minimum to be useful:

```bash
qsv stats --stats-jsonl my_file.csv
```

The full version for max downstream benefit:

```bash
qsv stats --everything --infer-dates --infer-boolean --cardinality --stats-jsonl my_file.csv
```

Or — set an env var to let qsv create it automatically the next time a smart command needs it:

```bash
export QSV_STATSCACHE_MODE=force
```

Three modes:

- `auto` (default) — use the cache if it exists and is fresh
- `force` — auto-create the cache on first smart-command invocation
- `none` — ignore the cache entirely

### Who reads it (the "smart" commands, 🪄)

- **`frequency`** — short-circuits all-unique columns (`rowcount == cardinality`) using a sentinel `ALL_UNIQUE` value; needs the cache to handle ID columns without OOM
- **`schema`** — skips redundant type inference; faster generation
- **`validate`** — uses inferred ranges, formats, and patterns from the cache
- **`pragmastat`** — date-aware mode requires the cache (`stats -E --infer-dates --stats-jsonl`)
- **`pivotp`** — smart aggregation auto-selection based on data type
- **`tojsonl`** — smart JSON type inference (string/number/bool/null per column)
- **`sample`** — extra checks for `--systematic`, `--weighted`, `--cluster` modes
- **`sqlp scoresql`** — query plan analysis (filter selectivity, join cardinality)
- **`describegpt`** — deterministic statistical context for the LLM

### Invalidation

The cache is **timestamp-keyed against the source CSV**. If the source file's `mtime` changes, the cache is considered stale and silently regenerated (unless `QSV_STATSCACHE_MODE=none`).

> [!IMPORTANT]
> **Two validators, two files — they are not the same check.** `stats` itself also compares the **arguments and the qsv version** recorded in the `<csv>.stats.csv.json` signature sidecar before reusing its own `.stats.csv`. Downstream consumers read `<csv>.stats.csv.data.jsonl` and judge it by **mtime and parsing options only — no version check.** So after a qsv upgrade, `stats` recomputes while a `.data.jsonl` written by the older version keeps being served to `schema`, `frequency`, `tojsonl` and `viz smart` until the source CSV's mtime changes. On upgrade, regenerate deliberately: `qsv stats --force --stats-jsonl <file>`.
>
> **New in [24.0.0](https://github.com/dathere/qsv/releases/tag/24.0.0):** `moarstats` and `pragmastat` now also treat the baseline as stale when its `.stats.csv.json` sidecar was written by a different qsv version, so their appended columns are recomputed after an upgrade ([#4655](https://github.com/dathere/qsv/pull/4655)). `--flexible` is part of the parsing-options key: a cache built from ragged data under `--flexible` is refused to a strict run, while a strict cache can still serve a `--flexible` run ([#4616](https://github.com/dathere/qsv/pull/4616)). And the `.stats.csv` / `.stats.csv.data.jsonl` pair is never more readable than its source CSV — a `0600` input gets `0600` caches, a world-readable one gets reusable ones ([#4622](https://github.com/dathere/qsv/pull/4622)). For a **symlinked** input, `stats --stats-jsonl` and `moarstats` now write the cache beside the link's canonical target, where readers look for it — before, `viz smart --smarter` re-ran plain `stats` on the link and silently dropped the `moarstats` enrichment ([#4697](https://github.com/dathere/qsv/issues/4697)).
>
> **New in [29.0.0](https://github.com/dathere/qsv/releases/tag/29.0.0):** more settings are now part of the cache key, so a cache built under one of them is no longer served to a run under another:
>
> - **`QSV_NO_HEADERS`.** Before, only the `--no-headers` flag was recorded. `stats` and the commands that read its cache now check the resolved setting, whether it came from the flag or the variable. A run with the variable also numbers the fields `0`, `1`, … as `--no-headers` does, instead of naming them after the first row while counting that row as data ([#5049](https://github.com/dathere/qsv/pull/5049)).
> - **The delimiter the file was actually read with**, including one set by `QSV_SNIFF_DELIMITER` or `QSV_DEFAULT_DELIMITER`. Before, only `--delimiter` was recorded, so a semicolon file first read as one comma-delimited column kept that one-column cache after `QSV_SNIFF_DELIMITER` was set ([#5052](https://github.com/dathere/qsv/pull/5052)). A cache written before 29.0.0 didn't record this delimiter, so it is **recomputed once** on its next use.
> - **`QSV_STATS_SEPARATOR`.** `stats` recomputes when the separator changes ([#5049](https://github.com/dathere/qsv/pull/5049)). `moarstats` reads the separator recorded in the cache metadata and reruns `stats`, with a warning, when it differs. A stats CSV with no metadata file is still used as it is ([#5051](https://github.com/dathere/qsv/pull/5051)).
> - **`--infer-dates` after an upgrade.** With the default `--dates-whitelist sniff`, the recompute that an upgrade triggers now sniffs the date columns again. Before, it reused and saved the previous version's list until the file changed or `--force` was used ([#5049](https://github.com/dathere/qsv/pull/5049)).

Deliberate bust:

```bash
# Delete the whole set, including the .json signature sidecar, so a signature
# never outlives the statistics it describes.
rm my_file.stats.csv my_file.stats.csv.data.jsonl my_file.stats.csv.json
# Or force a rerun:
qsv stats --force --stats-jsonl my_file.csv
```

### Stats cache fixes in 23.0.1

> [!IMPORTANT]
> **New in [23.0.1](https://github.com/dathere/qsv/releases/tag/23.0.1).** Three stats-cache bugs are fixed. All three were **silent** — no error, exit code 0 — and every stats-cache consumer (`schema`, `frequency`, `viz smart`, `describegpt`, `tojsonl`, `validate`, `pragmastat`, …) inherited the results. **Regenerate any stats cache built by 22.0.1 or earlier** with `qsv stats --force --stats-jsonl`.

**1. An args-changed recompute left a stale sidecar behind** (#4439). Deleting `<FILESTEM>.stats.csv` on an args change did **not** delete its `<FILESTEM>.stats.csv.json` signature sidecar, so the next run validated against the stale sidecar and *trusted* it. The reproducer is three ordinary runs:

```bash
qsv stats f.csv -E -c 1      # writes the full cache
qsv stats f.csv --typesonly  # args changed: CSV deleted, sidecar survives
qsv stats f.csv -E           # served the --typesonly output as though it were --everything
```

`schema`, `frequency`, `tojsonl` and `viz smart` all inherited that wrong answer. The sidecar is now deleted with its CSV, as a unit.

**2. A CSV with an empty column name broke every stats-cache consumer** (#4410, #4412). The CSV→JSON conversion behind the cache omitted any key whose cell was empty, so a column with an empty *name* lost its `field` key — and `field` was the only non-optional string in the cache record, so the cache then failed to deserialize with ``missing field `field` ``. Reported against `tojsonl`, but `schema` and `frequency` failed identically. `field` is now always emitted, **keyed by name rather than position**, so a future reordering of the stats columns cannot silently reintroduce it. `field` is also now `#[serde(default)]`, so the poisoned caches already written to disk — which still pass mtime validation after an upgrade — keep loading rather than hard-failing.

**3. Date renderings are no longer coerced to `0.0` in the cache** (#4441). On a Date/DateTime column, cells like `median` are type-dependent RFC3339 *renderings*, not numbers, but were typed as floats for the JSON conversion — which coerced them to `0.0`. They are now carried losslessly as strings; a consumer that wants a number parses it, using the row's `type` to know that's meaningful. Pre-fix caches stay on disk and still pass mtime validation, so **the fabricated zeros a pre-fix cache carries for a date row are dropped at load time** — only a rendering that reads as a number on a date row is dropped, so this is a no-op for any cache written after the fix.

## The frequency cache

### Layout

```
my_file.freq.csv.data.jsonl        — frequency distribution per column
```

### Producing it

```bash
qsv frequency --frequency-jsonl my_file.csv
```

Stored as JSONL with metadata per column. A column can be stored as a single sentinel value instead of its frequencies:

- `ALL_UNIQUE` — when `rowcount == cardinality` (typical of ID columns)
- `HIGH_CARDINALITY` — when cardinality exceeds the smaller of `QSV_FREQ_HIGH_CARD_THRESHOLD` (default 100) and `QSV_FREQ_HIGH_CARD_PCT` (default 90%) of rowcount
- `NON_UTF8` (27.0.1) — when any value in the column is not valid UTF-8. The cache stores values as UTF-8 text, and writing them lossily would merge values that differ only in their invalid bytes (Latin-1 `Pé` / `Pè`).

`HIGH_CARDINALITY` and `NON_UTF8` columns are recomputed when the cache is reused; the rest are served from it.

### Who reads it

- **`describegpt`** — frequency context for LLM data dictionaries
- **`scoresql`** — filter-selectivity scoring

### Invalidation

Same as the stats cache: stale if source CSV's mtime is newer. The cache is **NOT used** when `--ignore-case`, `--no-trim`, or `--weight` are active (those change how values are bucketed). Use `--force` to regenerate.

> [!NOTE]
> **New in [24.0.0](https://github.com/dathere/qsv/releases/tag/24.0.0):** the frequency cache also checks the **qsv version** that wrote it ([#4618](https://github.com/dathere/qsv/pull/4618)). A plain `frequency` run that finds a cache from another version, for the same column selection, recomputes and **rewrites it in place** — it refreshes an existing cache but never creates one. `viz` rejects a version-stale cache without rewriting it and computes its own. `--flexible` is part of the key too (see above).

## The Polars schema cache

### Layout

```
my_file.pschema.json               — Polars schema (column types + Polars dtypes)
```

### Producing it

```bash
qsv schema --polars my_file.csv
```

### Who reads it

Every Polars-powered command: **`sqlp`, `joinp`, `pivotp`** (and `lens`, `count`, `color`, `prompt`, `scoresql` when reading Polars-supported formats).

Pre-computed Polars dtypes mean Polars skips the inference scan it would otherwise do. Big speedup for repeated queries against the same file. **Generate it once, check it into git, every Polars command becomes faster.**

### Invalidation

If the file's columns change, regenerate:

```bash
qsv schema --polars --force my_file.csv
```

## Breaking: on-disk cache backend sled → redb (22.0.1)

> [!WARNING]
> **[22.0.1](https://github.com/dathere/qsv/releases/tag/22.0.1) migrated the `cached` crate 2.0.2 → 3.0.0, swapping the on-disk cache backend from [sled](https://github.com/spacejam/sled) to [redb](https://github.com/cberner/redb).** Two things change for you — one is a one-time cost, the other **silently inverts a setting you may already have set**.

**Affected caches:** `fetch`/`fetchpost` (`--disk-cache` & Redis), [`geocode`](Geospatial#geocode) (the OpenCage result cache), [`apply summarize`](AI-and-Documentation), and [`describegpt`](AI-and-Documentation#describegpt).

### 1. Existing on-disk caches are invalidated (one-time)

redb cannot read sled's format, so entries are **recomputed on first run after upgrading**. Expect one slow run, then normal speed. Redis caches self-heal; nothing to do.

### 2. ⚠️ A TTL of `0` now means the opposite of what it did

| Setting | Under sled (≤ 21.1.0) | Under redb (22.0.1+) |
|---|---|---|
| TTL of `0` | Every entry **immediately stale** (effectively no caching) | **Cache indefinitely** — time-based expiration disabled |

This applies to `QSV_DISKCACHE_TTL_SECS`, `QSV_REDIS_TTL_SECS`, `geocode --cache-ttl`, and `apply summarize`. `cached` v3 rejects a zero TTL at build time, so `0` had to be given a meaning — and it got the opposite one.

> [!CAUTION]
> If you used `TTL=0` as a way to **disable** caching, it now does the reverse and caches **forever**. Use `--no-cache` (geocode/apply), or simply omit the cache-enable flags, to actually turn caching off.

### Smaller consequences

- **`RedbCache::cache_size()` is `Ok(None)` by design**, as counting entries is a full scan that the library won't run implicitly. Until 28.0.0, `geocode cache-info` therefore reported the entry count as `"unknown"`. It now reads each cache file once, so it reports the real `entry_count` (expired-but-unpruned entries included), the `oldest_entry`/`newest_entry` timestamps, and any `undecodable_entries`.
- The **recomputable** external-API caches (fetch/fetchpost disk cache, geocode OpenCage lookups) keep sled's **non-durable** behavior via `.durable(false)`, avoiding an fsync per write on the per-row hot paths.

## The HTTP cache (fetch / fetchpost / describegpt)

Four cache backends, chosen via CLI flag:

1. **In-memory LRU** (default) — non-persistent, 2M entries, lost on process exit. Tune with `--mem-cache-size`.
2. **Disk** (`--disk-cache`) — stored at `~/.qsv-cache/fetch/` (or `--disk-cache-dir`). TTL: 28 days (`QSV_DISKCACHE_TTL_SECS`).
3. **Redis** (`--redis-cache`) — shared across machines. Default `redis://127.0.0.1:6379/1`. TTL: 28 days (`QSV_REDIS_TTL_SECS`).
4. **None** (`--no-cache`) — for live data.

### `fetch` keys

Cache keys are the URL + GET parameters. Two calls to the same URL return the cached value (within TTL).

### `fetchpost` keys

Cache keys include the POST body — so two identical posts share a cache slot.

### `describegpt` keys

Cache keys include the prompt and the data context — so identical questions against unchanged data are cached.

### Invalidation

By TTL or by manual delete:

```bash
# Disk cache
rm -rf ~/.qsv-cache/fetch/

# Redis cache (database 1 for fetch, 2 for fetchpost, 3 for describegpt)
redis-cli -n 1 FLUSHDB
```

Or set `QSV_DISKCACHE_TTL_REFRESH` / `QSV_REDIS_TTL_REFRESH` to refresh TTL on cache hit (keeps hot URLs cached indefinitely).

See [HTTP & Web](HTTP-and-Web) and [Recipe: Fetch & Cache](Recipe-Fetch-and-Cache).

## The Luau lookup-table cache

When a Luau script calls `qsv_register_lookup("table", "URL_OR_PATH")`:

- Local files are read directly.
- Remote URLs (http://, https://, dathere://, ckan://) are downloaded and cached in `$QSV_CACHE_DIR` (default `~/.qsv-cache/`).

The cache key includes the URL. Subsequent runs reuse the cached copy until you delete it.

See [Lookup Tables](Lookup-Tables) and [Scripting (Luau / Python) → luau](Scripting-Luau-Python#luau).

## Cache-busting cheatsheet

| Cache | Bust by |
|---|---|
| Stats / frequency / Polars schema / JSON schema | `qsv <cmd> --force <file>` or `rm <file>.stats.csv*` etc. |
| Source-CSV-driven (auto) | Modify the source CSV (mtime change auto-invalidates) |
| Index | `rm <file>.idx` or `qsv index --force <file>` |
| HTTP disk cache | `rm -rf ~/.qsv-cache/fetch/` |
| HTTP Redis cache | `redis-cli -n <db> FLUSHDB` |
| Lookup-table cache | `rm -rf $QSV_CACHE_DIR/lookup-tables/` |
| **All qsv-generated caches beside a file/tree** | [`qsv clean --force`](Indexing-Compression-Diff#clean) (dry-run by default; `--stale` for changed/orphaned only) |

## CI / pipeline gotchas

- **Commit `.stats.csv.data.jsonl` and `.pschema.json` to git** for reference datasets you query repeatedly. Tiny files, huge speedup.
- **Don't commit `.idx`** — they're regenerated cheaply and platform-specific.
- **In CI, prefer `QSV_STATSCACHE_MODE=force`** — eliminates "did I remember to run stats first?" mistakes.
- For multi-stage Make-based pipelines, list the cache files as **explicit dependencies** so `make` invalidates them when the source changes.

## See also

- [Performance Tuning](Performance-Tuning) — when each cache matters
- [Environment Variables](Environment-Variables) — `QSV_STATSCACHE_MODE`, `QSV_CACHE_DIR`, TTL vars
- [`docs/PERFORMANCE.md`](https://github.com/dathere/qsv/blob/master/docs/PERFORMANCE.md) — canonical performance reference
- [`docs/STATS_DEFINITIONS.md`](https://github.com/dathere/qsv/blob/master/docs/STATS_DEFINITIONS.md) — what's in the stats cache
- [Aggregation & Statistics → stats](Aggregation-and-Statistics#stats)
- [Validation & Schema → schema](Validation-and-Schema#schema)
- [SQL & Polars](SQL-and-Polars) — `.pschema.json` for `sqlp` / `joinp` / `pivotp`
- [HTTP & Web](HTTP-and-Web) — fetch / fetchpost cache modes
- [Lookup Tables](Lookup-Tables) — Luau cache
- [Recipe: Build a Data Pipeline](Recipe-Build-a-Data-Pipeline) — practical cache layout
