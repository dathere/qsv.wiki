# Benchmarks

qsv's benchmark suite runs 303 benchmarks on a **1,000,000-row × 41-column, 520 MB**
sample of NYC's 311 data, timed with [hyperfine](https://github.com/sharkdp/hyperfine)
(2 warmups + 3 timed runs each). See
[`scripts/results/README.md`](https://github.com/dathere/qsv/blob/master/scripts/results/README.md)
for the methodology and the raw CSVs.

> Looking for the **full per-command timing tables**? See the classic
> [tabular benchmarks at qsv.dathere.com](https://qsv.dathere.com/benchmarks). This page is the
> interactive, visual companion to it.

## 📊 Interactive Data Schematic

**➡️ [Open the interactive benchmark Data Schematic](https://dathere.github.io/qsv/benchmarks/)**

The Data Schematic is rendered by qsv's own `viz` command and is fully interactive (hover for
values, zoom, download PNGs). It covers the with/without-index advantage, the `sqlp`
schema-cache knob, throughput across every release, deep-dives into four flagship
commands (`stats`, `frequency`, `validate` and `moarstats`) showing they grew features
without losing speed, and this release's biggest speedups.

[![qsv benchmark Data Schematic](https://dathere.github.io/qsv/benchmarks/hero.png)](https://dathere.github.io/qsv/benchmarks/)

> **Note:** cross-version numbers are not strictly apples-to-apples — commands gain features
> over time. Treat the historical trend as a broad trajectory, not an exact speedup.

_Last generated for qsv 27.0.1 (aarch64-apple-darwin). Regenerate with
`python3 scripts/gen_benchmark_viz.py` and copy this page's link — the Data Schematic itself
redeploys to GitHub Pages automatically on push to `master`._

## Running the benchmarks

*(28.0.0, [#4960](https://github.com/dathere/qsv/pull/4960), [#4964](https://github.com/dathere/qsv/pull/4964))* [`scripts/benchmarks.sh`](https://github.com/dathere/qsv/blob/master/scripts/benchmarks.sh) 10.x **requires hyperfine 2.0**, which changed the exports the script reads (earlier script versions flagged every benchmark as failed under hyperfine 2.0 and recorded nothing). The results archive now has a `peak_mem_mib` column (the largest peak RSS of a benchmark's timed runs), so memory regressions show up alongside slowdowns. A result that looks like the command didn't do the work (timed runs more than 3x apart, mean or peak memory far below the benchmark's last recorded version, or a failed output check) is kept out of the published results and quarantined in a local `suspect_results.csv` with the reason. Record a real one, such as a genuine large speedup, with `./benchmarks.sh accept <name>`.

`geocode geoclient` benchmarks run against a committed 100,000-row sample of NYC addresses when `QSV_GEOCLIENT_API_KEY` (or a self-hosted `QSV_GEOCLIENT_API_URL`) is set: uncached on 10,000 rows (the public API's rate limits rule out all 100k), and cached on all 100,000. The `QSVBM_*` settings are listed in [Benchmark Script Environment Variables](https://github.com/dathere/qsv/blob/master/docs/ENVIRONMENT_VARIABLES.md#benchmark-script-environment-variables).
