# Getting Started

**Tier:** [Beginner](Tier-Legend)

This page walks you through your first ten minutes with qsv using a real 2.7-million-row dataset. You'll learn the daily-driver commands and how to compose them. No prior qsv knowledge is assumed.

If you haven't installed qsv yet, see **[Installation](Installation)**, or [try it out online at qsv.dathere.com](https://qsv.dathere.com) first. Setting up the qsv MCP Server or Claude Cowork plugin instead? See the [Getting Started guide](https://github.com/dathere/qsv/blob/master/.claude/skills/docs/guides/START_HERE.md). Driving qsv from Python? Use [qsv-client](https://github.com/dathere/qsv-client).

For a deeper tour, follow up with the canonical [Whirlwind Tour](https://github.com/dathere/qsv/blob/master/docs/whirlwind_tour.md) — it explores the same dataset in much more detail.

## Get the data

We'll use `wcp.csv` — World Cities Population, 2.7 million rows, 124 MB. It ships with this wiki:

```bash
# Download and unzip
curl -LO https://raw.githubusercontent.com/wiki/dathere/qsv/files/wcp.zip
unzip wcp.zip       # produces wcp.csv
ls -lh wcp.csv      # 124M
```

`wcp.csv` has 7 columns: `Country, City, AccentCity, Region, Population, Latitude, Longitude`.

## See what's there

What columns does this file have? How many rows?

```bash
qsv headers wcp.csv
```

```
1   Country
2   City
3   AccentCity
4   Region
5   Population
6   Latitude
7   Longitude
```

```bash
qsv count wcp.csv
```

```
2699354
```

That's 2.7 million rows. `wcp.csv` is a snapshot in time — your row count may differ slightly depending on which version of the dataset you have.

## Profile it in seconds

Compute summary statistics and infer a data type for every column:

```bash
qsv stats wcp.csv | qsv table
```

On an M2 Pro Mac mini, this runs in **about 0.7 seconds**. `stats` computes up to [48 statistics](https://github.com/dathere/qsv/blob/master/docs/STATS_DEFINITIONS.md); the default run keeps to the ones it can compute while streaming. Add `--everything` for cardinality, modes and antimodes, median and quartiles, and more, at the cost of loading the file into memory:

```bash
qsv stats --everything wcp.csv > wcp-stats.csv
qsv table wcp-stats.csv
```

Stats writes a sidecar cache (`wcp.stats.csv` and `wcp.stats.csv.data.jsonl`) that many other commands reuse — see [Stats Cache & Caching](Stats-Cache-and-Caching).

## Sample randomly

```bash
qsv sample --seed 42 10 wcp.csv | qsv table
```

`--seed` makes the sample reproducible. `sample` supports ten sampling methods including stratified, weighted, and cluster — see [Selection & Inspection](Selection-and-Inspection).

## Filter rows

Find cities whose name starts with "San" (`AccentCity` preserves capitalization; `City` is lowercased):

```bash
qsv search --select AccentCity '^San' wcp.csv | qsv count
```

```
3155
```

`search` accepts a [regex](https://docs.rs/regex/latest/regex/#syntax). For multiple patterns in a single pass, use `searchset`. Use `-i` / `--ignore-case` for case-insensitive matching.

## Pretty-print one row

`flatten` shows a single record as one column-per-line, which is much easier to read than horizontal CSV:

```bash
qsv slice --start 100000 --len 1 wcp.csv | qsv flatten
```

```
Country     at
City        oberloiben
AccentCity  Oberloiben
Region      03
Population
Latitude    48.3833333
Longitude   15.5333333
```

(The actual row at offset 100,000 will depend on your copy of the dataset — `wcp.csv` is sorted by country then city.)

## Pipe everything together

Find the top 10 most-populous US cities, formatted as a pretty table:

```bash
qsv search --select Country '^us$' wcp.csv \
  | qsv sort --select Population --numeric --reverse \
  | qsv slice --len 10 \
  | qsv select 'AccentCity,Region,Population' \
  | qsv table
```

```
AccentCity    Region  Population
New York      NY      8107916
Los Angeles   CA      3877129
Chicago       IL      2841952
Houston       TX      2027712
Philadelphia  PA      1453268
Phoenix       AZ      1428509
San Diego     CA      1287050
San Antonio   TX      1256810
Dallas        TX      1211704
San Jose      CA      897460
```

That's the qsv idiom: small, composable commands piped through stdin/stdout, each blazing-fast on its own.

## Index for instant random access

Many commands get a 5-10× speedup when an index exists. Create one:

```bash
qsv index wcp.csv
ls -lh wcp.csv*
```

```
124M  wcp.csv
 21M  wcp.csv.idx
```

Now `count`, `sample`, `slice` are instantaneous; `stats`, `frequency`, `split`, and `schema` become multithreaded. Read more in [Indexing, Compression & Diff](Indexing-Compression-Diff) and [Performance Tuning](Performance-Tuning).

## Pipe to your clipboard

```bash
qsv stats wcp.csv | qsv table | qsv clipboard --save
```

Paste anywhere. (`clipboard` is part of the UI feature group — `--save` (`-s`) writes stdin to your OS clipboard; calling `qsv clipboard` with no flag *reads* from the clipboard. See [`/docs/help/clipboard.md`](https://github.com/dathere/qsv/blob/master/docs/help/clipboard.md).)

> [!NOTE]
> Most prebuilt `qsv` binaries (macOS, Windows x86_64, Linux x86_64 and ARM64) are built without the `ui` feature, so `clipboard` isn't there; of the prebuilts, only the Windows ARM64, IBM Power and IBM Z builds include it. Build from source with `-F feature_capable,ui` (or `all_features`) to get it. Run `qsv --list` to check your binary; see [Binary Variants](Binary-Variants).

## Interactively browse

For a tui-style interactive viewer with search, filter, and column toggling:

```bash
qsv lens wcp.csv
```

`lens` uses the [`csvlens`](https://github.com/YS-L/csvlens) engine and also opens Parquet, Arrow, Avro/IPC, JSON array and JSONL files when the `polars` feature is enabled.

## What just happened?

You used **count, headers, stats, sample, search, slice, flatten, select, sort, table, lens, clipboard, index** — 12 of qsv's 80 commands. Every one composes via stdin/stdout, every one is multithreaded where it makes sense, and every result is cached on disk if useful.

## Next steps

| If you want to… | Go to |
|---|---|
| Build a mental model of every command | [Command Reference (index)](Command-Reference) |
| Solve a specific problem (clean, validate, enrich, …) | [Cookbook](Cookbook) |
| Understand the speed numbers | [Why qsv?](Why-qsv) and [Performance Tuning](Performance-Tuning) |
| Walk through `wcp.csv` in more depth | [docs/whirlwind_tour.md](https://github.com/dathere/qsv/blob/master/docs/whirlwind_tour.md) |
| Practice with guided exercises | [100.dathere.com](https://100.dathere.com) |
| Explore in a notebook | [`contrib/notebooks/`](https://github.com/dathere/qsv/tree/master/contrib/notebooks) |
| Try qsv without installing | [qsv.dathere.com](https://qsv.dathere.com) |
| Hit an issue | [Troubleshooting](Troubleshooting) |

## See also

- [Whirlwind Tour](https://github.com/dathere/qsv/blob/master/docs/whirlwind_tour.md) — the canonical hands-on guide
- [Selection & Inspection](Selection-and-Inspection) — every command you used above, in depth
- [Cookbook → Inspect an Unknown CSV](Recipe-Inspect-Unknown-CSV) — when you don't know what's in your file
- [Why qsv?](Why-qsv) — the elevator pitch
- [Lessons & Exercises](https://100.dathere.com) · [Notebooks](https://github.com/dathere/qsv/tree/master/contrib/notebooks)
