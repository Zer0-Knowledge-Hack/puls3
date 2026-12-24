#!/usr/bin/env bash
# Offline check for #472: the sqlite3 build hook must resolve the system
# library instead of downloading libsqlite3 from GitHub. The define lives in
# the workspace root pubspec.yaml, and the server Dockerfile writes its own
# root pubspec.yaml, so both must carry it.
# Run from anywhere: bash scripts/tests/sqlite3-hook-define.test.sh
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$HERE/../.." && pwd)"

PASS=0
FAIL=0
ok() { PASS=$((PASS + 1)); echo "ok   - $1"; }
bad() { FAIL=$((FAIL + 1)); echo "FAIL - $1 ($2)"; }

# has_define <file>: the file holds this exact block, at the top level.
has_define() {
  awk '
    /^hooks:[[:space:]]*$/                            { s = 1; next }
    s == 1 && /^  user_defines:[[:space:]]*$/         { s = 2; next }
    s == 2 && /^    sqlite3:[[:space:]]*$/            { s = 3; next }
    s == 3 && /^      source: system[[:space:]]*$/    { found = 1 }
    { if (s > 0 && s < 3 && !/^  /) s = 0 }
    END { exit found ? 0 : 1 }
  ' "$1"
}

# 1. The workspace root pubspec.yaml sets the define.
if has_define "$REPO_ROOT/pubspec.yaml"; then
  ok "the root pubspec.yaml sets sqlite3 source: system"
else
  bad "the root pubspec.yaml sets sqlite3 source: system" "hooks.user_defines.sqlite3.source is missing or changed"
fi

# 2. The root pubspec.yaml the Dockerfile writes sets it too. Rebuild that file
#    from the quoted lines of its `printf '%s\n'` block, without running the
#    Dockerfile.
dockerfile="$REPO_ROOT/puls3_server/Dockerfile"
written="$(mktemp)"
trap 'rm -f "$written"' EXIT
awk '
  /^RUN printf .%s\\n. \\$/ { inside = 1; next }
  inside && /> pubspec\.yaml/ { exit }
  inside {
    line = $0
    sub(/^[[:space:]]*\x27/, "", line)
    sub(/\x27[[:space:]]*\\?[[:space:]]*$/, "", line)
    print line
  }
' "$dockerfile" >"$written"

if ! grep -q '^name: _$' "$written"; then
  bad "the Dockerfile's printf pubspec.yaml can be read" "no 'name: _' line found in its printf block"
elif has_define "$written"; then
  ok "the Dockerfile's pubspec.yaml sets sqlite3 source: system"
else
  bad "the Dockerfile's pubspec.yaml sets sqlite3 source: system" "$(tr '\n' '|' <"$written")"
fi

# 3. The check itself rejects a file without the define.
without="$(mktemp)"
printf '%s\n' 'name: _' 'hooks:' '  user_defines:' '    sqlite3:' '      source: sqlite3' >"$without"
if has_define "$without"; then
  bad "a pubspec.yaml with another source is rejected" "has_define accepted source: sqlite3"
else
  ok "a pubspec.yaml with another source is rejected"
fi
rm -f "$without"

echo "passed $PASS, failed $FAIL"
[ "$FAIL" -eq 0 ]
