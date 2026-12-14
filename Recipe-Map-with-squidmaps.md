# Recipe: Map a CSV with squidmaps

**Tier:** [Beginner](Tier-Legend)
**Commands used:** `geocode census`, `apply operations round`, `rename`, `geoconvert`
**Anchor dataset:** a small CSV of US street addresses

## Problem

You have a CSV of places (street addresses, or rows that already have coordinates) and want a clean, shareable web map you can send as a link or embed in a page, with nothing to host.

[squidmaps](https://squidmaps.io) is a free browser map maker that does the drawing, styling, sharing and embedding. It does **not** geocode addresses: its import docs point you to an outside geocoder. qsv fills that gap and prepares the data, so the two fit together like this:

1. **qsv** turns addresses into coordinates (`geocode census`, free and keyless), rounds them, and converts to GeoJSON (`geoconvert`).
2. **squidmaps** imports the CSV or GeoJSON, or creates the map from it through its API.

## Data

```bash
cat > addresses.csv <<'EOF'
name,Address
Census Bureau HQ,"4600 Silver Hill Rd, Washington, DC 20233"
White House,"1600 Pennsylvania Ave NW, Washington, DC 20500"
Nowhere,"123 Imaginary Ln, Nowhere, ZZ 00000"
EOF
```

The last row is a deliberately bad address, to show what happens to rows that can't be geocoded.

## Solution

### 1. Geocode the addresses into `latitude` / `longitude` columns

```bash
qsv geocode census Address \
  -f '%dyncols: {latitude:coordinates.y}, {longitude:coordinates.x}' \
  addresses.csv > geocoded.csv
```

The `%dyncols:` format adds two separate columns. squidmaps finds columns named `lat`, `latitude`, `lon`, `lng` or `longitude` on its own, so these names need no mapping. A row that Census can't match keeps empty coordinates.

For files with the street, city, state and ZIP in separate columns, use `--params "street={Street},city={City},state={State},zip={Zip}"` instead. See [US Census Integration](US-Census-Integration) for vintages, batch mode and caching.

### 2. Round the coordinates to 6 decimal places

```bash
qsv apply operations round latitude,longitude --formatstr 6 geocoded.csv > rounded.csv
```

Census returns about 12 decimal places, but the [squidmaps map format](https://squidmaps.io/docs/spec/features) specifies **at most six**. The API accepted 12-decimal coordinates when this recipe was tested, but rounding keeps your data within the spec and the file smaller. Six decimal places is about 10 cm, which is already more precise than a street address.

```
name,Address,latitude,longitude
Census Bureau HQ,"4600 Silver Hill Rd, Washington, DC 20233",38.845056,-76.928366
White House,"1600 Pennsylvania Ave NW, Washington, DC 20500",38.898703,-77.035189
Nowhere,"123 Imaginary Ln, Nowhere, ZZ 00000",,
```

### 3a. Import into the squidmaps editor (no account needed to try it)

`rounded.csv` is ready to import as it is: drag it onto [squidmaps.io](https://squidmaps.io), or import it from the **File** menu. Each geocoded row becomes a point. See [squidmaps' import docs](https://squidmaps.io/docs/importing) for the other location columns it understands (WKT, ZIP code, H3, …).

In the squidmaps map format, a feature's `name` is what its tooltip, popup and label show. Giving your label column that name is a good habit:

```bash
qsv rename --pairwise 'Facility Name,name' rounded.csv > named.csv
```

### 3b. Or create the map from the command line through the squidmaps API

Convert to GeoJSON first. `geoconvert` skips rows with empty or invalid coordinates, and warns how many it skipped:

```bash
qsv geoconvert rounded.csv csv geojson --latitude latitude --longitude longitude > places.geojson
# Skipped 1 of 3 rows with unusable geometry (1 empty; first at line 4).
```

Then post the features to the squidmaps **ephemeral maps** API, which needs no account or key:

```bash
jq '{name: "Places", features: .features}' places.geojson \
  | curl -X POST https://squidmaps.io/api/ephemeral-maps \
      -H "Content-Type: application/json" -d @-
```

The answer holds the map's `url` (open it to view the map and keep it), plus an `editToken` and an `expiresAt`. Use the token to replace the map with `PUT https://squidmaps.io/api/ephemeral-maps/{id}` and the header `Authorization: Bearer {editToken}`.

> [!WARNING]
> An ephemeral map is **public to anyone with its link**, and is deleted an hour after it was made or last changed unless you open the link, sign in and add it to your account. Don't send private or sensitive data. See [the API docs](https://squidmaps.io/docs/api/ephemeral-maps) for the current rate limits and size limits. The squidmaps API is in beta and "may still change".

## Variations

### Show the address in each point's popup

squidmaps shows a feature's `description` property (Markdown) in its popup. Copy the `Address` column into it with jq before posting:

```bash
jq '{name: "Places",
     features: (.features | map(.properties.description = .properties.Address))}' \
  places.geojson | curl -X POST https://squidmaps.io/api/ephemeral-maps \
    -H "Content-Type: application/json" -d @-
```

Colors, marker types and other styling use `@`-prefixed properties. See the [squidmaps feature spec](https://squidmaps.io/docs/spec/features).

### Data that already has coordinates

Skip step 1. squidmaps and GeoJSON need WGS 84 longitude/latitude, so coordinates in a projected system (e.g. State Plane feet) must be reprojected. Name the source CRS with `--from-crs` *(unreleased: [dathere/qsv#5200](https://github.com/dathere/qsv/pull/5200))*, and `geoconvert` reprojects them to WGS 84:

```bash
# NY State Plane Long Island (US feet) -> WGS 84, rounded to 6 decimal places
qsv geoconvert sites.csv csv geojson -x x_ft -y y_ft --from-crs EPSG:2263 \
  | jq '.features |= map(.geometry.coordinates |= map(. * 1e6 | round / 1e6))' > sites.geojson
```

The `jq` step rounds Point coordinates, which reprojection returns with about 14 decimal places. Without `--from-crs`, `geoconvert` refuses a file in which **every** row is out of range, which usually means swapped or projected columns. A shapefile with a projected `.prj` needs `--to-crs EPSG:4326` instead, since the `.prj` already names the source CRS. On a qsv release without these options, reproject first, e.g. with `ogr2ogr -t_srs EPSG:4326`. See [Geospatial → geoconvert](Geospatial#geoconvert).

### Boundaries and other shapes

`geoconvert` also converts shapefiles to GeoJSON (`qsv geoconvert parcels.shp shp geojson`, adding `--to-crs EPSG:4326` if its `.prj` is projected), and turns a WKT column into GeoJSON with `--geometry`. squidmaps can also import shapefiles, GeoParquet and FlatGeobuf directly, so convert only when you want to filter or join with qsv first.

### From an AI assistant (MCP)

squidmaps runs a remote MCP server at `https://squidmaps.io/api/mcp` (no key). Add it next to the [qsv MCP server](MCP-Server), and an assistant can clean and geocode a CSV with qsv, then make the map with squidmaps' `create_map` tool:

```bash
claude mcp add --transport http squidmaps https://squidmaps.io/api/mcp
```

The same public-link caution applies.

## Performance notes

- `geocode census` caches results on disk, so repeat runs over the same addresses are fast. For large files it can use the Census batch endpoint (up to 2,000 addresses per upload); see `--census-mode` in [US Census Integration](US-Census-Integration).
- squidmaps' limits, not qsv, set the ceiling: there are caps on file size, map data and features per map, which vary by plan (see [squidmaps pricing](https://squidmaps.io/pricing)). Use `qsv sample` or `qsv search` to cut a large file down, or `qsv frequency` / `pivotp` to aggregate it, before mapping.
- For maps of many thousands of points that you host yourself, see [Visualization](Visualization): `qsv viz` writes a self-contained HTML map.

## See also

- [Geographic Enrichment](Recipe-Geographic-Enrichment) — offline reverse geocoding, FIPS codes, fallbacks
- [US Census Integration](US-Census-Integration) — `geocode census` in depth
- [Geospatial → geoconvert](Geospatial#geoconvert) — CSV ↔ GeoJSON / SHP
- [squidmaps docs](https://squidmaps.io/docs): [importing](https://squidmaps.io/docs/importing), [API](https://squidmaps.io/docs/api), [MCP](https://squidmaps.io/docs/mcp)
