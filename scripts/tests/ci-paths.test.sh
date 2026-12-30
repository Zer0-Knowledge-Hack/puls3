#!/usr/bin/env bash
# Runs the path selection of the `changes` job in ci.yml against sample changes.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# The script of the step, with the git diff replaced by the sample paths.
awk '/^      - id: paths$/ { step = 1 }
     step && /^        run: \|$/ { body = 1; next }
     body && /^  [a-z]/ { exit }
     body { sub(/^          /, ""); print }' "$root/.github/workflows/ci.yml" |
  sed 's/^done < <(git diff .*)$/done <<<"$CHANGED"/' >"$tmp/paths.sh"
grep -q '^done <<<"\$CHANGED"$' "$tmp/paths.sh" || {
  echo "FAIL: could not extract the path selection from ci.yml"
  exit 1
}

status=0
expect() { # <changed path> <output=value>...
  local path="$1" want
  shift
  : >"$tmp/out"
  CHANGED="$path" GITHUB_OUTPUT="$tmp/out" bash "$tmp/paths.sh"
  for want in "$@"; do
    if ! grep -qx "$want" "$tmp/out"; then
      echo "FAIL: $path: expected $want"
      status=1
    fi
  done
}

# The Flutter app and the Dart CLI (job `sdk`) depend on puls3_domain.
expect puls3_domain/lib/src/hire.dart domain=true server=true app=true sdk=true
expect puls3_domain/lib/src/manifest.dart domain=true app=true sdk=true cli_ts=true
expect puls3_server/lib/server.dart server=true app=false sdk=false
expect README.md domain=false app=false sdk=false

[[ "$status" == 0 ]] && echo "PASS: ci path selection"
exit "$status"
