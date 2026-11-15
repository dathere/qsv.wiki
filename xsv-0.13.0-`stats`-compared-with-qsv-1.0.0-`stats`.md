As referenced in [Reddit qsv 1.0.0 announcement thread](https://www.reddit.com/r/rust/comments/1h4y2dm/comment/m08bgr1/?utm_source=share&utm_medium=web3x&utm_name=web3xcss&utm_term=1&utm_content=share_button).

> **Updated 2026-11-15 for qsv 29.0.0.** The original qsv 1.0.0 results are kept [below](#original-results-qsv-100-december-2024) for reference.

## Summary (qsv 29.0.0)

| Command | Columns | Mean wall time | vs xsv | Peak memory |
|:---|---:|---:|---:|---:|
| xsv 0.13.0 `stats --everything` | 12 | 3.821 s ± 0.035 s | — | 2.7 GiB |
| qsv 29.0.0 `stats --everything` | 49 | 0.442 s ± 0.010 s | **8.6x faster** | 0.8 GiB (3.2x less) |
| qsv 29.0.0 `stats --everything --infer-dates` | 49 | 0.598 s ± 0.011 s | **6.4x faster** | 0.9 GiB (2.9x less) |

_Column counts include the `field` column._

qsv computes 4x as many statistics, 6-9x faster, using about a third of the memory.

```bash
% hyperfine --warmup 1 --runs 10 \
   "xsv stats --everything NYC_311_SR_2010-2020-sample-1M.csv -o xsvstats-everything.csv" \
   "qsv stats --everything --force --cache-threshold 0 NYC_311_SR_2010-2020-sample-1M.csv -o qsvstats-everything.csv" \
   "qsv stats --everything --infer-dates --force --cache-threshold 0 NYC_311_SR_2010-2020-sample-1M.csv -o qsvstats-everything-inferdates.csv"
Benchmark 1: xsv stats --everything NYC_311_SR_2010-2020-sample-1M.csv -o xsvstats-everything.csv (10 runs)
                mean     ±       σ          min     …     max
  Wall Time    3.821 s   ±   0.035 s      3.773 s   …   3.881 s
  Memory         2.7 GiB ±     0.1 GiB      2.5 GiB …     2.8 GiB

Benchmark 2: qsv stats --everything --force --cache-threshold 0 NYC_311_SR_2010-2020-sample-1M.csv -o qsvstats-everything.csv (10 runs)
                mean     ±       σ          min     …     max
  Wall Time    0.442 s   ±   0.010 s      0.421 s   …   0.459 s            -88.4%  (8.6x faster)
  Memory         0.8 GiB ±     0.0 GiB      0.8 GiB …     0.9 GiB          -68.6%  (3.2x less)

Benchmark 3: qsv stats --everything --infer-dates --force --cache-threshold 0 NYC_311_SR_2010-2020-sample-1M.csv -o qsvstats-everything-inferdates.csv (10 runs)
                mean     ±       σ          min     …     max
  Wall Time    0.598 s   ±   0.011 s      0.582 s   …   0.620 s            -84.4%  (6.4x faster)
  Memory         0.9 GiB ±     0.0 GiB      0.9 GiB …     1.0 GiB          -65.6%  (2.9x less)
```

* Benchmarked with [hyperfine](https://github.com/sharkdp/hyperfine) 2.0.0 on an Apple Mac Mini 2023 (M2 Pro, 12 CPU cores, 32GB RAM, 1TB SSD) running macOS 27.2.1, [using a million row, 41 column, 520 MB sample of NYC's 311 data](https://raw.githubusercontent.com/wiki/dathere/qsv/files/NYC_311_SR_2010-2020-sample-1M.7z).
* qsv 29.0.0 is the prebuilt, PGO-optimized `aarch64-apple-darwin` binary. `xsv` 0.13.0 was installed by running `cargo install xsv`.
* The CSV was indexed beforehand (`qsv index`), so both tools used their parallel, multi-threaded code paths.
* `--force --cache-threshold 0` makes qsv recompute the stats on every run and skip writing the [stats cache](https://github.com/dathere/qsv/blob/master/docs/PERFORMANCE.md#stats-cache), so cached results never help qsv.

### xsv 0.13.0 `stats --everything`
12 columns: `field`, `type`, `sum`, `min`, `max`, `min_length`, `max_length`, `mean`, `stddev`, `median`, `mode`, `cardinality`  
3.821 secs  
https://github.com/dathere/qsv/blob/master/docs/misc/xsvstats-everything.csv

### qsv 29.0.0 `stats --everything`
49 columns (`field` plus 48 statistics), up from 38 in qsv 1.0.0.  
These 12 columns are new since 1.0.0: `cv_length`, `geometric_mean`, `harmonic_mean`, `n_negative`, `n_positive`, `n_zero`, `percentiles`, `sortiness`, `stddev_length`, `uniqueness_ratio`, `variance_length` and `zero_padded_numeric`.  
qsv 1.0.0 appended its four dataset-level "stats" (rowcount, colcount, filesize, fingerprint hash) to the CSV as extra rows, with values in a `qsv__value` column. That column and those rows are gone. qsv now keeps this metadata in the stats cache file (`<FILESTEM>.stats.csv.json`).  
See [STATS_DEFINITIONS.md](https://github.com/dathere/qsv/blob/master/docs/STATS_DEFINITIONS.md) and https://github.com/dathere/qsv/wiki/Supplemental#stats-command-output-explanation for more info.  
0.442 secs  
https://raw.githubusercontent.com/wiki/dathere/qsv/files/qsv-29.0.0-stats-everything.csv

### qsv 29.0.0 `stats --everything --infer-dates`
Same as above, but with date inferencing.  
0.598 secs  
https://raw.githubusercontent.com/wiki/dathere/qsv/files/qsv-29.0.0-stats-everything-inferdates.csv

---

## Original results: qsv 1.0.0 (December 2024)

```bash
% hyperfine 'xsv stats --everything ~/Downloads/NYC_311_SR_2010-2020-sample-1M.csv -o /tmp/xsvstats-everything.csv'
Benchmark 1: xsv stats --everything ~/Downloads/NYC_311_SR_2010-2020-sample-1M.csv -o /tmp/xsvstats-everything.csv
  Time (mean ± σ):      3.246 s ±  0.251 s    [User: 15.675 s, System: 1.192 s]
  Range (min … max):    3.024 s …  3.887 s    10 runs
 
% hyperfine 'qsv stats --everything ~/Downloads/NYC_311_SR_2010-2020-sample-1M.csv -o /tmp/qsvstats-everything.csv'
Benchmark 1: qsv stats --everything ~/Downloads/NYC_311_SR_2010-2020-sample-1M.csv -o /tmp/qsvstats-everything.csv
  Time (mean ± σ):      2.158 s ±  0.181 s    [User: 10.857 s, System: 0.663 s]
  Range (min … max):    1.947 s …  2.469 s    10 runs
 
% hyperfine 'qsv stats --everything --infer-dates ~/Downloads/NYC_311_SR_2010-2020-sample-1M.csv -o /tmp/qsvstats-everything-inferdates.csv'
Benchmark 1: qsv stats --everything --infer-dates ~/Downloads/NYC_311_SR_2010-2020-sample-1M.csv -o /tmp/qsvstats-everything-inferdates.csv
  Time (mean ± σ):      2.801 s ±  0.172 s    [User: 16.112 s, System: 0.753 s]
  Range (min … max):    2.578 s …  3.029 s    10 runs
```
* These benchmarks were compiled on an Apple Mac Mini 2023 model with an M2 Pro chip with 12 CPU cores & 32GB of RAM with a 1TB SSD running macOS Sequoia 15.2 Developer Beta, [using a million row, 41 column, 520 MB sample of NYC's 311 data](https://raw.githubusercontent.com/wiki/dathere/qsv/files/NYC_311_SR_2010-2020-sample-1M.7z).   
`xsv` was installed by running `cargo install xsv`. 

### xsv 0.13.0 `stats --everything`
12 columns  
3.246 secs  
https://github.com/dathere/qsv/blob/master/docs/misc/xsvstats-everything.csv 

### qsv 1.0.0 `stats --everything`
37 columns and four dataset level "stats" (rowcount, colcount, filesize, fingerprint hash)  
2.158 secs 
https://github.com/dathere/qsv/blob/master/docs/misc/qsvstats-everything.csv

### qsv 1.0.0 `stats --everything --infer-dates`
same as above, but with date-inferencing  
2.801 seconds   
https://github.com/dathere/qsv/blob/master/docs/misc/qsvstats-everything-inferdates.csv
