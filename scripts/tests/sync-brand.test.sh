#!/usr/bin/env bash
# Offline regression tests for scripts/sync-brand.sh.
# Each case copies the script into a scratch repository and runs it against a
# fake brandpuls3 checkout, so the real repository is never touched.
# Run from anywhere: bash scripts/tests/sync-brand.test.sh
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$HERE/../.." && pwd)"
SYNC_SH="$REPO_ROOT/scripts/sync-brand.sh"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PASS=0
FAIL=0
ok() { PASS=$((PASS + 1)); echo "ok   - $1"; }
bad() { FAIL=$((FAIL + 1)); echo "FAIL - $1 ($2)"; }

# A fake brandpuls3 checkout with the four sources the script reads.
make_brand() {
  local b="$1"
  mkdir -p "$b/guide/pages" "$b/assets/logo" "$b/kit/svg"
  echo "page v2" > "$b/guide/pages/01-cover.png"
  echo "logo v2" > "$b/assets/logo/puls3-logo-dark.svg"
  echo "kit v2" > "$b/kit/svg/mark.svg"
  cat > "$b/guide/tokens.json" <<'EOF'
{
  "name": "puls3",
  "version": "1.0",
  "source": "docs/brand/puls3-brand-guide.pdf",
  "font": { "source": "assets/brand/fonts/Doto.ttf (self-hosted)" }
}
EOF
}

# A fake puls3 repository with a copy of the script and stale brand files.
make_repo() {
  local r="$1"
  mkdir -p "$r/scripts" "$r/docs/brand/pages" "$r/assets/brand/logo" "$r/puls3_flutter/web/brand/svg"
  cp "$SYNC_SH" "$r/scripts/sync-brand.sh"
  echo "page v1" > "$r/docs/brand/pages/01-cover.png"
  echo "stale" > "$r/docs/brand/pages/99-removed.png"
  echo "logo v1" > "$r/assets/brand/logo/puls3-logo-dark.svg"
  echo "kit v1" > "$r/puls3_flutter/web/brand/svg/mark.svg"
  echo "readme" > "$r/docs/brand/README.md"
  echo '{ "version": "0.9" }' > "$r/docs/brand/tokens.json"
}

if [ ! -f "$SYNC_SH" ]; then
  bad "scripts/sync-brand.sh exists" "missing"
  echo "$PASS passed, $FAIL failed"
  exit 1
fi

# 1. No argument: usage on stderr, non-zero exit.
r="$WORK/r1"; make_repo "$r"
out="$(bash "$r/scripts/sync-brand.sh" 2>&1)"; code=$?
if [ "$code" -ne 0 ] && grep -q "Usage: scripts/sync-brand.sh <path to brandpuls3>" <<<"$out"; then
  ok "no argument prints usage and fails"
else
  bad "no argument prints usage and fails" "exit=$code out=$out"
fi

# 2. A path that does not exist: named in the error, non-zero exit.
out="$(bash "$r/scripts/sync-brand.sh" "$WORK/nowhere" 2>&1)"; code=$?
if [ "$code" -ne 0 ] && grep -q "not a directory: $WORK/nowhere" <<<"$out"; then
  ok "missing path is named and fails"
else
  bad "missing path is named and fails" "exit=$code out=$out"
fi

# 3. A source folder is missing: every missing one is named, nothing is copied.
b="$WORK/b3"; make_brand "$b"; rm -rf "$b/kit" "$b/guide/tokens.json"
r="$WORK/r3"; make_repo "$r"
out="$(bash "$r/scripts/sync-brand.sh" "$b" 2>&1)"; code=$?
if [ "$code" -ne 0 ] && grep -q "missing in $b: kit" <<<"$out" && grep -q "missing in $b: guide/tokens.json" <<<"$out"; then
  ok "missing sources are all named and fail"
else
  bad "missing sources are all named and fail" "exit=$code out=$out"
fi
if [ "$(cat "$r/docs/brand/pages/01-cover.png")" = "page v1" ] && [ -f "$r/docs/brand/pages/99-removed.png" ] &&
  [ "$(cat "$r/assets/brand/logo/puls3-logo-dark.svg")" = "logo v1" ]; then
  ok "a failed check copies nothing"
else
  bad "a failed check copies nothing" "destination changed"
fi

# 4. Happy path: the four destinations mirror the sources.
b="$WORK/b4"; make_brand "$b"
r="$WORK/r4"; make_repo "$r"
out="$(bash "$r/scripts/sync-brand.sh" "$b" 2>&1)"; code=$?
if [ "$code" -eq 0 ]; then ok "sync exits 0"; else bad "sync exits 0" "exit=$code out=$out"; fi
if [ "$(cat "$r/docs/brand/pages/01-cover.png")" = "page v2" ] && [ ! -e "$r/docs/brand/pages/99-removed.png" ]; then
  ok "guide/pages mirrored into docs/brand/pages, stale page removed"
else
  bad "guide/pages mirrored into docs/brand/pages, stale page removed" "$(ls "$r/docs/brand/pages")"
fi
if [ "$(cat "$r/assets/brand/logo/puls3-logo-dark.svg")" = "logo v2" ]; then
  ok "assets mirrored into assets/brand"
else
  bad "assets mirrored into assets/brand" "old content"
fi
if [ "$(cat "$r/puls3_flutter/web/brand/svg/mark.svg")" = "kit v2" ]; then
  ok "kit mirrored into puls3_flutter/web/brand"
else
  bad "kit mirrored into puls3_flutter/web/brand" "old content"
fi
if [ -f "$r/docs/brand/README.md" ]; then
  ok "docs/brand/README.md is kept"
else
  bad "docs/brand/README.md is kept" "deleted"
fi
tokens="$r/docs/brand/tokens.json"
if grep -q '"version": "1.0"' "$tokens" &&
  grep -q '^  "source": "puls3_flutter/web/brand/puls3-brand-guide.pdf",$' "$tokens" &&
  grep -q '"font": { "source": "assets/brand/fonts/Doto.ttf (self-hosted)" }' "$tokens" &&
  ! grep -q 'docs/brand/puls3-brand-guide.pdf' "$tokens"; then
  ok "tokens.json copied, top-level source rewritten, nested source kept"
else
  bad "tokens.json copied, top-level source rewritten, nested source kept" "$(cat "$tokens")"
fi
if grep -q "git diff" <<<"$out"; then
  ok "reminds to review git diff"
else
  bad "reminds to review git diff" "out=$out"
fi

# 5. A second run changes nothing (the sync is idempotent).
snapshot() { (cd "$1" && find docs assets puls3_flutter -type f -exec cksum {} + | sort); }
before="$(snapshot "$r")"
bash "$r/scripts/sync-brand.sh" "$b" >/dev/null 2>&1
if [ "$before" = "$(snapshot "$r")" ]; then
  ok "a second run changes nothing"
else
  bad "a second run changes nothing" "files changed"
fi

echo "$PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
