#!/usr/bin/env bash
#
# lint.sh — validate that every qsv command referenced in the wiki is real.
#
# This script scans every *.md page in the wiki repo for `qsv <command>`
# patterns and checks that each <command> appears in `qsv --list`. It also
# (optionally) verifies that every /docs/help/<X>.md link targets a real file
# in a checkout of dathere/qsv.
#
# Usage:
#   ./scripts/lint.sh                                # qsv must be on PATH
#   QSV_REPO_PATH=/path/to/qsv ./scripts/lint.sh     # also checks help links
#
# Exit codes:
#   0  no issues
#   1  stale / invalid references found
#   2  setup / parse error (qsv missing, --list unparseable, etc.)
#
# To suppress a false positive (a literal that looks like `qsv <word>` but
# isn't), add the token to scripts/lint.allowlist (one token per line).
#
# Portable: requires only POSIX-bash + grep + awk + sort. Works on macOS's
# default bash 3 and on every Linux distro.
#
set -eu

# ─── setup ─────────────────────────────────────────────────────────────────
WIKI_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$WIKI_ROOT"

if ! command -v qsv > /dev/null 2>&1; then
  echo "::error::qsv not found on PATH" >&2
  exit 2
fi

echo "Using $(qsv --version 2>/dev/null | head -1)"

# Temporary files for the valid + allowlist sets (so we can grep -Fxq them)
TMP_VALID="$(mktemp)"
TMP_ALLOW="$(mktemp)"
trap 'rm -f "$TMP_VALID" "$TMP_ALLOW"' EXIT

# ─── allowlist ─────────────────────────────────────────────────────────────
# Tokens that match the `qsv <token>` regex but aren't real commands. Edit
# scripts/lint.allowlist to extend (one token per line, comments with # OK).
cat > "$TMP_ALLOW" <<'EOF'
# qsv flags / global options
--version
--list
--update
--envlist
--no-update
--update-mcp-skills
--generate-help-md
--help
-V
-h
# template placeholders that appear inside example blocks
X
cmd1
cmd2
cmdN
cmdA
cmdB
cmdC
# English words that follow "qsv" inside inline-backtick spans of prose,
# e.g. `qsv binary not found`, `qsv exited unexpectedly`. Not commands.
binary
command
commands
exited
extension
itself
must
process
binary-name
EOF
if [ -f scripts/lint.allowlist ]; then
  cat scripts/lint.allowlist >> "$TMP_ALLOW"
fi
# Strip comments and blank lines
sed -i.bak -e 's/[[:space:]]*#.*//' -e '/^[[:space:]]*$/d' "$TMP_ALLOW"
rm -f "$TMP_ALLOW.bak"

# ─── extract the valid command set ────────────────────────────────────────
# `qsv --list` output:
#   Installed commands (NN):
#       cmd1   Description
#       cmd2   Description
qsv --list 2>/dev/null \
  | awk '/^[[:space:]]+[a-z]/ { print $1 }' \
  | sort -u > "$TMP_VALID"

NVALID="$(wc -l < "$TMP_VALID" | tr -d ' ')"
if [ "$NVALID" -eq 0 ]; then
  echo "::error::Could not parse output of 'qsv --list'." >&2
  exit 2
fi

# Feature-gated commands that may be missing from a stripped-down qsv build
# but are real commands in `qsv -F all_features`. We add them to the valid
# set unconditionally so a lite/no-UI/no-Python binary still validates the
# whole wiki correctly.
FEATURE_GATED_COMMANDS="apply applydp clipboard color describegpt fetch fetchpost foreach geocode geoconvert get lens luau prompt py readstat scoresql sqlp joinp pivotp pro to template viz writestat"
for cmd in $FEATURE_GATED_COMMANDS; do
  echo "$cmd" >> "$TMP_VALID"
done
# With a qsv checkout, the README command table is the authoritative list,
# so a command added behind a new feature flag doesn't need adding above.
if [ -n "${QSV_REPO_PATH:-}" ] && [ -f "$QSV_REPO_PATH/README.md" ]; then
  grep -oE '^\| \[[a-z0-9_]+\]' "$QSV_REPO_PATH/README.md" \
    | sed -E 's/^\| \[([a-z0-9_]+)\]/\1/' >> "$TMP_VALID"
fi
sort -u -o "$TMP_VALID" "$TMP_VALID"
NVALID="$(wc -l < "$TMP_VALID" | tr -d ' ')"

echo "Valid commands (after merging feature-gated set): $NVALID"

# ─── scan the wiki ─────────────────────────────────────────────────────────
# We only want `qsv <command>` references that appear in CODE context (fenced
# code blocks ```...``` or inline backticks `qsv ...`). Pure prose mentions
# like "qsv works great" are intentionally ignored.
TMP_REFS="$(mktemp)"
TMP_CODE="$(mktemp)"
trap 'rm -f "$TMP_VALID" "$TMP_ALLOW" "$TMP_REFS" "$TMP_CODE"' EXIT

# Extract actual `qsv <command>` invocations, ignoring prose:
#   1. Lines inside ``` ... ``` fenced blocks that START with `qsv ` (after
#      optional `$ ` prompt or whitespace) — i.e., real shell invocations.
#   2. Inline backtick spans that begin with `qsv ` — i.e., `qsv stats data.csv`.
for f in *.md; do
  awk '
    /^```/ { in_code = !in_code; next }
    in_code {
      # Strip leading prompt + whitespace ("$ qsv ..." or "  qsv ...")
      sub(/^[[:space:]]*\$?[[:space:]]*/, "")
      if (/^qsv [a-z]/) print
    }
  ' "$f"
  # Inline backtick spans that start with `qsv `
  grep -oE '`qsv [a-z][^`]*`' "$f" 2>/dev/null | sed 's/^`//; s/`$//'
done > "$TMP_CODE"

# Extract the first token after `qsv ` from each line
sed 's/^qsv //' "$TMP_CODE" \
  | awk '{print $1}' \
  | sed 's/[^a-z0-9_-].*$//' \
  | grep -E '^[a-z]' \
  | sort -u > "$TMP_REFS"

NREFS="$(wc -l < "$TMP_REFS" | tr -d ' ')"

# ─── check each reference ──────────────────────────────────────────────────
EXIT_CODE=0
INVALID_LIST=""
while IFS= read -r ref; do
  [ -z "$ref" ] && continue
  # In allowlist?
  if grep -Fxq -- "$ref" "$TMP_ALLOW"; then continue; fi
  # In valid command set?
  if grep -Fxq -- "$ref" "$TMP_VALID"; then continue; fi
  INVALID_LIST="$INVALID_LIST $ref"
  EXIT_CODE=1
done < "$TMP_REFS"

# ─── report ────────────────────────────────────────────────────────────────
if [ "$EXIT_CODE" -ne 0 ]; then
  echo ""
  echo "::error::Found references to qsv commands not in 'qsv --list':"
  for cmd in $INVALID_LIST; do
    echo ""
    echo "  ✗ qsv $cmd"
    grep -nE "\\bqsv $cmd\\b" *.md 2>/dev/null | head -5 | sed 's/^/      /'
  done
  echo ""
  echo "If a command was renamed or removed, update the wiki accordingly."
  echo "If this is a false positive, add the token to scripts/lint.allowlist."
fi

# ─── optional: check /docs/help/ references ──────────────────────────────
if [ -n "${QSV_REPO_PATH:-}" ]; then
  if [ ! -d "$QSV_REPO_PATH/docs/help" ]; then
    echo "::error::QSV_REPO_PATH=$QSV_REPO_PATH does not contain docs/help/" >&2
    exit 2
  fi

  echo ""
  echo "Checking /docs/help/ references against $QSV_REPO_PATH/docs/help/..."

  TMP_HELPS="$(mktemp)"
  trap 'rm -f "$TMP_VALID" "$TMP_ALLOW" "$TMP_REFS" "$TMP_HELPS"' EXIT

  # Template placeholders that appear in example markdown blocks of doc pages —
  # never expected to resolve to a real help file.
  HELP_ALLOWLIST="cmd1 cmd2 cmdN cmdA cmdB cmdC X"

  grep -hoE 'docs/help/[a-z][a-z0-9_-]+\.md' -- *.md 2>/dev/null \
    | sort -u \
    | sed 's|^docs/help/||; s|\.md$||' > "$TMP_HELPS"

  NHELP="$(wc -l < "$TMP_HELPS" | tr -d ' ')"
  MISSING_HELP_LIST=""

  while IFS= read -r help; do
    [ -z "$help" ] && continue
    # Skip allowlisted template placeholders
    skip=0
    for allowed in $HELP_ALLOWLIST; do
      [ "$help" = "$allowed" ] && skip=1 && break
    done
    [ "$skip" -eq 1 ] && continue
    if [ ! -f "$QSV_REPO_PATH/docs/help/$help.md" ]; then
      MISSING_HELP_LIST="$MISSING_HELP_LIST $help"
      EXIT_CODE=1
    fi
  done < "$TMP_HELPS"

  if [ -n "$MISSING_HELP_LIST" ]; then
    echo ""
    echo "::error::Found references to non-existent help files:"
    for h in $MISSING_HELP_LIST; do
      echo ""
      echo "  ✗ /docs/help/$h.md"
      grep -nE "/docs/help/$h\.md" *.md 2>/dev/null | head -3 | sed 's/^/      /'
    done
  else
    echo "✓ All $NHELP /docs/help/ references resolve."
  fi
fi

if [ "$EXIT_CODE" -eq 0 ]; then
  echo ""
  echo "✓ Wiki lint passed ($NREFS unique command references, all valid)."
fi

exit "$EXIT_CODE"
