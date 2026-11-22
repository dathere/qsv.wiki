# MCP Server

**Tier:** [Intermediate](Tier-Legend)

The **qsv MCP Server** exposes qsv as a [Model Context Protocol](https://modelcontextprotocol.io) server. Any MCP-aware client — **Claude Desktop**, **Claude Code**, **Gemini CLI**, or any future MCP host — can ask qsv to read, profile, transform, and query CSV / Parquet / Excel / JSONL files **on your machine**, without uploading anything.

> [!NOTE]
> **Canonical install guide:** [`.claude/skills/docs/guides/START_HERE.md`](https://github.com/dathere/qsv/blob/master/.claude/skills/docs/guides/START_HERE.md). This page is a workflow overview.

The MCP server is the **backend** that the [Claude Cowork Plugin](Claude-Cowork-Plugin) and the qsv MCP integration in Claude Code sit on top of. You can use the MCP server **without** the Cowork plugin — that just gives you raw tool access from any MCP client.

## Installation modes

| Mode | Best for | Install path |
|---|---|---|
| **Claude Desktop Extension** (`.mcpb` bundle) | Most users; auto-downloads the qsvmcp binary | Double-click the `.mcpb` from [releases](https://github.com/dathere/qsv/releases/latest) |
| **Legacy MCP server** (`claude_desktop_config.json`) | Power users; full control over env vars | Edit Claude Desktop config — see [`docs/guides/START_HERE.md`](https://github.com/dathere/qsv/blob/master/.claude/skills/docs/guides/START_HERE.md) |
| **Claude Code** (Anthropic CLI) | Developers, terminal workflows | Build `qsvmcp` from source — see [`CLAUDE_CODE.md`](https://github.com/dathere/qsv/blob/master/.claude/skills/docs/guides/CLAUDE_CODE.md) |
| **Gemini CLI / other MCP hosts** | Multi-client setups | Same as Claude Code — point the client at the `qsvmcp` binary |

### Quickest install (Claude Desktop)

1. Download the `qsv-mcp-server-<version>.mcpb` file from [releases](https://github.com/dathere/qsv/releases/latest).
2. Double-click it. Claude Desktop opens.
3. Click **Install** → **Install** again to confirm.
4. The `.mcpb` bundle auto-downloads the matching `qsvmcp` binary — no manual binary install needed.
5. Restart Claude Desktop. Ask: *"List data files in my Downloads folder."* If it returns a list, the MCP server is working.

### Configure (optional)

Open **Claude Desktop → Settings → Extensions → qsv**. Sensible defaults work for most users. Common adjustments:

- **Working Directory** — where qsv looks for files by default (default: `$HOME/Downloads`)
- **Allowed Directories** — additional folders the server may access (security-critical)
- **qsv Binary Path** — auto-detected; only set if you have a custom build
- **Operation Timeout** — 10 minutes by default; bump for slow operations on huge files

See [Environment Variables → MCP server](Environment-Variables#mcp-server-qsvmcp-only) for the full list (`QSV_MCP_*` namespace).

## Tool surface

The `qsvmcp` binary carries **70** of qsv's 80 commands (see [Binary Variants](Binary-Variants#the-matrix)), of which **57** are exposed as skill-based MCP tools optimized for agent workflows.

> [!TIP]
> Each skill's JSON tool definition can be printed by the binary itself — `qsvmcp <command> --help --format json` — and `--export-tool-definitions <dir>` writes them for every installed command plus a `manifest.json`. They are generated from the running binary's own usage text, so they always match its version and feature set. Also in the plain `qsv` binary; see [AI & Documentation](AI-and-Documentation#machine-readable-command-definitions).

> [!WARNING]
> **`qsvmcp` has no `get` command**, accepts no **`dc:`** disk-cache-prefix inputs, and reads no **cloud** (`s3://`, `gs://`, `az://`) sources. `qsvdp` and source builds with the `get_cloud` feature have full cloud support; the prebuilt `qsv` has plain `get` (no cloud sources). Within `qsvmcp`, the `http(s)://`, `dathere://` and `ckan://` schemes work, as does auto-decompression of compressed sources. See [Get & Disk Cache](Get-and-Disk-Cache#not-available-in-qsvmcp).

Neither `get` nor `fetch`/`fetchpost` is present in `qsvmcp` at all — an agent that needs to pull a remote file should be handed a local path, or an `http(s)://`/`ckan://` URL that those schemes can resolve. Key tools:

Two naming conventions coexist, and they are not interchangeable:

- **Skill-based tools** — one per covered command, named **`qsv-<command>`** with a hyphen (`qsv-stats`, `qsv-joinp`, `qsv-readstat`). A command's *subcommands* are an `argument`, not separate tools: `to`, `geocode` and `excel` each get **one** tool whose `subcommand` arg carries the valid values.
- **Server tools** — the MCP server's own, named **`qsv_<name>`** with an underscore (`qsv_list_files`, `qsv_set_working_dir`, `qsv_get_working_dir`, `qsv_search_tools`, `qsv_browse_directory`, `qsv_help`, `qsv_version`, `qsv_config`).

The skill-based tools by area:

| Area | Commands exposed |
|---|---|
| Inspection | `count`, `headers`, `sniff`, `sample`, `slice`, `select`, `search`, `searchset`, `table` |
| Stats & profiling | `stats`, `moarstats`, `frequency`, `pragmastat`, `describegpt` |
| Transform | `datefmt`, `dedup`, `fill`, `replace`, `rename`, `sort`, `transpose`, `pseudo`, `safenames` |
| Joins / set ops | `join`, `joinp`, `exclude`, `implode`, `explode` |
| SQL | `sqlp` |
| Validation & schema | `validate`, `schema`, `diff`, `sortcheck` |
| Convert | `to`, `excel`, `json`, `jsonl`, `tojsonl`, **`readstat`** *(SAS/Stata/SPSS → CSV)*, **`writestat`** *(CSV → SAS/Stata/SPSS)* |
| Geospatial | `geocode` |
| Visualization | `viz` |

> [!NOTE]
> **`apply`, `fetch`, `fetchpost` and `get` have no MCP tool** — those commands are not compiled into `qsvmcp` at all. `scoresql` *is* in the binary but is not exposed as a skill; reach for `sqlp` instead.

The MCP host enumerates these tools and presents them to the LLM for invocation.

> [!NOTE]
> **Deferred loading:** Most MCP clients only load the **core** tools at startup and fetch additional tools on demand. Set `QSV_MCP_EXPOSE_ALL_TOOLS=true` to expose everything upfront (for clients without deferred-loading support).

## Security model

The MCP server enforces directory access controls:

- **Working directory** — `QSV_MCP_WORKING_DIR` (default `$HOME/Downloads`). Templates supported: `${HOME}`, `${DOWNLOADS}`, `${DOCUMENTS}`, `${PWD}`, etc.
- **Allowed directories** — `QSV_MCP_ALLOWED_DIRS` (colon-separated on Unix, semicolon on Windows). Additional read/write locations.

Any file access outside the working directory + allowed directories is **denied**. This is a defense-in-depth layer on top of OS-level permissions.

**SQL file writes** *(Unreleased, after 29.0.0: [dathere/qsv#5081](https://github.com/dathere/qsv/pull/5081).)* SQL can write files itself, to a path the query names (`COPY … TO '<file>'`, DuckDB `EXPORT DATABASE`). In plugin mode (Cowork and the Claude Code plugin) the server blocks this by default: it sets `QSV_SQL_DISABLE_FILE_WRITES` for qsv, and it never sends SQL that may contain `COPY … TO`, `EXPORT DATABASE` or `ATTACH` to DuckDB, so such SQL runs on Polars `sqlp`, which refuses it. DuckDB also enforces the policy itself ([dathere/qsv#5083](https://github.com/dathere/qsv/pull/5083)): before the query, the server limits it to the allowed directories plus the working directory, and to the input and output files, turns off external access, and then locks the configuration so no later `SET` can undo it. `ATTACH`, `EXPORT DATABASE`, `COPY … TO`, `INSTALL`, reading files outside the sandbox, and symlink or `..` escapes fail with a `Permission Error`. DuckDB's allowlist grants read and write, so SQL can still write inside the allowed directories, the same scope `output_file` already has. The sandbox needs DuckDB 1.2.0 or later; with an older DuckDB, plugin mode sends the SQL to `sqlp` instead. Other clients and the Desktop extension allow SQL file writes. `QSV_MCP_SQL_FILE_WRITES=true|false` overrides the default.

For Claude Desktop Extension mode, an additional flag `MCPB_EXTENSION_MODE=true` enforces stricter checks (qsv binary must be fully qualified, version must be ≥ 17.0.0).

## Concurrency & limits

- **Operation timeout:** `QSV_MCP_OPERATION_TIMEOUT_MS` (default 600,000 ms = 10 min, max 30 min).
- **Max concurrent operations:** `QSV_MCP_MAX_CONCURRENT_OPERATIONS` (default 3 in plugin mode, 1 in extension mode).
- **Concurrency-wait timeout:** `QSV_MCP_CONCURRENCY_WAIT_TIMEOUT_MS` (default 2 min).
- **Max output size:** `QSV_MCP_MAX_OUTPUT_SIZE` (default 50 MB). Bigger outputs auto-saved to disk.
- **Max files per directory listing:** `QSV_MCP_MAX_FILES_PER_LISTING` (default 1000).

See [Environment Variables → MCP server](Environment-Variables#mcp-server-qsvmcp-only) for the complete list.

## Logging & audit

Two separate logs:

- **Tool audit log** — `qsvmcp.log`. Records every tool invocation (request + response). Controlled by `QSV_MCP_LOG_LEVEL` (`info` / `error` / `off`; default `info`).
- **Binary log** — `qsv_rCURRENT.log`. Standard qsv runtime log. Controlled by `QSV_LOG_LEVEL`.

Audit logs land in `QSV_LOG_DIR` (default: directory where the binary was started).

## Update checks

The MCP server checks for new qsv releases at startup unless you disable it:

```bash
export QSV_MCP_CHECK_UPDATES_ON_STARTUP=false
```

When `QSV_MCP_AUTO_REGENERATE_SKILLS=true`, the server auto-regenerates skill definitions on version change via `qsv --update-mcp-skills`.

## Use with Claude Code (CLI)

```bash
# 1. Install qsvmcp
cargo install qsv --locked --bin qsvmcp -F qsvmcp
# or download a prebuilt binary

# 2. Tell Claude Code about it (~/.claude/settings.json or similar)
#    Add an MCP server entry pointing at the qsvmcp binary.
```

See [`CLAUDE_CODE.md`](https://github.com/dathere/qsv/blob/master/.claude/skills/docs/guides/CLAUDE_CODE.md) for the full Claude Code setup.

## Use with Gemini CLI

Same shape as Claude Code: install `qsvmcp`, register it as an MCP server in your Gemini CLI config. The `QSV_MCP_PLUGIN_MODE=true` env var relaxes directory checks since Gemini CLI provides its own filesystem isolation.

## End-to-end example

```
User: Profile the file ~/Downloads/customers.csv and tell me about the
      most-common values per column.

Claude: [calls qsv_stats with cardinality + infer-dates]
        [calls qsv_frequency with --limit 10 --json]
        [synthesizes results into narrative]

        Your file has 50,000 rows and 12 columns. The most variable
        column is "city" with 8,402 distinct values; "state" has only
        50 (all US states); "signup_date" spans 2018-01-01 to 2024-...
        ...
```

All file access stayed on your machine; only stats + frequency summaries went to Claude as LLM context.

## Real-world demos

Concrete demonstrations of MCP-driven civic analysis — published in the [People's API Demos](https://dathere.github.io/peoples-api-demos/) showcase:

- **[Pittsburgh Parking Reform Analysis](https://dathere.com/2026/01/the-peoples-api-is-finally-here/)** — Claude, driven by the qsv MCP Server and the US Census MCP Server, FAIRifies municipal parking data and synthesizes a policy analysis. The "pure MCP" demo: no Cowork plugin involved — just MCP tool calls.

For demos that build the Cowork plugin on top of the MCP server (NYC Snow, NYC Housing), see [Claude Cowork Plugin → Real-world demos](Claude-Cowork-Plugin#real-world-demos).

Browse the full showcase at <https://dathere.github.io/peoples-api-demos/>.

## Troubleshooting

| Symptom | Fix |
|---|---|
| `.mcpb` install fails | Verify Claude Desktop ≥ the version required in the release notes |
| Permission denied on a file | Add the directory to `QSV_MCP_ALLOWED_DIRS` |
| `qsv binary not found` | Set `QSV_MCP_BIN_PATH` to the qsvmcp binary path |
| Operation times out on huge file | Bump `QSV_MCP_OPERATION_TIMEOUT_MS` (max 30 min) |
| MCP audit log fills disk | Set `QSV_MCP_LOG_LEVEL=error` or `off` |
| `qsvmcp` exits with `Illegal instruction` on x86_64 | The MCPB bundle's x86_64 `qsvmcp` requires AVX2 — see [Installation](Installation#sigill-illegal-instruction-on-x86_64). Build `qsvmcp` from source on a CPU without AVX2 |

For more, see [Troubleshooting](Troubleshooting).

## See also

- [`.claude/skills/docs/guides/START_HERE.md`](https://github.com/dathere/qsv/blob/master/.claude/skills/docs/guides/START_HERE.md) — canonical install guide
- [`.claude/skills/docs/guides/CLAUDE_CODE.md`](https://github.com/dathere/qsv/blob/master/.claude/skills/docs/guides/CLAUDE_CODE.md) — Claude Code setup
- [`.claude/skills/README-MCP.md`](https://github.com/dathere/qsv/blob/master/.claude/skills/README-MCP.md) — MCP server architecture
- [Claude Cowork Plugin](Claude-Cowork-Plugin) — domain skills on top of the MCP server
- [Environment Variables → MCP server](Environment-Variables#mcp-server-qsvmcp-only)
- [Binary Variants → qsvmcp](Binary-Variants) — what's in the qsvmcp build
- [Model Context Protocol spec](https://modelcontextprotocol.io)
- [Discussions: Why MCP Server?](https://github.com/dathere/qsv/discussions/3701)
- [Integrations](Integrations)
