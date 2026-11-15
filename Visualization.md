# Visualization

**Tier:** [Intermediate](Tier-Legend)
**Commands covered:** `viz`

> [!NOTE]
> Per-command flag reference lives in [`/docs/help/viz.md`](https://github.com/dathere/qsv/blob/master/docs/help/viz.md) — the same text `qsv viz --help` prints in your terminal. This page is the *workflow* layer: when to reach for each chart, how `viz smart` builds a dashboard for you, and the reasoning behind the defaults.

`viz` turns a CSV/TSV straight into interactive [Plotly](https://plotly.com/javascript/) charts — no notebook, no spreadsheet round-trip. Output is a **self-contained HTML file** (the Plotly runtime is embedded, so it works offline) written to `--output` or stdout. With a `viz_static` build you can export **PNG / SVG / PDF / JPEG / WebP** instead (needs a local Chrome/Chromium plus a matching `chromedriver` — see [Static image export](#static-image-export)). Pass `--open` to pop the result straight into your browser. Interactive HTML charts carry two custom Plotly-modebar buttons: a **⛶ fullscreen** toggle and a **legend** toggle that shows/hides the legend (handy when it crowds a dense plot). Both appear on every chart in both the single-chart HTML and the `viz smart` dashboard.

`viz` is behind the `viz` feature flag (✨) — it ships in the prebuilt `qsv` binaries but **not** in `qsvlite` or `qsvdp`. See [Binary Variants](Binary-Variants).

> [!IMPORTANT]
> **[22.0.1](https://github.com/dathere/qsv/releases/tag/22.0.1) is the first release to ship `viz` at all.** The command landed just after 21.1.0 was tagged, so no earlier release contains it — and if you are on a "p for portable" or `qsvpy` binary from an older release, it silently lacked `viz` even though the release notes of the day didn't say so. 22.0.1 enables `viz` across the **little-endian** publish targets.
>
> **`viz` does not work on big-endian targets** (s390x, ppc64 BE) — that combination is now a hard `compile_error!` rather than a binary that builds clean and misbehaves. (powerpc64**LE** is little-endian, so the guard doesn't fire there; `viz` is simply not enabled for that prebuilt.)

## Contents

| Section | Jump to |
|---|---|
| **[Gallery](#gallery)** · **[Quick decision table](#quick-decision-table)** | every chart type, rendered |
| **[`viz smart` — the Data Schematic](#viz-smart--the-auto-dashboard)** | [panels](#smart-panels) · [skew](#skew-aware-encoding) · [moarstats](#moarstats-informed-dashboards) · [`--bivariate`](#bivariate) · [animation](#judicious-animated-panels) · [photos](#photo-hovers) · [distribution panels](#distribution-panels) · [downsampling](#downsampling) · [data viewer](#data-viewer) · [guided Tour](#guided-tour) · [languages](#localized-schematics) · [live mode](#live-mode-with-qsv-clientd) · [embedding](#embedding) |
| **[The Data Dictionary](#data-dictionary)** | [panel selection](#dictionary-guided-panel-selection-experimental) · [hand-tuning](#hand-tuning-the-data-dictionary) · [KPI row](#kpi-row) · [units & money](#units-and-money) · [denominators](#dictionary-denominator) · [pipelines](#pipelines) · [`--dict-info`](#dict-info) |
| **[Chart subcommands](#chart-subcommands)** | [animation, range & annotation](#animation) · [hierarchy charts](#hierarchy-charts) |
| **[Maps & geography](#maps)** | [point maps](#maps-in-depth) · [choropleths](#choropleths) · [Census boundaries](#census-boundaries) · [`--check-geojson-key`](#check-geojson-key) · [point-in-polygon](#point-in-polygon) · [rate maps](#rate-maps) |
| **[Theming](#theming)** · **[Static image export](#static-image-export)** · **[Output & file size](#output-and-file-size)** | |

## Gallery

A single page rendering **every** chart type below, generated from the sample datasets in [`examples/viz/`](https://github.com/dathere/qsv/tree/master/examples/viz):

- **▶ View the gallery** (rendered): <https://dathere.github.io/qsv/gallery.html>
- Raw HTML (downloads / shows source): <https://raw.githubusercontent.com/dathere/qsv/master/examples/viz/gallery.html>
- The datasets + a copy-paste command per chart: [`examples/viz/README.md`](https://github.com/dathere/qsv/blob/master/examples/viz/README.md)
- The WPRDC 2-1-1 and Boston 311 Data Schematics each have a **"Make it a Live Data Schematic"** how-to: download the page and the exact data it was rendered from, register it with qsv-clientd, and open it from disk ([live mode](#live-mode-with-qsv-clientd)). The two data files too large to commit are attached to the [27.0.1 release](https://github.com/dathere/qsv/releases/tag/27.0.1) *(28.0.0, [#4952](https://github.com/dathere/qsv/pull/4952))*.

_The **sunburst** figures (the standalone `sunburst` and the `--dictionary infer, sunburst` dashboard) render their in-sector labels **radially** — running along each ring's spoke — a plotly.js 3.6 refinement that keeps deep-path labels legible instead of clipping them tangentially._

> [!NOTE]
> The gallery is served from **GitHub Pages**, published from [`examples/viz/`](https://github.com/dathere/qsv/tree/master/examples/viz) by a [workflow](https://github.com/dathere/qsv/blob/master/.github/workflows/viz-gallery-pages.yml) on every push to `master`. It renders with the correct `text/html` type, so the charts and the embedded smart-dashboard iframes load directly — no third-party proxy. The `raw.githubusercontent.com` link above serves `.html` as `text/plain` (shows source), so use it only to view or download the file.

## Quick decision table

| If you want to… | Use | Notes |
|---|---|---|
| A one-shot overview of an unfamiliar dataset | `viz smart` | Builds a neuro-symbolic **Data Schematic** |
| Compare a measure across categories | `viz bar` | `--agg sum\|mean\|count\|min\|max` when x repeats |
| Show a trend over time / an ordered x | `viz line` | x is sorted numerically/temporally |
| Relate two numeric columns | `viz scatter` | optional `--series` to color by group |
| Relate three numeric columns | `viz scatter3d` | 3D scatter; `--color`/`--size` encodings |
| See the 2D density of two numerics | `viz contour` | binned density grid; `--bins` |
| See the distribution of one numeric column | `viz histogram` | `--bins` (default auto) |
| Summarize spread (quartiles, outliers) | `viz box` | optional grouping x column |
| See distribution *shape* (modes, shoulders) + spread | `viz violin` | box + KDE density silhouette; same inputs as `box` |
| Show parts of a whole | `viz pie` | `--donut` for a ring; `--y` value or counts |
| Show stage-by-stage drop-off | `viz funnel` | `--x` stage, optional `--y` value (counts when omitted); stages keep file order. `--area` draws a funnel area sized by each stage's share of the total; its outline always narrows, so it warns when a stage outgrows the one before (_26.0.0_) |
| Show a nested part-to-whole as sized tiles | `viz treemap` | nested rectangles — area encodes size (best for size comparison); `--cols dim1,dim2…` (levels, outer first), optional `--value`/`--agg` |
| Show a nested hierarchy as rings | `viz sunburst` | concentric rings — emphasize parent-child structure (best for deeper paths); same inputs as `treemap` |
| Show a nested hierarchy as level-aligned bars | `viz icicle` | stacked bars per level — level-aligned, good for deep, wide hierarchies; same inputs as `treemap` |
| Spot correlations across many numerics | `viz heatmap` | Pearson matrix (RdBu, −1…1) — no `--x/--y/--z` |
| See every pairwise scatter at once | `viz splom` | scatter-plot matrix over `--cols` (default: all numeric) in an N×N grid with shared axes |
| Trace how categories co-occur | `viz parcats` | parallel-categories flow — ribbons sized by row count; `--cols dim1,dim2…` (best with 3-4) |
| Read many numerics row by row | `viz parcoords` | parallel coordinates — one line per row across `--cols` (default: all numeric), colored by `--color`; drag an axis to filter. `viz smart` adds it automatically when 3+ measures correlate; `--no-parcoords` turns that off. _26.0.0_ |
| Cross-tabulate two categories by a measure | `viz heatmap` | give `--x`, `--y` **and** `--z` (pivot mode) |
| Plot OHLC price action | `viz candlestick` / `viz ohlc` | `--ohlc-open --high --low --close` |
| Show flows between nodes | `viz sankey` | `--source --target [--value]` |
| Compare entities across many axes | `viz radar` | `--cols a,b,c…` + optional `--series` |
| Show three parts of a whole | `viz ternary` | `--cols a,b,c` (exactly 3 numeric parts); each row at its shares of a+b+c on a triangle. `--series`, or `--color`/`--size`. Rows with a blank, negative or all-zero part are skipped and counted. _26.0.0_ |
| Show totals around a circle (wind rose) | `viz barpolar` | one bar per `--x` category, clockwise from north; `--y`/`--agg` or row counts; `--series` stacks. Compass labels sit at their true bearings; `--degrees` does the same for a numeric bearing column. _26.0.0_ |
| Plot lat/lon points on a map | `viz map` | tile basemap; `--color`/`--size` encodings or `--density` heatmap |
| Plot lat/lon on an offline projection map | `viz geo` | no tiles/token; `--projection`; same encodings as `map` |
| Fill whole regions by a value | `viz choropleth` | countries (ISO-3) / US states built-in, or custom `--geojson`; `--geocode` derives codes from lat/lon |
| Bin lat/lon points into custom regions | `viz choropleth` | point-in-polygon into a `--geojson`, colored by count or a `--value` measure |
| Map US counties/ZCTAs/tracts/places **without a GeoJSON** | `viz choropleth` | `--geojson auto` fetches Census TIGERweb boundaries — [details](#census-boundaries) *(23.0.1)* |
| Map US regions named by **county or city name**, not code | `viz choropleth` | `--geojson auto` (+ `--region-state` for counties, `--geocode` for cities) — [details](#census-boundaries) *(23.0.1)* |
| Chart a **rate** instead of a raw count | `viz choropleth` | `--denominator-key` / `--denominator` / `--denominator census` — [details](#rate-maps) *(23.0.1)* |
| Find out why a choropleth shades nothing | `viz choropleth` | `--check-geojson-key` ranks every candidate `--feature-id-key` — [details](#census-boundaries) *(23.0.1)* |
| Narrate a dashboard for a specific audience | `viz smart` | `--tour-audience "the City Council"`, `--tour-steps <n>` — [details](#guided-tour) *(23.0.1)* |

<a name="viz-smart--the-auto-dashboard"></a>
<a name="smart-panels"></a>
## `viz smart` — the Data Schematic

`viz smart` is the **command**; what it produces is a **Data Schematic** — a single, self-contained rendering of a dataset's schema and statistics in which **every claim shown is checkable against the data it describes**.

Where a data dictionary lists fields one at a time, alphabetically and unordered, a schematic shows components *and how they connect*: measures that correlate, stages that follow one another in a process, dimensions that nest into a hierarchy, a date column that paces a numeric one, a latitude that is meaningless without its longitude. That's the part a dictionary has nowhere to put — and the part a schematic makes **falsifiable**, since anyone with the file in front of them can refute a wrong drawing. The format is tool-neutral and specified in [`docs/DATA_SCHEMATIC.md`](https://github.com/dathere/qsv/blob/master/docs/DATA_SCHEMATIC.md); `viz smart` is qsv's implementation of it.

It is [neuro-symbolic](https://en.wikipedia.org/wiki/Neuro-symbolic_AI) by construction. Deterministic, reproducible statistics and heuristics decide **what gets drawn and what the numbers are**; an LLM handles only what computation cannot — classifying each field against a shared concept vocabulary, world knowledge, translation. Because that drafted schema is saved as an **editable sidecar** (see [Hand-tuning the Data Dictionary](#hand-tuning-the-data-dictionary)), a data steward or curator can ratify or correct anything the LLM proposed and re-render from the corrected schema.

`smart` profiles the dataset from qsv's [stats cache](Stats-Cache-and-Caching) (🪄) and lays out one panel per column in a grid:

- **KPI overview row** — when the dataset has headline numeric measures, the dashboard **leads** with a strip of "big number" tiles, one per measure (**summed** for extensive quantities, **averaged** for intensive ones). With a [`--dictionary`](#dictionary-guided-panel-selection-experimental), two optional per-field hints in the field's `x-qsv` object upgrade a tile: a validated **`x-qsv.gauge_range`** `[min, max]` that contains the value renders it as a **GAUGE** on that canonical scale (e.g. `[0,1]` for a ratio, `[0,100]` for a percent), and an **`x-qsv.target`** number adds a **"vs target" DELTA** (value − target). `describegpt --dictionary` now emits `gauge_range` for canonical-scale measures; `target` is a goal you hand-author (never fabricated). Overall dataset completeness stays a quiet "Completeness:" line in the header metadata, not a tile. Omitted for static image exports and for datasets with no headline measure.
- **Correlation heatmap** — a Pearson matrix when there are 2+ continuous numeric columns, plus a **correlated-pair drill-down** of the strongest pair beside it: a scatter, or — for large datasets where a scatter would overplot — a **2D density contour** (which embeds only a fixed bin grid). With 3+ numeric columns, a **3D scatter** of the strongest-correlation triple is added as well.
- **Time-series trend** — a line of the first continuous numeric column over a detected date/datetime column. (**New in 24.0.0:** with a [`--dictionary`](#dictionary-guided-panel-selection-experimental), a column of 4-digit years tagged as time — e.g. `Program_Year`, concept `time.date` — also serves as a yearly axis; `stats` types bare years as Integer, not Date.)
- **Seasonality rings** — a polar panel that scores hour of day, day of week and month of year from the date/datetime column, and draws a ring for every cycle that is real, strongest first; each slot is plotted relative to its local average, as one polar bar per hour, day or month, with the first phase (00h, Mon, Jan) at the top and running clockwise (through 25.0.0, a filled line ring starting at 3 o'clock and running counterclockwise). A dataset with no real cycle gets no panel. HTML only. (**New in 24.0.0** — on 23.0.1 and earlier the panel folded onto one cycle chosen by column type and plotted raw counts without testing the cycle; see [Recent `viz` changes (24.0.0)](#recent-viz-changes-2400).)
- **Part-to-whole hierarchy** — when 2+ low-cardinality dimensions are present, a full-width **treemap** (shallow 2-level hierarchy — area encodes size), **sunburst** (deeper 3-level hierarchy — concentric rings), or **icicle** (level-aligned stacked bars) nesting them. `auto` follows best practice for the depth; override with `--hierarchy-style auto|treemap|sunburst|icicle`. A panel is only auto-built when the dimensions are **actually associated** (bias-corrected Cramér's V ≥ 0.10 across every pair) — nesting statistically independent categoricals just replicates each level's marginal at every branch and tells you nothing the separate frequency bars don't, so that case is skipped with a note on stderr. An explicit `--hierarchy-style treemap|sunburst|icicle` bypasses the screen and forces the panel.
- **Pipeline funnel** — a *declared* process (planned → committed → spent, or Impression → Click → Lead → Conversion) drawn as a single panel instead of leaving the drop-off scattered across three unrelated box titles as "% zeros" annotations. This panel's **only** source is a [`--dictionary`](#dictionary-guided-panel-selection-experimental): a dataset-level `x-qsv.relationships` entry with `"kind": "pipeline"`, in either of two hand-editable encodings — stages as **columns** (`members` lists the stage columns in process order, **widest/upstream first**) or stages as **row values** (`stage_column` names the category column, `stages` lists its values in order, optional `value_column` names the measure to sum). **Declared order is authoritative and is never re-sorted by size**, so a stage that outruns its predecessor stays visible: the panel switches to a **bridge** rather than drawing a funnel that widens. A declaration naming a missing column, or a stage that is an average/rate rather than a summable amount, is skipped with a note instead of erroring.
- **Geographic map** — when a latitude/longitude column pair is detected (by header name + numeric type + plausible coordinate ranges), a map **leads the dashboard on a full-width row**: a **MapLibre tile map** for a local extent, or an offline **`ScatterGeo` projection world-overview** (no tiles or token) when the coordinates span a continental/global area. Points far from the cluster centroid (beyond the Tukey far-out fence of all point-to-centroid distances) are flagged as **geographic outliers** — drawn with a distinct marker and excluded from the core extent, so a few strays don't inflate the zoom. With the [`geocode`](Geospatial) feature, the core extent's bounding box is **reverse-geocoded** against the local Geonames index and drawn as a labeled box plus a location summary (e.g. *"New York & New Jersey, United States"*); when outliers exist, a second dotted box marks the full extent and the HTML map gains **"Core extent" / "Full extent"** buttons to jump between views. In **static image export** the map renders as an offline `ScatterGeo` projection fit to the data extent (US-spanning data uses `albers-usa`) — only the **MapLibre tile map and 3D scatter stay HTML-only**. A dense point map opens as individual points with an in-map **"Clusters/Points" toggle** that collapses crowded areas into native MapLibre count bubbles (expanding back to hoverable points on zoom-in); **`--cluster auto|on|off`** controls when the toggle is offered (auto: markers-only cores past ~1,000 points), and **`--heatmap-density <n>`** opts back into a static `DensityMap` heat surface at or above `<n>` points instead.
- **Geographic choropleth** — a companion panel to the point map. When the lat/lon points reverse-geocode to **two or more regions**, `smart` adds a filled-region panel: a per-**US-state** fill when every point lands in the United States, otherwise a per-**country** (ISO-3) fill, framed to the filled geometries via Plotly `fitbounds` so regions are never clipped. This panel needs the [`geocode`](Geospatial) feature (bundled in the prebuilt `qsv`/`qsvpy` binaries and any `all_features` build); a minimal `viz`-only build shows just the point map. Supply a custom **`--geojson`** (with **`--feature-id-key`**) to instead bin each point into the polygon that contains it — **point-in-polygon**, exact, no geocoding — colored by row count or a `--value`/`--agg` measure. Points falling outside every region snap to the nearest one within `--snap-max-dist` or are dropped (`--no-snap`); the dropped-point count is reported in the panel title. See [point-in-polygon binning](#point-in-polygon) for how the snap cap is derived. Metro-scale region sets render on a token-free MapLibre tile basemap; country/continental sets use the offline projection. With **no `--lat`/`--lon` at all**, supplying a `--geojson` plus a [`--dictionary`](#dictionary-guided-panel-selection-experimental) that tags a column as a **geographic region code** (recognized concepts include `zip_code`/`zip`/`postal_code`, `census_tract`, `county`/`county_fips`, `state`/`state_fips`, `country`, and `fips`) leads the dashboard with **summary choropleths** built by aggregating rows on that code — a count-per-region fill, plus a median-of-measure fill when the dataset has a measure column — matching the codes to feature ids (zero-padding short zips to 5 digits).
- **Distribution panels (violins by default)** — for continuous numeric columns. By default (`--violin auto`) each panel is a **violin**: a KDE density silhouette wrapped around an inner quartile box + mean line, revealing shape (modes, shoulders) that a plain box hides. Two kinds of column keep an **honest box** instead: those on a **logarithmic value axis** (Plotly estimates the KDE in linear space, which a log axis would distort) and those with **fewer than 20 distinct values** (too few for a meaningful KDE — the curve turns into a comb). Confirmed-**bimodal** columns still route to a **histogram** first (see moarstats below). Force the choice with `--violin auto|on|off`: `on` violins even the log/low-cardinality columns; `off` keeps every distribution panel a box.
  - **Point overlay** follows a **size heuristic** measured against each column's **non-null** value count (not the dataset row count): every point for small columns (≤ 1,000 values), Tukey outliers for medium (≤ 10,000), and none above that (a box then stays a fast cache-only quartile summary). In a **dense grid** (> 8 panels) an all-points overlay demotes to outliers-only, where clouds turn to noise. Smart **violins** cap their overlay at **outliers** regardless (the KDE already shows what an all-points cloud would). Pass `--box-points outliers|all|suspected|none` to force a mode (accepted by `smart`, not just `box`/`violin`).
  - `--box-points none` only **hides the points**, not the panel: a violin still renders (its KDE needs the raw values anyway). The cache-only escape hatch is **`--violin off --box-points none`**.
- **Frequency bars** — for low-cardinality categoricals, booleans, and ratings. Each bar chart shows the **top-N categories** (`--limit`, default 10) plus two aggregate buckets that mirror [`qsv frequency`](Aggregation-and-Statistics#frequency): a **`(NULL)`** bar for empty cells and an **`Other (N)`** bar collecting the categories beyond the limit (N = how many distinct values were rolled up). Both are drawn in muted grey to read as summaries, set apart from the palette-colored real categories, and are shown by default — suppress them with `--no-nulls` / `--no-other`.

When one bucket **dwarfs** the rest (e.g. a dominant `(NULL)` or `Other`), the panel switches its y-axis to a **logarithmic scale** so the small categories stay readable. This is controlled by `--log-scale auto|on|off` (default `auto`, which kicks in only on high-dynamic-range panels; `on` forces it on every frequency panel, `off` keeps everything linear). A log panel carries two redundant cues so it's never mistaken for linear: a **`count (log)`** y-axis title, and **diagonal hatching** on the muted-grey `(NULL)`/`Other` bars.

ID-like (near-unique) and high-cardinality text columns are reported and skipped. (**24.0.0+:** a near-unique **Float** is treated as a measure, not an ID.) By default the dashboard **fits the data** (up to 65 panels; 64 through 25.0.0) for **both HTML and static image export**: up to 8 cartesian panels render as one typed subplot grid; beyond 8, HTML switches to an inline-div grid of independent plots and static export uses domain-positioned axes to fit them all in a single image. Cap the count with `--max-charts`.

<a name="skew-aware-encoding"></a>
### Skew-aware encoding 🪄

With `--smarter` (see **moarstats-informed dashboards** below, or a pre-extended stats cache), `smart` reacts to a measure's **skew** rather than plotting it flat:

- **Inequality panels** — for a heavily concentrated additive measure (spend, payments, population), `smart` adds a **Lorenz curve** with its **Gini coefficient**, which says "how unequally is this distributed?" in a way a box plot can't. (**New in 24.0.0:** the panel also shows the **Hoover index** — the share of the total that would have to move to reach equality.)
- **Log-scale boxes** — a right-skewed money-like column draws its distribution panel on a **log axis** so the bulk of the data isn't crushed against zero by a long tail, with an explicit on-chart cue that the axis is logarithmic.

`examples/viz/cms_medicare_providers.csv` (30,007 Medicare practitioners) is the worked example — see the [gallery](https://dathere.github.io/qsv/gallery.html).

<a name="moarstats-informed-dashboards"></a>
### moarstats-informed dashboards 🪄

If you run [`moarstats`](Aggregation-and-Statistics#moarstats) before `viz smart`, the dashboard reads the **extended statistics** it adds to the stats cache and makes better chart choices. Without a moarstats run the behavior is unchanged — the extra stats are simply absent, so `smart` falls back to its defaults.

> [!TIP]
> Pass **`--smarter`** to do this in one step — `viz smart` runs `moarstats --advanced` for you (one extra pass over the data, writing the `.stats.csv` sidecars + an `.idx` index) before building the dashboard.

- **Bimodal → histogram.** A continuous column flagged bimodal/multimodal (high *bimodality coefficient*) renders as a **histogram** instead of a box plot — a box plot summarizes by quartiles and would hide the separate peaks. Plain `viz smart` computes the bimodality coefficient itself from exact moments, the same way `moarstats --advanced` does, so `--smarter` isn't needed for this (24.0.0+; on 23.0.1 and earlier it needed `moarstats --advanced`).
- **Box shape hints.** Box panels are annotated with the column's skew direction and outlier share — e.g. `account_age_days (right-skewed, 4.7% outliers)` — from the moment skewness (G1, cut at 0.5) and outlier-percentage stats, and titles show as many hints as fit, listing the rest on hover. These work from a plain `qsv moarstats` run. (24.0.0+; 23.0.1 and earlier used Pearson's second skewness coefficient and showed at most two hints — see [Recent `viz` changes (24.0.0)](#recent-viz-changes-2400).)
- **Concentrated categoricals.** A high-cardinality categorical that would normally be skipped as ID-like noise is kept as a top-N bar when its *normalized entropy* is low (a few dominant categories rather than near-uniform noise).
- **Benford first-digit panels** (25.0.0). An additive measure that passes `moarstats`' Benford gate (at least 100 non-zero values spanning two or more orders of magnitude) gets a panel comparing how often each leading digit 1–9 occurs with what [Benford's law](https://en.wikipedia.org/wiki/Benford%27s_law) predicts. The title gives the cached `benford_mad` and Nigrini's verdict: close (< 0.006), acceptable (< 0.012), marginal (< 0.015) or nonconforming. A deviation is a reason to look closer, not proof of error. At most two per page, least conforming first. Needs `moarstats --advanced`.
- **File-order drift hint** (25.0.0). A box/violin title adds "drifts in file order" when a measure's lag-1 autocorrelation (`moarstats --advanced`) is 0.5 or more: the rows are sorted by it, trend, or were appended in batches. It is left out when the file runs in the order of the charted date column, because the time-series panel already shows that trend.
- **Fit line on the strongest-pair scatter** (25.0.0). Not a moarstats feature: the least-squares line is computed from the plotted points, so it appears with or without `--smarter`. Its hover gives the equation and r². It is left off log axes, where a straight line would render as a curve.

```bash
# one step: --smarter runs moarstats --advanced for you first
qsv viz smart customer_spend.csv --smarter -o spend_dashboard.html

# or do it manually — extend the stats cache, then let viz smart reuse it
qsv moarstats --advanced customer_spend.csv
qsv viz smart customer_spend.csv -o spend_dashboard.html
# monthly_spend (bimodal) -> histogram; account_age_days (skewed) -> annotated box
```

The sample above uses [`customer_spend.csv`](https://raw.githubusercontent.com/dathere/qsv/master/examples/viz/customer_spend.csv) (300 customers with a bimodal `monthly_spend` and a right-skewed `account_age_days`). Under the hood, `moarstats` regenerates the stats cache with the extra columns and `viz smart` reuses it — see [Stats Cache & Caching](Stats-Cache-and-Caching).

<a name="bivariate"></a>
### Pairwise associations — `--bivariate`

The correlation heatmap is **Pearson-only**, so it sees numeric columns and nothing else.
**`--bivariate`** adds two overview panels driven by [`qsv moarstats --bivariate`](Aggregation-and-Statistics#moarstats) that work across **numeric *and* categorical** columns:

- a **normalized mutual information (NMI) heatmap** over every column pair, and
- a ranked **"top relationships"** bar of the strongest pairs, added when there are more than 8 chartable columns.

```bash
qsv viz smart permits.csv --bivariate -o permits.html
```

Three things worth knowing:

- **The ranked bar has a support floor; the heatmap does not.** A pair must have a co-occurring row count of at least **10%** of the best-supported pair's to appear in the bar — otherwise two sparsely-populated columns that only ever co-occur in a narrow row slice could post a technically-perfect NMI and crowd out a broader, more meaningful association. Each bar's hover shows its co-occurring row count. The heatmap still shows every pair.
- **Nonlinearity is flagged.** A numeric pair whose Spearman rank correlation diverges sharply from its Pearson correlation is marked `nonlinear` in the hover — the case the Pearson heatmap alone would under-report.
- **It turns other things on.** `--bivariate` implies **`--smarter`**, and when `--dictionary` isn't already set it also implies **`--dictionary infer`**, so the identifier / PII / free-text exclusion has semantic signal to work with. Map `--lat`/`--lon` columns are excluded too.

> [!NOTE]
> Capped at **50 columns** (1,225 pairs). Wider datasets skip both panels with a warning — run `qsv moarstats --bivariate` directly for the full pairwise output.

<a name="judicious-animated-panels"></a>
### Judicious animated panels

`smart` may add **at most one** animated panel per dashboard, and only when the motion is genuinely informative. When several qualify, the priority is: a **Gapminder-style entity-bubble** chart, then an **animated geo reveal** of dated global-extent points, then a **pair-drift** scatter (the numeric pair whose per-time-bucket centroid path bends the most, colored by time bucket).

Control it with `--slider auto|on|off` — `auto` (the default) requires a strong signal (a date column and enough time buckets), `on` lowers the bar to as few as two buckets but still requires a genuinely drifting relationship, and `off` never animates. Axis ranges are pinned across frames so nothing jumps.

<a name="photo-hovers"></a>
### Photo hovers on the map panel

When a column holds **image URLs** (detected from the stats cache — an `http(s)` value ending in a common image extension), **`--photos`** turns the `smart` map panel into a visual browse of the underlying records: dwell on a point for 2 seconds and that row's photo opens in a small preview card beside the pointer. Arrow keys page through a row with several photos, Escape dismisses the card, and points that have photos say so in their hover label. Where the image host allows cross-origin reads, fetched images are cached in the browser's IndexedDB so re-dwelling or reloading serves them locally; otherwise the preview falls back to an ordinary image load.

> [!WARNING]
> `--photos` is **off by default, deliberately.** Images load from whatever third-party host the *data* names, so enabling it makes everyone who opens the dashboard request those URLs directly — revealing their IP address to that host. Nothing is fetched until a viewer dwells on a point. Embedding every mapped point's URLs also grows the HTML. Applies to HTML output only (static exports are unaffected), and only on the tile-basemap map panel.

<a name="distribution-panels"></a>
### Distribution panels: how many points get drawn

Two flags govern the distribution panels, and they interact. `--violin auto|on|off` picks the
**panel shape**; `--box-points outliers|all|suspected|none` picks the **point overlay**.

Reading the raw values is what lets Plotly draw true Tukey whiskers (1.5×IQR) with the
out-of-fence points as outliers — so the overlay decision is also a *data-access* decision, and
`viz smart` defaults to a size heuristic measured against each column's **non-null value count**
(not the dataset row count):

| Non-null values in the column | Default overlay | Data access |
|---|---|---|
| ≤ 1,000 | every point, jittered | one batched pass |
| ≤ 10,000 | outliers only | one batched pass |
| > 10,000, column **has** outliers | outliers on a precomputed quartile box | one pass collecting only out-of-fence values, capped |
| > 10,000, column has **no** outliers | none — cache-only quartile summary | **no data re-scan** |

Two modifiers to that table:

- In a **dense grid** (more than 8 panels) an all-points overlay demotes to **outliers-only** — at that size an all-points cloud is noise.
- A **smart violin panel skips the `all` upgrade entirely** and overlays only the outliers unless you ask otherwise: its KDE silhouette already shows what the cloud would.

An explicit `--box-points` mode **overrides the heuristic** and is applied to every panel
(one batched pass to read the values). The exception is `none`, which keeps the cache-only box
for **box** panels.

#### Violin sizing

`--violin auto` (the default) draws a violin for every continuous column **except** two kinds
that keep an honest box: those on a **logarithmic value axis** (Plotly estimates the KDE in
linear space, which a log axis would geometrically distort) and those with **fewer than 20
distinct values or fewer than 50 non-null observations** (too few for a meaningful KDE — the
curve would be smoothing artifact). `on` violins those too; `off` never draws one. KDEs are
clamped to each column's observed range (Plotly `spanmode: "hard"`), so a bounded or discrete
measure can't show density past a natural limit.

| Non-null values | Violin |
|---|---|
| ≤ 10,000 | exact violin, with the point overlay |
| ≤ 30,000 | exact violin, **no** point overlay |
| > 30,000 | silhouette + inner box from a deterministic evenly-strided sample of at most 30,000 values, no overlay, titled **"(sampled)"** |

The 30,000 figure is one-fifth of the smart point budget, so it scales with
[`QSV_VIZ_MAX_POINTS`](Environment-Variables). A strided sample misses the true extremes, which
is why a sampled violin carries no point overlay and says so in its title.

> [!TIP]
> **`--box-points none` hides points, it does not cache-only the panel.** A violin still renders
> under `none` — its KDE needs the raw values anyway. The genuine cache-only escape hatch is
> **`--violin off --box-points none`**.

<a name="downsampling"></a>
### Data size & downsampling

To keep the self-contained HTML small and fast even on millions of rows, the point-heavy `viz smart` panels embed **at most 150,000 points** per series (tunable with [`QSV_VIZ_MAX_POINTS`](Environment-Variables)). Panels that summarize rather than plot raw points are unaffected: **box plots** read quartiles straight from the [stats cache](Stats-Cache-and-Caching) (the point overlay follows its own size heuristic — see above), **frequency bars** embed category counts, the **correlation heatmap** embeds a fixed coefficient matrix, and the **density contour** embeds a fixed bin grid. Two algorithms do the thinning, picked by panel:

| Panel | When it downsamples | Algorithm |
|---|---|---|
| **Time-series trend** (line over a date/datetime) | > 150,000 points | **LTTB** (Largest-Triangle-Three-Buckets) |
| Scatter drill-down pair, 3D scatter triple, map/geo lat-lon points, histogram source values | > 150,000 points | Uniform stride (every *n*-th row) |
| **Violin** distribution panel | > 10,000 non-null values | Uniform stride to ≤ 10,000 values (silhouette + inner box only, **no point overlay**, panel titled **"(sampled)"**) |

Unlike a cache-only box, a **violin needs the raw values** to estimate its KDE, so it embeds them: a column with ≤ 10,000 non-null values draws an exact violin; a larger one draws its silhouette and inner box from a deterministic stride sample of at most 10,000 values (≈ 70 KB/panel, bounded memory). Because a strided sample misses the true extremes, a sampled violin carries no point overlay and is titled `(sampled)`.

- **LTTB** is *shape-preserving*: it selects points by largest triangle area in (x, y) space, so brief **spikes and peaks survive** instead of being stepped over, and the **earliest and latest observation are always kept**. It applies only to the time-series panel, whose x-axis is chronologically sorted (LTTB requires monotonic x). The algorithm is based on the paper [Downsampling Time Series for Visual Representation](https://skemman.is/bitstream/1946/15343/3/SS_MSthesis.pdf).
- **Uniform stride** keeps every *n*-th row (endpoint-inclusive, so the first and last row are retained). It's used where x isn't ordered — a scatter cloud has no monotonic axis — and where two columns must share the same row indices (e.g. a bubble chart's color and size encodings).

> [!NOTE]
> Downsampling is a **`viz smart`** behavior only. The explicit chart subcommands (`viz scatter`, `viz line`, `viz histogram`, …) plot **every** row you give them — cap the input yourself with [`sample`](Selection-and-Inspection), [`slice`](Selection-and-Inspection), or a [`sqlp`](SQL-and-Polars) `LIMIT` if a single chart gets too heavy.

```bash
# auto-fit dashboard for an unfamiliar file
qsv viz smart sales_sample.csv -o dashboard.html

# cap panels, lay out 3 columns, top-5 categories per frequency bar
qsv viz smart sales_sample.csv --max-charts 6 --grid-cols 3 --limit 5 -o dashboard.html
```

The sample above uses [`sales_sample.csv`](https://raw.githubusercontent.com/dathere/qsv/master/examples/viz/sales_sample.csv) (500 e-commerce orders, designed so the correlation heatmap spans the full red→blue scale).

<a name="data-viewer"></a>
### The data viewer drawer

**New in [22.0.1](https://github.com/dathere/qsv/releases/tag/22.0.1).** A Data Schematic is **explorable, not just viewable** — the data behind the charts ships *in the same file*.

Next to the row count in the schematic's metadata header sits a link: **"(Explore)"** when every row is embedded, or **"(Preview)"** when only the first N are. Either opens the underlying table in a **bottom drawer**, mirroring the Data Dictionary drawer. It's built on **vendored [DataTables](https://datatables.net/)** running vanilla — no jQuery — with CSV export, correct date sorting, global search, and per-column search widgets via DataTables ColumnControl.

`--preview-threshold <n>` decides which link you get (default **50,000**):

```bash
# default: ≤ 50,000 rows embeds every row → "(Explore)"
qsv viz smart data.csv -o schematic.html

# embed at most 5,000 rows → "(Preview)" on anything larger
qsv viz smart data.csv --preview-threshold 5000 -o schematic.html

# disable the viewer entirely — no link, no embedded data
qsv viz smart data.csv --preview-threshold 0 -o schematic.html
```

> [!NOTE]
> Embedded rows grow the HTML file (and browser memory) in proportion to **rows × columns**. `--preview-threshold` is the knob when a schematic gets too heavy to share. HTML output only — static image exports are unaffected.

### Rows and map points are cross-linked

Where the schematic has a map panel, the drawer and the map talk to each other **in both directions**: clicking a table row highlights its point on the map, and clicking a map point reveals its row — each scrolling the counterpart into view. Rows with no plottable coordinates are **pinned** rather than left silently unreachable. Clicking a region on a summary choropleth **filters the drawer** to just that region's rows.

<a name="guided-tour"></a>
### The guided Tour

A Data Schematic is a storytelling dictionary, but a first-time reader used to land on a wall of panels with no narrator — nothing explained that the dictionary drawer exists, that the data viewer has three complementary search surfaces, or *why* each panel was chosen.

Every `viz smart` HTML page now ships an **interactive guided tour**: auto-started the first time a reader opens the page, and relaunchable anytime from the **Tour** button. It walks the Data Dictionary drawer, the data viewer and the summary panels, explaining why each chart suits this data. A returning reader can jump past the general opening steps (the welcome step and the dictionary and data-viewer chapters) with the **Skip to panels →** link on their progress row, which lands on the first chart-panel spotlight (27.0.1, [#4859](https://github.com/dathere/qsv/pull/4859)). Alongside it, the page's three pills — the **Data Schematic** dictionary drawer, the **Tour** relaunch pill, and the **Explore**/**Preview** data viewer in the metadata table's Rows row — **pulse once on a reader's first visit**.

| Flag | Effect |
|---|---|
| `--tour-steps <n>` | How many chart panels the tour spotlights (**default 8**). Budgets the per-panel steps only — the introduction, dictionary chapter, data-viewer chapter and conclusion are always included. **`--tour-steps 0` suppresses the tour entirely**: no tour, no Tour button, no first-visit hint beacons |
| `--tour-audience <text>` | Who the tour talks to |

`--tour-audience` is forwarded to `describegpt` when `--dictionary infer` generates the dictionary, so the inferred dictionary carries an `x-qsv.tour` narration written for that audience. It defaults to **"Explain like I'm 10"**, but the same dataset will happily brief `"the mayor"`, `"the City Council"`, `"my 11th grade Civics class"`, `"my grandma"` or `"an urban planner"` — one flag, and the numbers stay identical while the story around them is re-pitched. Pair it with `--language` for a non-English narration.

> [!IMPORTANT]
> **The audience shapes the tour prose ONLY.** Field labels and descriptions keep their normal register, so re-pitching the narration never quietly rewrites the data dictionary.

> [!WARNING]
> **`--tour-audience` is ignored unless a FRESH `--dictionary infer` actually runs.** When an existing `<stem>.schema.json` sidecar is reused, the narration already baked into it is reused too. Delete the sidecar (or set `QSV_VIZ_DICT_FRESH=1`) to re-infer with a new audience. `smart` only.

#### Refining the narration: `x-qsv.tour`

A dictionary's **dataset-level** `x-qsv` object may carry a `tour` object that refines what the
tour says, without touching what it draws:

| Key | Effect |
|---|---|
| `overrides` | Replaces step prose **by step id** |
| `panels` | Replaces per-panel explanations, keyed by **raw field name**, or by an **`@kind` token** (`@kpi`, `@correlation`, `@map`, …) for overview panels |
| `panel_order` | Picks which panels the tour spotlights, in order |

`panel_order` is still capped by `--tour-steps`, and is **never amended** by the
frequency-distribution guarantee described above.

```json
"x-qsv": {
  "tour": {
    "overrides": { "intro": "This file tracks every building permit issued in 2024." },
    "panels": {
      "@kpi": "The headline totals — start here.",
      "permit_type": "Most permits are alterations, not new construction."
    },
    "panel_order": ["@kpi", "permit_type", "@map"]
  }
}
```

<a name="localized-schematics"></a>
### Localized schematics

**New in [22.0.1](https://github.com/dathere/qsv/releases/tag/22.0.1).** A Data Schematic renders in **the dataset's own language** — not just the UI chrome, but the chart strings and coverage notes too.

The language is resolved once, with **explicit intent winning over inference**:

1. **`--language <lang>`** — a BCP-47/ISO 639-1 tag (`es`), an ISO 639-3 code (`spa`, which is what describegpt's detection pass emits), or an English language name (`Spanish`).
2. **The dictionary's `x-qsv.detected_language_code`** — [`describegpt`](AI-and-Documentation#describegpt) detects the dataset's content language locally with [whatlang](https://github.com/greyblake/whatlang-rs), deterministically and at **zero token cost**.
3. **English**, otherwise.

```bash
# force Spanish, regardless of what the data looks like
qsv viz smart datos.csv --language es -o esquema.html

# let the dictionary's detected language drive it
qsv viz smart datos.csv --dictionary datos.schema.json -o esquema.html
```

Curated coverage is **eight languages**: `en`, `es`, `fr`, `de`, `it`, `pt-BR`, `ja`, `zh-CN`. `--language` is also **forwarded to describegpt** when inferring a dictionary, so a Spanish dataset gets a Spanish dictionary *and* a Spanish schematic without being asked twice.

<a name="data-dictionary"></a>
### Live mode with qsv-clientd

> **27.0.1, [#4848](https://github.com/dathere/qsv/pull/4848).** It needs a qsv-client release that includes qsv-clientd ([qsv-client#12](https://github.com/dathere/qsv-client/pull/12)).

A Data Schematic is a static file, but it can do more when [qsv-clientd](https://github.com/dathere/qsv-client/blob/main/docs/DAEMON.md) is running. qsv-clientd is an optional per-user daemon that comes with the qsv-client Python library. Every smart schematic carries a small bridge script. When the schematic is opened from disk (or served from `127.0.0.1`/`localhost`) and the daemon answers on `127.0.0.1:14470`, a **Live data** chip appears. Once you approve the pairing code it shows, the schematic can:

- **drill into rows**: click a frequency bar to see the rows behind it
- **refresh** its row count and stats, and tell you whether the data changed
- **re-render** itself with the arguments you registered
- **fetch the latest data** from a registered source URL or PID
- **run read-only queries** (`count`, `stats`, `frequency`, `search`, `slice`...) against its dataset

```bash
pip install qsv-client               # or: uv tool install qsv-client
qsv-clientd install                  # launchd agent (macOS) or systemd --user unit (Linux)
qsv viz smart data.csv -o data.html
qsv-clientd register data.csv --schematic data.html
# open data.html, click "Live data", then approve the code it shows:
qsv-clientd approve K7Q-4MZ
```

**Try it on CKAN data.** A schematic viewed on a CKAN site stays a static page, by design. To try live mode on a CKAN resource, copy its page address from your browser (or its download link) and let qsv-clientd do the rest: it downloads the data, renders the schematic, registers it with that address as its source, and opens it in your browser (needs a qsv-client release after 0.5.0):

```bash
qsv-clientd viz https://data.example.gov/dataset/housing/resource/<resource id>
```

Fetch latest then gets the resource's current data from that CKAN site, with or without qsv's `get` command. A dataset page works too when it has exactly one CSV/TSV resource. A schematic rendered from `dc:` data that `qsv get` downloaded without credentials also records where that data came from (`source` in its provenance block), so `qsv-clientd register --schematic` picks the source up without `--source-url`. A private CKAN dataset, downloaded with a CKAN token, is never recorded *(27.0.1)*.

**Posting a schematic as a CKAN resource: mind where its scripts run.** A Data Schematic is an HTML page full of JavaScript. When CKAN shows an uploaded HTML file inline, that script runs **on the CKAN site's own address**, so it can read the CKAN page around it and call CKAN's API with the viewer's session cookies (checked on CKAN 2.11.6). For writes, CKAN also wants a CSRF token, but a script on the same origin can read that from the page too, so treat it as able to act as whoever is viewing it, a logged-in admin included. CKAN 2.10 and 2.11 serve uploaded HTML inline (`Content-Disposition: inline`, `text/html`) on the site's origin. Newer CKAN sends HTML uploads as downloads unless an admin adds `text/html` to `ckan.files.inline_content_types`, and that setting applies to **every** HTML upload, from anyone who can add resources. Your own schematics are trustworthy; the setting is not selective. Before asking a CKAN admin to enable inline HTML, prefer one of these:

- **Host schematics on a separate domain** (a static bucket, a CDN, GitHub Pages, or a domain of your own such as `example-usercontent.org`) and add them to the package as a link resource and/or a Webpage view pointing there. The schematic then runs on its own origin, isolated from CKAN, and its maps work. Use a different registrable domain, not a subdomain of CKAN's: to the browser, `schematics.example.gov` and `example.gov` are the same site, so the schematic's requests to CKAN can carry the viewer's CKAN cookies, and a cookie set for all of `example.gov` reaches it too.
- **Embed them in a sandboxed Webpage view.** Stock CKAN's `webpage_view` iframe has no `sandbox` attribute, so this needs a template override with `sandbox="allow-scripts allow-popups allow-downloads"`. Do **not** add `allow-same-origin`, which would undo the isolation. The charts, the guided Tour and the Explore data viewer all work inside such a sandbox. Map panels (the schematic's point and region maps, `viz map`, `viz choropleth --map`) work there too since 29.0.0 ([#4946](https://github.com/dathere/qsv/issues/4946)). In schematics built with 28.0.0 or earlier, a MapLibre tile map stays blank in a frame without `allow-same-origin` (28.0.0 shows a note above it, [#4947](https://github.com/dathere/qsv/pull/4947)); rebuild those, or host them on a separate domain (above). **Firefox caveat:** in a sandbox without `allow-same-origin`, Firefox sends no `Referer`, so tile.openstreetmap.org answers every tile of the default `open-street-map` style with its "Access blocked" image. That affects `viz map` and `viz choropleth --map`; the points and regions still draw, and Chrome is fine. Pass `--style carto-positron` (or another `carto-*` style), which loads in sandboxed Firefox, subject to [Carto's terms](#maps-in-depth). Data Schematic maps (`viz smart`) already use Carto, so they are unaffected ([#5059](https://github.com/dathere/qsv/issues/5059)).

Either way, the schematic on CKAN stays static: live mode never activates on a hosted page. One exception for CKAN developers: a sandboxed frame has a `null` origin, like a page opened from a file, so on a CKAN served from `localhost` a sandboxed schematic can still offer the **Live data** chip. Pairing it still needs a code approved in a shell, and `qsv-clientd approve` labels it "a page opened from a file, or a sandboxed frame".

**Keeping it current.** Nothing refreshes a posted schematic when the data resource changes: re-render (`qsv get` revalidates the `dc:` copy) and replace the HTML with `resource_update`.

The schematic never sends a file path. It identifies itself with the `qsv-schematic-source` JSON block that `viz smart` embeds: a per-render uuid, a BLAKE3 fingerprint of the input, and the smart arguments, with the input and output paths removed. Without the daemon nothing changes. A schematic published on a website (CKAN, GitHub Pages...) never contacts the viewer's machine, so it can't trigger a browser's local-network permission prompt. Pass `--no-daemon-bridge` (or set `QSV_VIZ_NO_DAEMON=1`) to leave the bridge out entirely; that also skips the fingerprint, and with it a full extra read of the input. See [DATA_SCHEMATIC.md](https://github.com/dathere/qsv/blob/master/docs/DATA_SCHEMATIC.md) ("Live mode") for the format and [DAEMON.md](https://github.com/dathere/qsv-client/blob/main/docs/DAEMON.md) for the daemon's security model.

<a id="embedding"></a>
### Embedding a schematic in an iframe

A Data Schematic in an iframe talks to the page around it with `postMessage`. Each message is a plain object whose key is the message name (there's no `type` field), sent with target origin `"*"`; check `event.source` against your iframe's `contentWindow` before acting on one.

| Direction | Message | What the host does |
|---|---|---|
| schematic → host | `{qsvVizHeight: <px>}` | Set the iframe's height to it, larger or smaller. Sent on load, on resize (the data viewer opening and closing included) and when the content reflows *(28.0.0, [#4949](https://github.com/dathere/qsv/pull/4949))*. |
| schematic → host | `{qsvVizWantViewport: 1}` | Reply to `event.source` with `{qsvVizViewport: window.innerHeight}`, and send that again to each schematic on your own window resize. An auto-sized iframe has no viewport of its own, so without the answer the data viewer opens far taller than the window. |
| schematic → host | `{qsvVizReveal: "bottom"}` | The data viewer opened: if the iframe's bottom edge is below the window, scroll it into view. |
| schematic → host | `{qsvVizReveal: "top", qsvVizOffset: <px>}` | Scroll to the iframe's top plus the offset, minus 80px. |

Use `behavior: "instant"` for the reveal scrolls; a smooth scroll can be cancelled by layout work on a busy page. Frame the schematic with `scrolling="no"` and `overflow: hidden`, and add `allow="fullscreen"` if the panels' fullscreen button should work. The height is only reported from schematics rendered by qsv 28.0.0 or later, so fall back to a fixed height when none arrives. The [gallery](#gallery) is a working example: its generator, [`gen_gallery.py`](https://github.com/dathere/qsv/blob/master/examples/viz/gen_gallery.py), carries the listener.

## The Data Dictionary

`viz smart` works from statistics alone by default. A [`describegpt`](AI-and-Documentation#describegpt)
**data dictionary** layers semantics on top — what each field *means* — and it is an ordinary
**JSON Schema file you can edit by hand**. Everything in this section is hand-editable: edit,
re-run, and the Data Schematic changes with no LLM and no code.

<a name="dictionary-guided-panel-selection-experimental"></a>
### Dictionary-guided panel selection (EXPERIMENTAL)

By default `viz smart` routes each column to a panel from its **statistics** alone. Passing **`--dictionary`** layers in a [`describegpt`](AI-and-Documentation#describegpt) **data dictionary** so panels are chosen from each field's *semantic role* instead of (just) its stats: dimensions and numeric codes (`ward`, `census_tract`, `zone`) become bars, measures get box / correlation / trend panels, date & datetime columns feed the time-series (not noisy frequency bars), identifiers / PII / free-text are skipped, and lat/lon feed the map. The dictionary's field **labels become panel titles**. Columns the dictionary can't classify still fall back to the statistical heuristic.

`--dictionary <src>` takes either:

- **`infer`** — run `describegpt` on the input now and use its output. Needs a reachable LLM (set `QSV_LLM_MODEL`, and `QSV_LLM_BASE_URL` / `QSV_LLM_APIKEY` as needed). Add **`--dictionary-context <file>`** (a glossary, README, data dictionary, or PDF) to feed `describegpt` extra context — better context yields better role/label tags, hence a better dashboard.
- a **path** to an existing describegpt dictionary file (jsonschema or json) — reused as-is, no LLM call.

Dictionary generation or read failures **soft-fall back** to the stats-only dashboard, so it's safe to leave on.

```bash
# infer a data dictionary with a local LLM, then build a semantics-guided dashboard
qsv viz smart customer_spend.csv --dictionary infer -o spend_dashboard.html

# reuse an existing dictionary file (no LLM call)
qsv viz smart customer_spend.csv --dictionary customer_spend.schema.json -o spend_dashboard.html
```

<a name="hand-tuning-the-data-dictionary"></a>
### Hand-tuning the Data Dictionary

The dictionary `--dictionary` feeds `viz smart` is not a black box — it's an ordinary **JSON Schema file you can edit by hand**. Every column is a property carrying an **`x-qsv`** object, and a few of its keys decide *which chart* the column gets and *which measures headline the KPI row*. Edit them, re-run, and the dashboard changes — no LLM, no code.

**1. Get an editable schema.** Three ways to land a `<stem>.schema.json` you can edit:

```bash
# A) let viz smart infer one — it's saved beside the input as customer_spend.schema.json
qsv viz smart customer_spend.csv --dictionary infer --dict-info -o dash.html
#    re-running REUSES that file as-is (edit it to tune; delete it to re-infer)

# B) or generate it directly with describegpt
qsv describegpt customer_spend.csv --dictionary --format jsonschema -o customer_spend.schema.json

# C) from a SAS/Stata/SPSS file's own metadata — no LLM (24.0.0+)
qsv readstat survey.sav --dictionary survey.schema.json -o survey.csv
```

With C), variable labels become titles, value labels and declared missing values go under `x-qsv`, and SPSS measure becomes the `x-qsv.role` viz charts by. Named `<stem>.schema.json` after the CSV, `viz smart` finds it on its own — see [`readstat`](Conversion-and-IO#readstat).

Open the result with **`--dict-info`** to *see* how each column was classified (a "Data Dictionary" link plus a per-panel info icon), then edit the schema and re-run with `--dictionary customer_spend.schema.json`.

**2. Know the precedence.** `viz smart` picks each column's panel from the **first** signal that resolves, in this order:

> **`concept` → `role` → `content_type` → column statistics**

So to override a column, set its **most specific** signal — usually `concept`, else `role`. All three live in that column's `x-qsv`:

```json
"properties": {
  "monthly_spend": {
    "type": "number",
    "x-qsv": {
      "role": "measure",
      "concept": "measure.amount",
      "target": 175
    }
  }
}
```

#### `role` — the coarse classifier

A closed set of four values:

| `role` | Panel |
|:---|:---|
| `dimension` | frequency **bar** |
| `measure` | **box / violin / histogram** — and KPI-eligible (see below) |
| `identifier` | **skipped** |
| `timestamp` | **time-series** line |

#### `concept` — the specific classifier (wins over `role`)

A namespaced catalog token (`geo.zip_code`, `measure.amount`, …). `viz smart` routes on the **namespace** before the first `.`:

| `concept` | Routes to | Notes |
|:---|:---|:---|
| `geo.latitude` / `geo.longitude` / `geo.coordinate_pair` | **map** | lat/lon point map |
| other `geo.*` (`zip_code`, `census_tract`, `county`, `state`, …) | **bar** | forces a numeric admin code onto a bar, not a measure |
| `time.*` | **time-series** | |
| `id.*` / `pii.*` | **skipped** | |
| `org.*` / `category.*` / `nyc.*` | **bar** | |
| `measure.*` | **measure** | `measure.ratio` averages; the others sum |
| `unknown` / unrecognized | falls through to `role` | |

The exact leaf tokens per namespace are the `CONCEPT_VOCAB` list; see [describegpt](AI-and-Documentation#describegpt). A value outside it isn't an error on reuse — it just falls through to `role`.

#### `content_type` — the fallback classifier

The 49-token semantic label ([full list](AI-and-Documentation#content-types--semantic-column-labels-new-in-2010)), used only when `concept` and `role` are absent/unrecognized. It routes by bucket:

| `content_type` | Routes to |
|:---|:---|
| `category`, `state`, `country`, `currency_code`, `industry`, `job_title`, `time_zone`, … | **bar** |
| `latitude` / `longitude` | **map** |
| `date` / `datetime` / `time` / `duration` | **time-series** |
| `unknown` / empty | falls through to statistics |
| everything else (IDs, PII, addresses, technical, free-text) | **skipped** |

> [!NOTE]
> `unique_id`, `date`, and `datetime` are **reserved** — qsv stamps them from the data itself (cardinality and stats type), so setting them by hand has no effect (**24.0.0+:** Float columns are exempt from the `unique_id` stamp); describegpt only adds the optional strftime suffix (e.g. `datetime:%m/%d/%Y`).

<a name="kpi-row"></a>
#### Tuning the KPI overview row

The [KPI overview row](#viz-smart--the-auto-dashboard) is **derived from the panels**, so the three classifiers above steer it *indirectly*:

- A column becomes a **KPI tile only if** it was routed to a **measure** panel (box/violin/histogram) **and** its type is Integer/Float. So to **promote** a number to a headline KPI, give it `role: measure` (or a `measure.*` concept); to **drop** one, set `role: dimension` or `identifier`. At most **6** tiles are shown.

Two `x-qsv` keys then shape the tile itself:

- **`gauge_range: [min, max]`** — renders the tile as a **gauge** on that canonical scale (e.g. `[0, 5]` for a rating, `[0, 100]` for a percent). describegpt **auto-emits** this for measures it recognizes as canonical-scale, but keeps it only when the observed value falls inside the range (so a mis-scaled range can't draw a misleading dial). A gauged tile shows the **mean**, not the sum.
- **`target: <number>`** — adds a **"vs target" delta** (value − target) to the tile. This is a goal *you* set, so describegpt **never emits it** — hand-author it. See the [KPI overview row](#viz-smart--the-auto-dashboard) for how both render.

**Worked example** (`customer_spend.csv` — columns `plan`, `region`, `monthly_spend`, `account_age_days`):

```bash
# 1. save an editable dictionary
qsv describegpt customer_spend.csv --dictionary --format jsonschema -o customer_spend.schema.json

# 2. edit customer_spend.schema.json (each column's x-qsv object):
#    monthly_spend     -> add  "target": 175         # KPI tile gains a "vs target" delta
#    account_age_days  -> set  "role": "dimension"   # drop from the KPI row; chart it as a bar
#    a 0-100 percent   -> add  "gauge_range": [0,100] # that KPI tile becomes a gauge

# 3. rebuild — reuses the edited file as-is (no LLM); --dict-info to eyeball the result
qsv viz smart customer_spend.csv --dictionary customer_spend.schema.json --dict-info -o dash.html
```

> [!NOTE]
> Hand-edits are consumed **as-is and not re-validated** — a mistyped `concept`/`role` silently falls through to the next signal instead of erroring. Two guardrails still apply: a `measure` is downgraded to a **bar** when the column is a zero-padded code or a low-cardinality integer code, and both `--dict-info` and this tuning are **HTML-only** and **`smart`-only**.

<a name="units-and-money"></a>
### Units and money

A Data Schematic now says **"18.4 °C"** and **"$192B"** rather than a bare float and an SI "G".

- **`x-qsv.unit`** — `describegpt` proposes a per-field [UCUM](https://ucum.org/) code, and `viz` resolves it to a display symbol at the consumption side. A non-monetary numeric measure headlines its KPI tile with the unit (`18.4 °C`, `1.2B kWh`), names the symbol once in the panel subtitle, and carries it into **hover text and axis titles**.
- **`measure.money`** — money is now a first-class concept rather than the generic `measure.amount`, so a dollar column formats as currency instead of taking an SI magnitude suffix.

Two consequences worth knowing:

- **Per-unit money measures are averaged, not summed.** A "Total Unit Price" KPI tile is meaningless; `unit_price` and `shipping_cost` now headline a mean. `x-qsv.aggregation` overrides the choice.
- **An off-table unit code simply vanishes** rather than rendering. An unknown ISO currency code still shows (`XOF 1.2B` — three letters are self-describing), but `qty (furlong)` would assert a unit qsv cannot vouch for, so it is dropped. The same guardrail clears both `x-qsv.currency` and `x-qsv.unit` when it rejects a column's measure reading.

> [!NOTE]
> `viz smart`'s distribution panels deliberately carry **no axis titles** — column identity lives in the panel title and subtitle, to keep the cells compact. That is where currency and unit are rendered for those panels.

<a name="dictionary-denominator"></a>
### Denominators declared in the dictionary

`--denominator` is a **`viz choropleth`-only** flag. In `viz smart` you declare the denominator
in the dictionary instead, as an `x-qsv.denominator` object on a **region-code column** (a zip,
county, state or fips column). `viz smart` then adds a **rate panel beside** the region map's
raw-count panel.

```json
"county_fips": {
  "type": "string",
  "x-qsv": {
    "concept": "geo.county_fips",
    "denominator": { "column": "county_pop", "unit": null, "level": "geo.county" }
  }
}
```

| Key | Meaning |
|---|---|
| `column` | The column holding each region's population — or households, area, fleet size |
| `unit` | The unit those values are **in**, when they are an area: `m2` or `km2`. Without it, land area in square metres is divided raw and the map reads "per 100,000 AREALAND" at approximately zero everywhere |
| `level` | The **areal unit** the values describe, as a `geo.` concept token (e.g. `geo.state`) |

Three rules qsv enforces on read, so a hand-edit can correct the model but cannot smuggle in a
claim the data does not support:

- **The value must be constant within a region.** It describes the region, not the row. When it
  isn't, qsv notes why and charts raw counts only.
- **`level` is checked against the region column's own concept.** A denominator measured over a
  **coarser** area than the map is keyed by — county counts over state populations — is constant
  within each region and positive, so every data-derived check passes while the map is
  confidently wrong. qsv refuses the rate panel on a mismatch. The two codings of one geography
  compare equal, so a per-county denominator is fine against either a `geo.county` or a
  `geo.county_fips` region. `describegpt` emits the level itself; a hint declaring none still
  charts, and says so in the rate panel's subtitle.
- **A constant denominator is suppressed** — see [when a denominator is refused](#when-a-denominator-is-refused).

> [!TIP]
> Prefer **`--denominator-key`** when the boundary file already carries the figure.

<a name="region-map-measure"></a>
### What the region map colors

**New in [24.0.0](https://github.com/dathere/qsv/releases/tag/24.0.0)** ([#4683](https://github.com/dathere/qsv/issues/4683)). A `viz smart` map keyed by a region-code column draws up to four panels:

1. **Count** of rows per region. It is skipped when every region has exactly the same number of rows, which is typical of pre-aggregated data (one row per state × year × type). There the count map is a single flat shade, and its rate map would only redraw the denominator upside down. A note on stderr says so; `--agg count` keeps the map.
2. **Count rate** beside it, when a denominator is available (see above).
3. **Total of the additive measure** per region, e.g. "Total Payment Amount (USD) by State Code (2019–2025)". The title names the date span when the data covers several years, because the total is cumulative.
4. **That total's rate**, e.g. "… per resident", when a denominator is available.

Which measure is totalled:

- **Only a measure whose aggregation is `sum`.** That is its `x-qsv.aggregation`, or the default for its concept after qsv's intensive-measure check. A money column declared `aggregation: mean` (a pre-averaged payment) is never totalled.
- **Money and amounts come before counts** ([#4684](https://github.com/dathere/qsv/issues/4684)), then decimals before whole numbers, then the leftmost column.
- **Populations, areas and declared denominators are never totalled.** Nor is any column that repeats one value on every row of its region: such a column describes the region, not its rows, so summing it multiplies it by the row count. The map shows the region's own value instead, with a note. The flip side is that a genuinely per-row amount that happens to be identical within every region (a flat fee per region) is shown the same way rather than totalled.
- **With no additive measure**, the third panel is the per-region **median** of a tagged measure, as before.

**`--value` / `--agg` override the choice.** `--value <col>` maps that column's per-region total; add `--agg mean|min|max` for an average, minimum or maximum instead (no rate panel for those, since dividing an average by a population means nothing). Both flags need `--geojson`. `--agg` other than `count` needs `--value`, and `--value` must be numeric. If no region-code map gets built (a point-in-polygon map, or image output), qsv says the flags were not applied.

<a name="pipelines"></a>
### Declaring a pipeline — funnel or bridge

Which columns are process stages, and in which direction, is **semantics, not a statistic**.
No column-name vocabulary settles it and no statistic does either, so `viz smart` draws the
pipeline panel **only from an explicit declaration** — a dataset-level `x-qsv.relationships`
entry with `"kind": "pipeline"`. It is never guessed. (The standalone
[`qsv viz funnel`](#chart-subcommands) chart type takes its stage order from the file and needs
no dictionary.)

Two hand-editable encodings:

**Stages as COLUMNS.** `members` lists the stage columns in process order, **widest/upstream
first** — note this is the *opposite* direction from a `"kind": "ordered"` group, which ascends.

```json
{ "kind": "pipeline",
  "members": ["planned_amt", "committed_amt", "spent_amt"] }
```

**Stages as ROW VALUES.** `stage_column` names the category column, `stages` lists its values in
process order, and an optional `value_column` names the measure to sum per stage (omit it to
count rows).

```json
{ "kind": "pipeline",
  "members": ["stage", "revenue"],
  "stage_column": "stage",
  "stages": ["Impression", "Click", "Lead", "Conversion"],
  "value_column": "revenue" }
```

#### The declaration fixes the order; the numbers decide the form

A funnel's band widths are a **containment claim**, so a funnel is drawn only while the stage
totals never grow. If any stage outruns the one before it, the same declaration is drawn as a
**BRIDGE** instead: the signed difference between consecutive totals, each step labelled as the
arithmetic difference it is rather than as a flow. A funnel there would render a band wider than
the one above it — asserting the opposite of the data. The subtitle says which form was used and
why.

**Stage order is the declared order and is never re-sorted by size**, so a stage that outruns its
predecessor stays visible instead of being quietly reordered away.

Two disclosures that are easy to conflate:

- **Form** is decided by the stage **totals**.
- **Row-wise containment** — does each stage nest inside the one before it? — is *measured* and
  disclosed in the subtitle **separately**, because rows can overrun while the totals still
  shrink, or nest while the totals grow. (Column encoding only.)

Totals sum over the rows complete across **every** declared stage, so they do **not** match
`stats.sum`; the subtitle always discloses that denominator.

A declaration naming a missing column, or a stage that is an average/rate rather than a summable
amount, is **skipped with a note** rather than erroring. Costs one extra data pass over the
declared stages only.

<a name="dict-info"></a>
### The `--dict-info` drawer

When a dictionary is in play, **`--dict-info`** surfaces it in the dashboard: it adds a **"Data Dictionary"** link beneath the title that opens a human-friendly rendering of the dictionary in its own tab (embedded in the HTML — no extra file), plus an **info icon** beside each panel title (hover shows that column's description, click jumps to its entry). Descriptions are rendered as **Markdown**. HTML output only; ignored with a note when no dictionary is available or when exporting an image.

The dictionary page also carries a **download row** bundling *every sidecar the run consumed* — not just the dictionary. The JSON Schema data dictionary, the frequency table and the stats cache that drove panel selection all download straight from the page, so a dashboard you hand someone travels with the inputs it was built from and its choices stay auditable offline.

**`--dataset-pid <value>`** records a persistent identifier for the dataset — typically a DOI (`https://doi.org/10.1234/abc`) or other citable URL. When set, a clickable **"PID"** row is added to the **dataset metadata table** at the top of the `viz smart` dashboard, using the value verbatim as the link target. HTML output only.

```bash
# semantics-guided dashboard with an embedded, browsable data dictionary + a citable PID
qsv viz smart customer_spend.csv --dictionary infer --dict-info \
  --dataset-pid https://doi.org/10.1234/customer-spend -o spend_dashboard.html
```

#### What the drawer bundles

Every file is **bundled into the HTML**, so anyone you send the Data Schematic to can download
them with no access to your machine. The download row carries the dictionary itself as JSON
Schema, the **frequency counts the Data Schematic actually charted**, and every generated sidecar
this run *read* — the stats cache and its metadata, the frequency cache when it was reused, and
the bivariate stats CSV when freshly written.

A sidecar qsv **wrote but `viz` never read** — the human-readable `<stem>.stats.csv` — is
deliberately **not** offered: nothing can show it describes the same computation the Data
Schematic used. Sidecars over **4 MB** are skipped with a note. Absolute local paths are stripped
from the embedded metadata, so sharing a Data Schematic doesn't disclose your directory layout.

#### What the drawer says was left out

Omissions used to go to stderr only, so the artifact people keep and share carried no record of
them. The drawer now travels with them:

- A column `viz smart` did **not** chart carries a **"not charted"** note giving the reason it
  reported — an identifier, all-empty, high-cardinality text, a duplicate of a sibling column
  that *is* charted, or simply capped by `--max-charts` — and is dimmed in the table of contents.
  A skipped column the dictionary never described still gets an entry, so nothing disappears
  silently.
- Panels qsv **declined to draw** — a hierarchy panel whose dimensions are statistically
  independent, a refused funnel, an association panel — are listed together under
  **"Panels not drawn"**.

The drawer is **open by default** on load, dismissed with its close button or `Esc`, and its
popout button opens the same document in its own browser tab (needs a browser that allows
user-initiated pop-ups).

<a name="chart-subcommands"></a>
## Chart subcommands

Grab the sample datasets first:

```bash
curl -LO https://raw.githubusercontent.com/dathere/qsv/master/examples/viz/sales_sample.csv
curl -LO https://raw.githubusercontent.com/dathere/qsv/master/examples/viz/stock_prices.csv
curl -LO https://raw.githubusercontent.com/dathere/qsv/master/examples/viz/web_flows.csv
curl -LO https://raw.githubusercontent.com/dathere/qsv/master/examples/viz/product_ratings.csv
curl -LO https://raw.githubusercontent.com/dathere/qsv/master/examples/viz/quakes.csv
curl -LO https://raw.githubusercontent.com/dathere/qsv/master/examples/viz/country_stats.csv
curl -LO https://raw.githubusercontent.com/dathere/qsv/master/examples/viz/us_state_stats.csv
curl -LO https://raw.githubusercontent.com/dathere/qsv/master/examples/viz/western_states.csv
curl -LO https://raw.githubusercontent.com/dathere/qsv/master/examples/viz/western_states.geojson
curl -LO https://raw.githubusercontent.com/dathere/qsv/master/examples/viz/world_events_dated.csv
```

```bash
# bar — revenue by region (aggregated)
qsv viz bar sales_sample.csv --x region --y revenue --agg sum -o bar.html

# line — closing price over time
qsv viz line stock_prices.csv --x date --y close -o line.html

# scatter — units sold vs revenue
qsv viz scatter sales_sample.csv --x units_sold --y revenue -o scatter.html

# scatter3d — three numeric columns in 3D, colored by a fourth
qsv viz scatter3d sales_sample.csv --x units_sold --y revenue --z shipping_cost --color profit_margin_pct -o scatter3d.html

# contour — 2D density of two numeric columns (binned)
qsv viz contour sales_sample.csv --x units_sold --y revenue --bins 20 -o contour.html

# histogram — distribution of unit price
qsv viz histogram sales_sample.csv --x unit_price -o histogram.html

# box — spread of revenue
qsv viz box sales_sample.csv --y revenue -o box.html

# violin — distribution shape of revenue per region (box + KDE silhouette)
qsv viz violin sales_sample.csv --y revenue --x region -o violin.html

# pie (donut) — revenue share by product category
qsv viz pie sales_sample.csv --x product_category --y revenue --donut -o pie.html

# treemap — nested part-to-whole as sized tiles (--cols are the levels, outer first), sized by a --value sum
qsv viz treemap sales_sample.csv --cols region,product_category --value revenue --agg sum -o treemap.html

# sunburst — deeper hierarchy as concentric rings; sized by row count when --value is omitted
qsv viz sunburst sales_sample.csv --cols region,product_category,payment_method -o sunburst.html

# icicle — same hierarchy as level-aligned stacked bars (good for deep, wide trees)
qsv viz icicle sales_sample.csv --cols region,product_category,payment_method -o icicle.html

# heatmap (correlation) — Pearson matrix over all numeric columns
qsv viz heatmap sales_sample.csv -o heatmap_corr.html

# splom — scatter-plot matrix: every pairwise scatter of --cols in an N x N grid with shared axes
qsv viz splom sales_sample.csv --cols units_sold,revenue,discount_pct,profit_margin_pct -o splom.html

# parcats — parallel-categories flow; each ribbon is a category combination, sized by row count
qsv viz parcats sales_sample.csv --cols region,product_category,payment_method -o parcats.html

# parcoords — parallel coordinates; one line per row across the numeric --cols, colored by --color
qsv viz parcoords sales_sample.csv --cols units_sold,revenue,discount_pct,profit_margin_pct --color revenue -o parcoords.html

# heatmap (pivot) — region x category grid of revenue (give --x, --y AND --z)
# both axes are category axes: numeric labels ascending first, then other labels in first-seen
# order (27.0.1); pre-sort the CSV to put date labels in chronological order
qsv viz heatmap sales_sample.csv --x region --y product_category --z revenue -o heatmap_pivot.html

# candlestick / ohlc — OHLC price action
qsv viz candlestick stock_prices.csv --x date --ohlc-open open --high high --low low --close close -o candlestick.html
qsv viz ohlc        stock_prices.csv --x date --ohlc-open open --high high --low low --close close -o ohlc.html

# sankey — session funnel (duplicate source→target pairs are aggregated)
qsv viz sankey web_flows.csv --source source --target target --value sessions -o sankey.html

# funnel — stage-by-stage drop-off (--x = stage column, optional --y = value to sum)
qsv viz funnel pipeline.csv --x stage --y amount -o funnel.html

# funnel --area — the same stages as a funnel area, each section sized by its share of the total
qsv viz funnel pipeline.csv --x stage --y amount --area -o funnelarea.html

# radar — multi-axis brand comparison (one polygon per --series value, per-axis mean)
qsv viz radar product_ratings.csv --cols battery,camera,performance,display,value,design --series brand -o radar.html

# barpolar — wind rose: observations per compass direction, stacked by speed band
qsv viz barpolar wind_obs.csv --x direction --series speed_band -o barpolar.html

# ternary — soil texture triangle: sand/silt/clay shares per sample, one color per texture class
qsv viz ternary soil_samples.csv --cols sand_pct,silt_pct,clay_pct --series texture -o ternary.html

# map — point map on token-free OpenStreetMap tiles; color by magnitude, size by depth
qsv viz map quakes.csv --lat lat --lon lon --color magnitude --size depth_km -o map.html

# map (density) — DensityMap heatmap of the same points, on a light Carto basemap
qsv viz map quakes.csv --lat lat --lon lon --density --style carto-positron -o map_density.html

# geo — offline projection map (no tiles/token); color by magnitude
qsv viz geo quakes.csv --lat lat --lon lon --color magnitude --projection natural-earth -o geo.html

# choropleth — fill countries by GDP, matched by ISO-3 code (token-free projection basemap)
qsv viz choropleth country_stats.csv --locations iso3 --value gdp_usd_tn --color-scale viridis -o choropleth.html

# choropleth (US states) — built-in state geometry on the albers-usa projection, no GeoJSON needed
qsv viz choropleth us_state_stats.csv --locations state --value renewable_electricity_pct \
    --location-mode usa-states -o choropleth_states.html

# choropleth (--map) — filled custom regions on a MapLibre tile basemap, matched by --feature-id-key
qsv viz choropleth western_states.csv --locations state --value wind_capacity_gw \
    --geojson western_states.geojson --feature-id-key id --map --style carto-positron \
    -o choropleth_map.html
```

`--color` and `--size` are numeric encodings in `viz map` and `viz geo`. To color points by a category (e.g. `Borough`), use `--series`. Since 28.0.0, a non-numeric `--color`/`--size` column gets an error naming it, instead of dropping every row and blaming `--lat`/`--lon` ([#4959](https://github.com/dathere/qsv/pull/4959)).

> [!NOTE]
> `--ohlc-open` is spelled out (not `--open`) because `--open` already means "open the result in a browser".

<a name="animation"></a>
### Animation, range & annotation

| Option | What it does |
|---|---|
| `--slider <col>` | Animates the chart over a column — each distinct value becomes a frame, with Play/Pause and a scrub slider (Gapminder-style). Works on `bar`/`line`/`scatter` and `geo`, and can be split into animated traces with `--series`. Axis ranges are pinned across frames so nothing jumps. |
| `--slider-speed <ms>` | Milliseconds each frame is shown while playing (default `800`). |
| `--slider-cumulative` | Frame N includes every row at or below the Nth `--slider` value, so the animation *builds up* instead of replacing each step. |
| `--rangeslider` | Adds a draggable navigator strip under the x-axis for panning/zooming. Best on an ordered x-axis; applies to the cartesian charts. Off by default. |
| `--y-range <min:max>` | Pins the y-axis to an explicit range instead of auto-fitting. |
| `--annotation <s>` | A caption note drawn at the bottom of the plot — handy for noting a clipped outlier. Cartesian charts only. |

```bash
# animate revenue by category over the satisfaction rating
qsv viz bar sales_sample.csv --x product_category --y revenue --agg sum \
    --slider satisfaction -o bar_animated.html

# an animated point map — use `geo`, not `map` (a MapLibre basemap can't animate)
qsv viz geo world_events_dated.csv --lat lat --lon lon --slider event_date \
    --slider-cumulative --series place -o geo_animated.html
```

> [!NOTE]
> `--slider` is **not** supported for `viz map` — the MapLibre basemap can't animate. Use `viz geo` for an animated point map.

On `viz smart`, `--slider` instead means "should the dashboard get *one* animated panel?" — `auto` (the default) adds one only on a strong signal, `on` lowers the bar, `off` never does. See [animated panels](#judicious-animated-panels) below.

#### Sankey node order — `--sankey-value-order`

By default a sankey's nodes use plotly's crossing-minimizing **"snap"** order, which packs the
diagram most compactly. **`--sankey-value-order`** opts into a **flow-ranked** initial ordering
instead (largest total flow at the top of each column).

Either way the rendered chart carries an on-screen **"node order"** button to flip between the
two layouts, and link ribbons are always coloured by their source node.

This flag applies to **both** the standalone `viz sankey` chart **and** the `viz smart` Data
Schematic's flow panel.

<a name="hierarchy-charts"></a>
### Hierarchy charts in depth

`viz treemap`, `viz sunburst`, and `viz icicle` all render a **part-to-whole hierarchy** from the `--cols` you list — each column is one nesting level, outermost first (e.g. `--cols region,product_category` nests categories inside regions). They differ only in shape, so pick by what you want to read:

- **`viz treemap`** draws nested **rectangles** where **area encodes size** — best when you want to *compare magnitudes* across the hierarchy.
- **`viz sunburst`** draws **concentric rings** that emphasize **parent-child structure** — best for *deeper* hierarchies (3+ levels) where ring lineage reads more clearly than nested boxes. In-sector labels orient **radially** (along each ring's spoke), so even a crowded deep-path ring stays legible rather than clipping tangential text.
- **`viz icicle`** draws **stacked bars per level**, all levels **aligned** on a common axis — best for **deep, wide** hierarchies where treemap tiles get too small and sunburst rings get too thin; the level alignment makes it easy to compare siblings across branches.

Sizing:

- By default each leaf is sized by its **row count** (how many rows fall under that path).
- Add **`--value <numeric>`** to size by a measure instead, and **`--agg sum|count`** to choose how repeated paths roll up (`sum` is the default when `--value` is given). Unlike `viz bar`, these charts accept **only the additive aggregations** `sum` and `count` — `mean`/`min`/`max` would break the part-to-whole invariant (a parent must equal the sum of its children) and are rejected.

In `viz smart`, the same hierarchy appears as an auto-built panel governed by the association screen described above; the standalone subcommands have no such screen — they always build the chart you ask for.

```bash
# treemap — revenue by region then product category, summed
qsv viz treemap sales_sample.csv --cols region,product_category --value revenue --agg sum -o treemap.html

# sunburst — a deeper 3-level hierarchy, sized by row count (no --value)
qsv viz sunburst sales_sample.csv --cols region,product_category,payment_method -o sunburst.html

# icicle — level-aligned stacked bars for the same hierarchy
qsv viz icicle sales_sample.csv --cols region,product_category,payment_method -o icicle.html
```

<a name="maps"></a>
## Maps & geography

<a name="maps-in-depth"></a>
### Maps in depth

`viz map` plots `--lat`/`--lon` coordinates on a tile basemap and **auto-centers/zooms** to the data's bounding box (with antimeridian wrap, so clusters straddling the 180° line frame correctly).

- **Encodings** (point maps): `--color <numeric>` for a continuous Viridis colorscale + colorbar, `--size <numeric>` for bubble sizes, or `--series <category>` for one trace per group. `--text <col>` adds per-point hover labels.
- **`--density`** switches to a `DensityMap` (MapLibre) heatmap, weighted by `--color`/`--size` (or uniform).
- **`--style`** picks the basemap. All styles are **MapLibre** and need no account or access token today. The `carto-*` styles (also used by `viz smart`'s maps) come from Carto, whose [basemap terms](https://carto.com/legal/basemap-terms/) apply: they tie the free service to a Carto-issued API key, and Carto may watermark, rate-limit or require a key for keyless requests in future. An opt-in key is proposed in [#5059](https://github.com/dathere/qsv/issues/5059)). Choices: the default `open-street-map`; `carto-positron`, `carto-darkmatter`, `carto-voyager` (each with a `-nolabels` variant); `white-bg`; `basic`; `streets`; `outdoors`; `light`; `dark`; `satellite`; and `satellite-streets`. (The old Stamen basemaps have no MapLibre equivalent and were dropped.)

**`viz geo`** is the tile-free alternative: it draws the same `--lat`/`--lon` points (and the same `--color`/`--size`/`--series`/`--text` encodings) on a `ScatterGeo` **projection** basemap — coastlines, land, and country borders rendered locally, so it works **fully offline with no tiles and no token**. Choose the projection with `--projection` (`natural-earth` default, plus `mercator`, `orthographic`, `equirectangular`, `albers-usa`, `robinson`, `winkel-tripel`, `mollweide`, `hammer`, `azimuthal-equal-area`). It's the better fit for continental/global data, which is exactly when `viz smart` auto-picks it over the tile map. There's no `--density` mode for `geo`.

> [!TIP]
> Pair these with [`geocode`](Geospatial) — turn city names or addresses into the `lat`/`lon` columns `viz map` and `viz geo` plot.

<a name="choropleths"></a>
### Choropleths in depth

Where `viz map`/`viz geo` plot **points**, `viz choropleth` **fills whole regions** — countries, US states, or your own polygons — coloring each by a value (`--value`/`--agg`, or row counts when omitted). How a row finds its region is set by `--location-mode`:

- **`iso3`** (the default without `--geojson`) — `--locations` holds an ISO-3166-1 alpha-3 country code.
- **`usa-states`** — 2-letter US state codes, drawn on built-in state geometry (`albers-usa`); no GeoJSON needed.
- **`country-names`** — full country names.
- **`geojson-id`** — match a feature id in a custom **`--geojson`** (point the matcher at it with **`--feature-id-key`**, e.g. `id` or `properties.fips`). This is the default whenever a `--geojson` is given without `--geocode`. *(27.0.1: before this, an omitted `--location-mode` stayed `iso3` beside a `--geojson`, and the map drew no regions. Pass `--location-mode geojson-id` on 26.0.0 and earlier.)*

By default the fill is drawn on a **token-free projection basemap** (no tiles, no token); add **`--map`** to render a custom `--geojson` on a token-free **MapLibre tile** basemap instead (reuses `--style`). Recolor with `--color-scale` (`viridis` default, plus `cividis`, `blues`, `reds`, `rdbu`, …).

Two ways to get region codes without a code column of your own:

- **`--geocode`** (needs the [`geocode`](Geospatial) feature) — reverse-geocode the `--lat`/`--lon` points into ISO-3 or US-state codes, or forward-geocode a place-name column, then count/aggregate per region.
- **Point-in-polygon binning** — give a custom `--geojson` (with `--feature-id-key`) **and** `--lat`/`--lon` but *no* `--geocode`: each point is binned into the polygon that contains it (exact, no geocoding). Points landing outside every region snap to the nearest within **`--snap-max-dist`** or are dropped with **`--no-snap`**; a stderr note and the map's caption report coverage either way. The snap cap is **auto-derived**, not a fixed 10 km — see [point-in-polygon binning](#point-in-polygon).

```bash
# fill countries by GDP, matched by ISO-3 code
qsv viz choropleth country_stats.csv --locations iso3 --value gdp_usd_tn -o choropleth.html

# US-state fill from built-in geometry — no GeoJSON
qsv viz choropleth us_state_stats.csv --locations state --location-mode usa-states \
    --value renewable_electricity_pct -o choropleth_states.html

# custom GeoJSON regions on a MapLibre tile basemap, matched by --feature-id-key
qsv viz choropleth western_states.csv --locations state --value wind_capacity_gw \
    --geojson western_states.geojson --feature-id-key id --map -o choropleth_map.html

# point-in-polygon: bin lat/lon points into custom regions by count (no geocoding)
qsv viz choropleth quakes.csv --lat lat --lon lon \
    --geojson prefectures.geojson --feature-id-key properties.id -o by_pref.html
```

The same choropleth shows up automatically in `viz smart` whenever lat/lon columns are present — see [the smart auto-dashboard](#viz-smart--the-auto-dashboard) above.

<a name="census-boundaries"></a>
### US boundaries with no GeoJSON: `--geojson auto`

> New to Census geography (GEOIDs, ZCTAs, vintages)? Start with [US Census Integration](US-Census-Integration) — a primer, worked examples and best practices.

`viz choropleth --geojson auto` (or `census`) resolves US boundaries from the **Census TIGERweb** REST service, scoped to the states your data names, and sets `--feature-id-key` to `properties.GEOID` for you. **You supply nothing but the CSV.**

**25.0.0:** an explicit `--feature-id-key` overrides the key auto picks, consistently on every path ([#4735](https://github.com/dathere/qsv/issues/4735)). The coverage check scores the column under the key the map will render with, and far-away regions are left out of the frame under that key too. Two cases differ:
- **County names and city/place names** resolve to Census GEOIDs, so they refuse a key that doesn't carry them. `properties.GEOID` and the top-level `id` (which mirrors it) work; `properties.NAME` is refused rather than drawing a map that silently drops every row.
- **`viz smart`** tries the next region column when one column's boundaries lack the key (e.g. `properties.STUSAB` on counties), instead of failing.

Usually the simplest choice is to omit `--feature-id-key` with `--geojson auto`.

County FIPS and ZIP codes are both 5 digits, so qsv **probes** the candidate layers and picks whichever your codes actually resolve against, reporting them when it can't tell. Force one when you know:

| Selector | Layer |
|---|---|
| `census:county` | Counties |
| `census:zcta` | ZIP Code Tabulation Areas |
| `census:tract` | Census tracts |
| `census:place` | Places — **incorporated places *and* Census Designated Places** |
| `census:state` | States, DC, Puerto Rico and the island areas (AS, GU, MP, VI), from USPS codes (`PA`), state FIPS (`42`) or full state names (`Pennsylvania`, `U.S. Virgin Islands`; exact, any case). The map keys on `properties.STUSAB` or `properties.GEOID` to match the column; names are joined to that key, so the hover keeps the Census name. A column of bare county names that are also state names (`Washington`) needs `--region-state` to be read as counties. **New in 24.0.0.** |

Each accepts an `@<year>` suffix to pin a vintage (e.g. `census:county@2021`). Vintages matter more than they look: `Litchfield County` exists in ACS2021 and `Northwest Hills Planning Region` in ACS2023, with no shared GEOID, so names and polygons are always fetched from the *same* vintage.

> [!NOTE]
> **`census:place` covers the full place universe as of 23.0.1.** A Census "place" is an incorporated place **or** a CDP — the unincorporated communities Census delineates for tabulation — but the layer previously matched incorporated places only, so every CDP row silently went missing. If a CDP-heavy `--locations` column now fails to resolve, that is deliberate: when too few values match a layer, qsv **refuses** rather than drawing a partial map.

#### Region *names*, not just codes

A `--locations` column of county **names** ("Allegheny County") drives `--geojson auto` with nothing else supplied: the distinct names are resolved against the **Census's own name table for the vintage in play**, and the boundaries those GEOIDs name are fetched.

> [!WARNING]
> **422 county names are shared across states** — Washington County exists in 30 of them, and shared names cover roughly half of all counties. A bare national county-name column is therefore **refused, not guessed**. Disambiguate with **`--region-state`**, which accepts a USPS code (`PA`), a 2-digit state FIPS (`42`), or the full state name (`Pennsylvania`). In `viz smart` the state column is taken from the data dictionary instead. A county **FIPS** column needs none of this — it is unambiguous already.

**City / place names** take the other path: `--geojson auto --geocode` forward-geocodes them to their containing US county FIPS (Geonames states the county directly, so this is a lookup, not an approximation) and fetches those counties. `--geocode-country` and `--geocode-admin1` disambiguate same-named places; the country defaults to `us`.

> [!IMPORTANT]
> **Do not reach for `--geocode` on a column of COUNTY names.** It searches *city* names, so it returns silent wrong answers that all look valid — `Litchfield County` resolves to Maricopa County AZ, `Nome Census Area` to Niksar, Turkey. Every result is a real county, so a coverage check reads 100%. qsv now pre-empts this before any lookup, but the distinction is worth knowing: **county names → the Census name table (no `--geocode`); city names → `--geocode`.**

<a name="check-geojson-key"></a>
### `--check-geojson-key` — find the key that actually binds

`--feature-id-key` defaults to `id`, which is usually wrong for a real boundary file — and picking the wrong one renders a choropleth that **shades nothing while exiting 0**.

```bash
qsv viz choropleth data.csv --locations fips --geojson counties.geojson --check-geojson-key
```

Instead of rendering, this scores **every** candidate path — the feature `id`, every scalar leaf under `properties`, and every top-level foreign member — against the distinct values of your locations column, and prints them ranked by overlap. It uses the **same matcher the render path uses**, so a path reported here as a full match will bind at render time.

Requires `--geojson` and `--locations`, with a concrete source for the former (path, URL or shortcut). Every automatic Census spec (`auto`, `census`, `census:<layer>`, and their `@<year>` forms) is **refused** — automatic resolution picks the key itself, so there is nothing to diagnose.

<a name="point-in-polygon"></a>
### Point-in-polygon binning: snapping and coverage

Give a custom `--geojson` (with `--feature-id-key`) **and** `--lat`/`--lon` but *no* `--geocode`,
and each row's point is binned into the polygon that contains it — **exact, no geocoding** —
coloured by `--value`/`--agg` or by row count. This works in both the `viz choropleth` command
and the `viz smart` GeoJSON choropleth panel.

Points that fall outside every region are the interesting case:

- **By default they snap** to the nearest region, if one is within the snap-distance cap.
- **`--no-snap`** disables snapping entirely — every outside point is dropped.
- **`--snap-max-dist <km>`** sets the cap explicitly. It cannot be combined with `--no-snap`.
  Pass a large value for effectively unbounded snapping.

> [!IMPORTANT]
> **The default cap is auto-derived, not a fixed 10 km.** When `--snap-max-dist` is omitted, the
> cap comes from the GeoJSON's **median region size** (10% of the median bbox diagonal) and the
> **lat/lon coordinate precision** — coarse, few-decimal coordinates raise the cap to cover their
> quantization error — then clamped to **0.1–100 km**. A fixed 10 km is used *only* when neither
> signal is available. Distance is an equirectangular km approximation.

Coverage is reported either way: a note on stderr, a note beneath the map (or in the smart
panel's title) counting snapped and dropped points, and a per-region hover tally of the points
each snapping region absorbed from outside. The notes also state **which cap was applied and how
it was derived**.

In `viz smart`, a `--geojson` also overlays the region boundaries on the map panel, labelling
each with its `--feature-name-key` value (falling back to its id) — as on-map text on the
projection/static map, or as a centroid hover marker on the interactive tile map, which culls
on-map text. Labels are omitted above **60 regions**.

<a name="rate-maps"></a>
### Rate maps: dividing by a denominator

> For `--denominator census` — what it fetches, the API key, and pinning ACS vintages — see also [US Census Integration](US-Census-Integration).

A choropleth colored by **row counts is largely a population map** — the region with the most people tallies the most rows, so the map ranks regions by size rather than by intensity. Boston 311 picks out Dorchester; Allegheny dog licenses pick out ZIP 15237. A choropleth colored by a **rate** is a finding.

Three ways to say what to divide by:

| Flag | Denominator source |
|---|---|
| `--denominator-key <path>` | A property on the GeoJSON itself, e.g. `properties.POP2020` — same addressing as `--feature-id-key` |
| `--denominator <column>` | A column in your CSV. Must be **constant within a region** (it describes the region, not the row) |
| `--denominator census` | US population fetched from the **Census Data API** — a per-capita rate from nothing but the CSV |

In `viz choropleth` the map itself becomes the rate; in `viz smart` a rate panel is added **beside** the count panel. Regions whose denominator is missing or non-positive are excluded from the rate and reported. The per-region scale (per 1,000 / 10,000 / 100,000 / 1,000,000 / 1,000,000,000) is chosen automatically.

```bash
# rate straight off the boundary file's own population property
qsv viz choropleth complaints.csv --locations fips --geojson auto \
    --denominator-key properties.POP2020 -o rate.html

# per-capita with nothing supplied but the CSV
qsv viz choropleth complaints.csv --locations fips --geojson auto \
    --denominator census -o per_capita.html
```

The gallery's [`wpa_211_requests`](https://dathere.github.io/qsv/gallery.html) figure is the real-data counterpart to its synthetic rate maps: **279,464 Western Pennsylvania 2-1-1 helpline requests** across 25 counties, with nothing in the CSV but the requests — `--geojson auto` fetches the boundaries and canonicalizes the county *names*, and `--denominator census@2024` fetches the population. Here per-capita does **not** invert the map: Allegheny leads both panels, but the middle reshuffles (Venango climbs 11th→3rd). It also shows the caveat of any rate: a helpline's rate map measures service reach as much as need. See [`examples/viz/README.md`](https://github.com/dathere/qsv/blob/master/examples/viz/README.md) for the exact command.

> [!NOTE]
> **`census` is a RESERVED value for `--denominator`** — a column of that name cannot be used. It is scoped to **state and county**, the two geographies whose ACS coverage is complete and uncaveated; tracts and ZCTAs are deferred rather than shipped with caveats.

**A column `--denominator` is `viz choropleth` only** (`--denominator census`, being a source rather than a column, works on `viz smart` too — pin the ACS vintage with `census@<year>`, e.g. `census@2019`), and only with a `--locations` region column (not with `--geocode` or lat/lon binning). It is valid with the default count aggregation and with `--agg sum`; the other aggregations are already intensive, so a denominator is rejected. In `viz smart`, declare the column in the **data dictionary** instead, via `x-qsv.denominator` — see [Dictionary-guided panel selection](#dictionary-guided-panel-selection-experimental).

#### Units: `--denominator-unit`

Real published boundary files reliably carry exactly one denominator — **land area, in square metres**. Divided raw, the rate lands around 1e-9 and reads as "per 100,000 AREALAND" at approximately zero everywhere.

`--denominator-unit` names the unit the values are **in**, so qsv can convert and label them: one of `m2`, `km2` (also spelled `m²`, `km²`, `sqm`, `sqkm`). Values in `m2` are converted so the map reads **"per km²"**.

> [!IMPORTANT]
> A unit is **never inferred from a field name** — declare it or qsv divides raw. (Boundaries fetched by `--geojson auto` declare their own units and need no flag.) This is deliberate: a wrong unit silently **multiplies every value**, so qsv refuses to guess. Contrast the annotations that only *label* a correct number, which qsv is happy to accept on proposal and verify.

#### When a denominator is refused

qsv would rather draw no rate panel than a misleading one. Two refusals worth knowing:

- **A constant denominator.** If the hint resolves to ONE distinct value across the matched regions, dividing rescales every region by the same constant — identical ranks, identical relative shading, a rate panel that is only the count panel with different axis labels. Suppressed, and the suppression is **threshold-free**: it fires on `D == 1` distinct values, not on a ratio.
- **A geography mismatch.** A county extract that joined in **state** populations would otherwise chart county counts over state totals. `describegpt` declares the geography a denominator describes (`x-qsv.denominator.level`) and `viz` checks it against the region key, rejecting a mismatch rather than charting a rescaled count.

In both cases, on a genuine conflict the KPI tile is **omitted** — it does not silently fall back to the raw total.

## Theming

`--theme` applies a built-in [Plotly theme](https://plotly.com/python/templates/) — background, fonts, and axis styling — to **any** chart type, including `viz smart`. Choose from `default`, `plotly_white`, `plotly_dark`, `seaborn`, `seaborn_whitegrid`, `seaborn_dark`, `matplotlib`, and `plotnine` (case-insensitive; hyphens accepted). When omitted, qsv's built-in look is used.

```bash
qsv viz smart sales_sample.csv --theme plotly_dark -o dashboard_dark.html
qsv viz bar sales_sample.csv --x region --y revenue --agg sum --theme seaborn -o bar.html
```

> Don't confuse `--theme` (the chart's visual style, all chart types) with `--style` (the map **basemap**, `viz map` only).

## Static image export

Any chart can be written as a static image instead of HTML — just change the extension. This needs a `viz_static` build (the prebuilt full binaries qualify) plus a local Chrome/Chromium and a matching `chromedriver` — see [Driver setup](#driver-setup) below. The only tile-based renders can't be exported (they need live network tiles): the `viz map` tile basemap and a `viz choropleth --map` MapLibre choropleth — the projection-basemap `viz geo` and default `viz choropleth` export fine.

`viz smart` dashboards export in full — **all eligible panels** (beyond 8, laid out with domain-positioned axes), including the offline `ScatterGeo` map fit to the data extent. Only the **MapLibre tile map** (it needs network tiles) and **3D scatter** panels stay HTML-only.

```bash
qsv viz scatter sales_sample.csv --x units_sold --y revenue -o scatter.png
qsv viz smart   sales_sample.csv -o overview.svg --width 1400 --height 900
```

<a name="driver-setup"></a>
### Driver setup

Static export renders in a **headless Chrome/Chromium** that Plotly drives through
**`chromedriver`**. **Firefox is not supported** — `viz_static` compiles against
`plotly_static/chromedriver`, and the chromedriver/geckodriver features are mutually exclusive
upstream, so pointing at a `geckodriver` cannot work no matter how it is configured.

**As of 24.0.0**, qsv finds the driver for you, in this order (on 23.0.1 and
earlier you had to set `WEBDRIVER_PATH` yourself — see the note at the end of this section):

1. `WEBDRIVER_PATH`, if set **and** it points at an executable file
2. `$WEBDRIVER_INSTALL_PATH/chromedriver`
3. `~/.local/bin/chromedriver` (where a source build's auto-download lands)
4. anything named `chromedriver` on your `PATH`
5. `/opt/homebrew/bin`, `/usr/local/bin`, `/usr/bin` (Unix only — on Windows the search stops at `PATH`)

Two environment variables override that, and are read by `plotly_static` directly rather than by
qsv (so they are **not** `QSV_*` and will not show up in `qsv --envlist`):

| Variable | Description |
| --- | --- |
| `WEBDRIVER_PATH` | full path to the `chromedriver` executable to use |
| `BROWSER_PATH` | full path to a Chrome/Chromium binary, when it isn't the system default |

> ⚠️ **The chromedriver MAJOR version must match your installed Chrome.** A mismatch fails late
> and opaquely, with `Failed to extract static image from browser session`. Get a matched pair
> from [Chrome for Testing](https://googlechromelabs.github.io/chrome-for-testing/). On macOS,
> `brew install --cask chromedriver` is **disabled** (it does not pass the Gatekeeper check), so
> download it from Chrome for Testing instead.

> 💡 In qsv 23.0.1 and earlier, **prebuilt** binaries carried an absolute `chromedriver` path baked in at
> build time, pointing into the *build machine's* home directory — so static export failed out of
> the box and `WEBDRIVER_PATH` had to be set by hand. The probe order above replaces that
> ([#4620](https://github.com/dathere/qsv/issues/4620)).

<a name="output-and-file-size"></a>
## Output, offline use & file size

A `viz` chart is a **self-contained HTML file**: the plotly.js runtime is embedded, so the chart
works with no network. Two caveats and two escape hatches:

- **Map basemaps still fetch tiles at view time.** `viz map` and `viz choropleth --map` render
  MapLibre tile basemaps, which need the network *when the page is opened* (the `white-bg` style
  is the exception). The projection basemaps — `viz geo` and the default `viz choropleth` — are
  drawn locally and are genuinely offline.
- **Titles and labels are plain text.** LaTeX (e.g. `$\alpha$`) is not typeset.

| Want | Set | Effect |
|---|---|---|
| A smaller file for the web | [`QSV_VIZ_CDN`](Environment-Variables) | Loads plotly.js from its CDN (pinned to the embedded version) instead of inlining it — about **1.9 MB** smaller, but the page needs network access **to be viewed** |
| An older browser, a strict-CSP embed, or greppable HTML | [`QSV_VIZ_NO_COMPRESS`](Environment-Variables) | Emits plain-text HTML instead of the default gzip+base64 payloads. Larger, but universally readable |

By default the embedded plotly.js is **gzip-compressed** (~1.9 MB vs ~4.8 MB) and inflated in the
browser. That needs `DecompressionStream` support — **Chrome/Edge 80+, Firefox 113+, Safari
16.4+**. `QSV_VIZ_NO_COMPRESS` is the fallback for anything older.

The other lever on file size is how much *data* is embedded: see
[Data size & downsampling](#downsampling) and
[`--preview-threshold`](#data-viewer) for the data-viewer drawer.

### Progress reporting

`viz` shows a spinner with per-phase status on **stderr** (loading statistics, inferring the data
dictionary, computing correlations, rendering, …). It auto-hides when stderr is not a terminal —
piped or redirected — and can be turned off by setting
[`QSV_PROGRESSBAR`](Environment-Variables) to a falsy value (`0`/`false`/`off`).

<a name="recent-viz-changes-2400"></a>
## Recent `viz` changes (24.0.0)

**New in [24.0.0](https://github.com/dathere/qsv/releases/tag/24.0.0):**

- **Bare-year time axes** ([#4685](https://github.com/dathere/qsv/issues/4685)). A dictionary-tagged column of 4-digit years such as a program or fiscal year now drives the time-series panel as a yearly axis, where before it drew nothing unless the years were rewritten as `2019-01-01`. On stderr it is listed as `Program_Year (time axis)` rather than as a bare "skipped", and a timestamp column that can't be the axis says why.
- **Year labels no longer drop out of mid-width time axes** ([#4686](https://github.com/dathere/qsv/issues/4686)). The label-thinning script now measures label widths and uses an even stride, so all seven years of a 2019–2025 series show from about 400 px (about 600 px before).
- **`--geojson census:state`: automatic state boundaries** ([#4681](https://github.com/dathere/qsv/issues/4681)). `auto` resolves columns of USPS codes, state FIPS or full state names ([#4694](https://github.com/dathere/qsv/issues/4694)) against the Census States layer, so `viz smart --geojson auto --denominator census` now works on state-level data. In `viz smart`, a state column is tried only after every county, ZIP, tract, place and city column has failed, so datasets that carry a state column for disambiguation keep their county maps.
- **`--denominator census` excludes and reports what it can't cover** ([#4680](https://github.com/dathere/qsv/issues/4680)). Territory and military codes (AS, GU, MP, VI, AA/AE/AP, FM/MH/PW), and counties in states the ACS doesn't cover, used to abort the run. They are now left out of the rate and listed on stderr.
- **Region maps total the additive measure, not just count rows** ([#4683](https://github.com/dathere/qsv/issues/4683), [#4684](https://github.com/dathere/qsv/issues/4684)). The measure panel of a `viz smart` region-code map now shows each region's **total** of the dictionary's additive measure (e.g. payment dollars by state), with its own rate panel when a denominator is available. The per-region median is now only the fallback. Money ranks ahead of counts, and pre-aggregated data no longer gets a flat count map. See [What the region map colors](#region-map-measure).
- **Seasonality rings: cycles are detected, not assumed** ([#4672](https://github.com/dathere/qsv/pull/4672)). Hour of day, day of week and month of year are each scored, and every cycle that passes gets its own polar ring, side by side in one panel, strongest first. A dataset with no real cycle gets no panel.
  - Rings plot each slot relative to its local average (`1.84× average`) instead of raw counts.
  - A cycle is drawn only if it repeats consistently, is large enough to see, and passes a significance test at the 1% level. Counts are first compared with a moving average one cycle wide, which removes trend and uneven date coverage, and monthly counts are adjusted for month length.
  - Each cycle needs at least three repetitions in the data: 3 days, 3 weeks or 3 years.
  - Date-only values in a datetime column, and 00:00:00 stamps that act as a "time unknown" default, are kept out of the hour ring. Real midnight rows in data recorded on the hour are kept.
  - The [gallery](#gallery) already shows it: the Pittsburgh 311 and Allegheny dog-licence dashboards have all three rings.
- **Skew cues use moment skewness (G1), not Pearson's second coefficient.** `3(mean−median)/stddev` saturates on heavy tails, where money columns with a mean 41× their median scored under the cut. On discrete counts it can also get the direction wrong. G1 drives the box/histogram skew hint, the box log-axis fallback and `--max-charts` ranking, with the cut at 0.5. Plain `viz smart` computes G1 in its own pass, and `--smarter` reads `moarstats`' new `moment_skewness`, so both classify identically. Pearson remains the fallback.
- **Panel-title hints fit the chart width** instead of stopping at two. Hints that don't fit end the title in `…` and are listed on hover. They are ordered with what the chart can't show first: nulls, zeros, outlier pull on the mean, outlier share, then skew and Gini. Static exports keep what fits their cell.
- **Lorenz panels (`--smarter`) show the Hoover index** next to Gini, drawn as a dashed segment at the largest gap below the equality line. It equals `moarstats`' `hoover_index`.
- **Plain `viz smart` computes the bimodality coefficient from exact moments**, the same way `moarstats --advanced` does, so a column charts identically with or without `--smarter`.
- **Near-unique Float measures are no longer treated as IDs** ([#4653](https://github.com/dathere/qsv/issues/4653)). Full-precision prices, coordinates and durations are all-unique as a matter of course. The correlation matrix, the measure-by-dimension panel and `viz heatmap`'s auto mode now drop only near-unique *Integer* columns, so pages can gain heatmap columns and the "measure by dimension" panel. Known limit: integers of 20+ digits are typed Float by `stats`, so `viz smart` treats them as measures ([#4657](https://github.com/dathere/qsv/issues/4657)).
- **A dictionary inferred before that fix keeps the old classification.** `--dictionary infer` (and so `--bivariate`) reuses `<stem>.schema.json`, so delete it or set `QSV_VIZ_DICT_FRESH=1` for one run.
- **A unit is never stated twice** — "Depth (km)" no longer becomes "Depth (km) (km)".
- **Choropleth click-to-filter pages are byte-stable** across regenerations ([#4645](https://github.com/dathere/qsv/issues/4645)).
- **Nationwide Census boundaries no longer fail with "Census response is not valid JSON"** ([#4682](https://github.com/dathere/qsv/issues/4682)). TIGERweb's firewall refused the full-resolution pages qsv requested for a country-wide dataset. Geometry is now generalized server-side (nationwide counties drop from ~300 MB to ~11 MB), a refused page is retried at half the page size, and a refusal is reported as a firewall rejection with its support ID. Boundaries cached by earlier builds are retired, so maps look very slightly smoother.
- **`--denominator census` on county data sends one request per state, not per county** ([#4698](https://github.com/dathere/qsv/issues/4698)).
- **A constant date column no longer hides the time series** — a publication date stamped on every row used to outrank the real event date.
- **A schema from [`readstat --dictionary`](Conversion-and-IO#readstat)** is a ready-made `--dictionary` for SAS/Stata/SPSS data, built from the file's own labels with no LLM — see [Hand-tuning the Data Dictionary](#hand-tuning-the-data-dictionary).
- **Vendored DataTables bundle** bumped to `dt-3.1.3/b-4.1.2/cc-2.1.2/date-2.1.2/sb-2.1.1`, packaging releases whose only change the data viewer sees is smoother `scrollX` trackpad scrolling.
- **Static export finds `chromedriver` itself** — see [Driver setup](#driver-setup).

## Earlier `viz` changes (23.0.1)

- **The dashboard explains what it left out.** Omissions used to go to stderr only, so the artifact people keep and share carried no record of them — a recipient saw five of twelve columns charted with no way to learn about the other seven. The `--dict-info` drawer now carries a per-column "not charted" note and a dataset-level panel-budget note.
- **The extensive-vs-intensive guess reads the data's own language.** Deciding whether a measure headlines a Total or a Mean is done by reading the column *name* (`unit_price`, `failure_rate`, `avg_temp` are intensive; `revenue` is not) — and that vocabulary was English-only, so a Spanish dataset headlined "Total de Precio Unitario". Also fixed: `per capita` is now recognized in camelCase, and no longer fires inside `upper_capital_limit`.
- **`--geocode` no longer searches every populated place on Earth**, so a US dataset stops resolving abroad.
- **Region-constant columns** — a population, an area, a fleet size that repeats identically on every row of a region — are no longer summed across rows; the KPI tile headlines the region-deduped total.
- **Hover fixes:** a `%` in a hover no longer prints as `%%`, and a `%{...}`-shaped column header is no longer eaten. Map-hover gap-filling suppression is resolved per row rather than per column.
- **The tour no longer describes a logarithmic bar panel as linear**, and always spotlights a frequency distribution (panel selection used to push one panel per distinct overview kind first, so per-column picks were truncated away entirely on a rich dashboard).
- **Vendored DataTables bundle** bumped to `dt-3.0.3/b-4.0.2/cc-2.0.1/date-2.0.0/sb-2.0.0` — upstream patch releases only, notably an empty-string `^$` search-regex fix.

## See also

- [`docs/help/viz.md`](https://github.com/dathere/qsv/blob/master/docs/help/viz.md) — full flag reference
- [Metadata Profiling (profile)](Metadata-Profiling) — the stats profiling `viz smart` builds on
- [Stats Cache & Caching](Stats-Cache-and-Caching) — why `viz smart` is fast
- [Binary Variants](Binary-Variants) — which builds include the `viz` feature
- [Geospatial](Geospatial) — `geocode` produces the lat/lon columns `viz map` plots
- [Recipe: Inspect an Unknown CSV](Recipe-Inspect-Unknown-CSV) — pairs well with `viz smart`
