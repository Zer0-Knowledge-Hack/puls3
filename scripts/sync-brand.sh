#!/usr/bin/env bash
# Copy the brand sources from a brandpuls3 checkout into this repository.
#
# brandpuls3 (private) holds logo-lab, which builds the guide pages, the
# tokens, the assets and the kit. This script mirrors them here:
#
#   guide/pages        -> docs/brand/pages
#   guide/tokens.json  -> docs/brand/tokens.json
#   assets             -> assets/brand
#   kit                -> puls3_flutter/web/brand
#
# Each destination folder is replaced, so files removed in brandpuls3 are
# removed here too. The top-level "source" of tokens.json is rewritten to the
# guide PDF this repository serves. Review `git diff` before committing.
# Updating puls3_theme.dart from the tokens stays manual.
#
# Usage: scripts/sync-brand.sh <path to brandpuls3>
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GUIDE_PDF="puls3_flutter/web/brand/puls3-brand-guide.pdf"

if [ "$#" -ne 1 ]; then
  echo "Usage: scripts/sync-brand.sh <path to brandpuls3>" >&2
  exit 2
fi

SRC="$1"
if [ ! -d "$SRC" ]; then
  echo "sync-brand: not a directory: $SRC" >&2
  exit 1
fi
SRC="$(cd "$SRC" && pwd)"

# Check every source before copying anything, so a bad path leaves no
# half-synced tree.
missing=0
for dir in guide/pages assets kit; do
  if [ ! -d "$SRC/$dir" ]; then
    echo "sync-brand: missing in $SRC: $dir" >&2
    missing=1
  fi
done
if [ ! -f "$SRC/guide/tokens.json" ]; then
  echo "sync-brand: missing in $SRC: guide/tokens.json" >&2
  missing=1
fi
if [ "$missing" -ne 0 ]; then
  echo "sync-brand: pass the root of a brandpuls3 checkout; nothing was copied." >&2
  exit 1
fi

mirror() {
  local from="$SRC/$1" to="$REPO_ROOT/$2"
  rm -rf "$to"
  mkdir -p "$to"
  cp -R "$from/." "$to/"
  echo "synced $1 -> $2"
}

mirror guide/pages docs/brand/pages
mirror assets assets/brand
mirror kit puls3_flutter/web/brand

# Only the first "source" is the top-level one; nested ones (fonts) are kept.
awk -v pdf="$GUIDE_PDF" '
  !done && /"source": "[^"]*"/ { sub(/"source": "[^"]*"/, "\"source\": \"" pdf "\""); done = 1 }
  { print }
' "$SRC/guide/tokens.json" > "$REPO_ROOT/docs/brand/tokens.json"
echo "synced guide/tokens.json -> docs/brand/tokens.json (source: $GUIDE_PDF)"

echo "Done. Review the changes with \`git diff\` before committing."
