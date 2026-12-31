#!/usr/bin/env bash
# Offline regression tests for scripts/cloudflare-pages-build.sh.
# No network, no real Flutter: a PATH stub stands in for `git`, and the stub
# clone provides a fake `flutter` that records how it was called.
# Run from anywhere: bash scripts/tests/cloudflare-pages-build.test.sh
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$HERE/../.." && pwd)"
BUILD_SH="$REPO_ROOT/scripts/cloudflare-pages-build.sh"
CI_YML="$REPO_ROOT/.github/actions/setup-flutter/action.yml"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PASS=0
FAIL=0
ok() { PASS=$((PASS + 1)); echo "ok   - $1"; }
bad() { FAIL=$((FAIL + 1)); echo "FAIL - $1 ($2)"; }

# A fake `git` whose clone creates <dest>/bin/flutter. The fake flutter logs
# its working directory and arguments. GIT_STUB_FAIL=1 makes the clone fail.
mkdir -p "$WORK/stubs"
cat > "$WORK/stubs/git" <<'EOF'
#!/usr/bin/env bash
echo "git $*" >> "$STUB_LOG"
[ "${GIT_STUB_FAIL:-0}" = 1 ] && exit 128
dest="${!#}"
mkdir -p "$dest/bin"
cat > "$dest/bin/flutter" <<'FLUTTER'
#!/usr/bin/env bash
echo "flutter cwd=$(basename "$PWD") $*" >> "$STUB_LOG"
FLUTTER
chmod +x "$dest/bin/flutter"
EOF
chmod +x "$WORK/stubs/git"

# A fake `date` pinned to 2026-08-09 UTC. August and the 9th catch both a
# leading zero and an octal parse of "08" / "09". Any other format fails, so a
# change in how the script reads the date shows up here.
# DATE_STUB=fail makes it fail, DATE_STUB=garbage prints an unusable date.
cat > "$WORK/stubs/date" <<'EOF'
#!/usr/bin/env bash
if [ "${DATE_STUB:-}" = fail ]; then
  exit 1
elif [ "${DATE_STUB:-}" = garbage ]; then
  echo "2026 00 x9"
elif [ "$*" = "-u +%Y %m %d %s" ]; then
  echo "2026 08 09 1786233600"
else
  echo "unexpected date call: $*" >&2
  exit 1
fi
EOF
chmod +x "$WORK/stubs/date"

# run_build <log-file> [env assignments...]
run_build() {
  local log="$1"
  shift
  : > "$log"
  env PATH="$WORK/stubs:$PATH" STUB_LOG="$log" \
    PULS3_FLUTTER_DIR="$WORK/flutter-$(basename "$log")" "$@" \
    bash "$BUILD_SH" > "$log.out" 2>&1
}

script_version="$(sed -n 's/^FLUTTER_VERSION=\([0-9.]*\)$/\1/p' "$BUILD_SH")"

# 1. The script pins the same Flutter version as every CI job.
ci_versions="$(sed -n "s/.*flutter-version: '\([0-9.]*\)'.*/\1/p" "$CI_YML" | sort -u)"
if [ -n "$script_version" ] && [ "$ci_versions" = "$script_version" ]; then
  ok "Flutter version matches CI ($script_version)"
else
  bad "Flutter version matches CI" "script '$script_version', CI '$ci_versions'"
fi

# 2. It clones that version shallowly and builds the release web app in puls3_flutter.
log="$WORK/success"
if run_build "$log"; then
  ok "build exits 0"
else
  bad "build exits 0" "$(cat "$log.out")"
fi
if grep -q -- "git clone https://github.com/flutter/flutter.git -b $script_version --depth 1 " "$log"; then
  ok "clones the pinned Flutter version"
else
  bad "clones the pinned Flutter version" "$(cat "$log")"
fi
if grep -qx "flutter cwd=puls3_flutter build web --release" "$log"; then
  ok "runs flutter build web --release in puls3_flutter"
else
  bad "runs flutter build web --release in puls3_flutter" "$(cat "$log")"
fi

# 3. PULS3_API_URL from the Pages environment becomes a dart-define.
log="$WORK/api-url"
run_build "$log" PULS3_API_URL=https://example.api.serverpod.space/
if grep -qx "flutter cwd=puls3_flutter build web --release --dart-define=PULS3_API_URL=https://example.api.serverpod.space/" "$log"; then
  ok "passes PULS3_API_URL as a dart-define"
else
  bad "passes PULS3_API_URL as a dart-define" "$(cat "$log")"
fi

# 4. PULS3_HIRE from the Pages environment selects the hire backend, and the
#    SEP-10 pins (#136) become dart-defines.
server_key=GBEELNIKCJBWCVR4KYEP4LTLXWGD5MOSLRF32CHFULLMPGNTKBBKHOEG
pins=(
  PULS3_AUTH_SERVER_SIGNING_KEY=$server_key
  PULS3_AUTH_HOME_DOMAIN=example.api.serverpod.space
  PULS3_AUTH_WEB_AUTH_DOMAIN=example.api.serverpod.space
)
log="$WORK/hire"
run_build "$log" PULS3_API_URL=https://example.api.serverpod.space/ PULS3_HIRE=server "${pins[@]}"
if grep -qx "flutter cwd=puls3_flutter build web --release --dart-define=PULS3_API_URL=https://example.api.serverpod.space/ --dart-define=HIRE=server --dart-define=PULS3_AUTH_SERVER_SIGNING_KEY=$server_key --dart-define=PULS3_AUTH_HOME_DOMAIN=example.api.serverpod.space --dart-define=PULS3_AUTH_WEB_AUTH_DOMAIN=example.api.serverpod.space" "$log"; then
  ok "passes PULS3_HIRE and the SEP-10 pins as dart-defines"
else
  bad "passes PULS3_HIRE and the SEP-10 pins as dart-defines" "$(cat "$log")"
fi

# 4a. PULS3_STUDIO=server selects the Studio backend on the same build.
log="$WORK/studio"
run_build "$log" PULS3_API_URL=https://example.api.serverpod.space/ PULS3_HIRE=server PULS3_STUDIO=server "${pins[@]}"
if grep -qx "flutter cwd=puls3_flutter build web --release --dart-define=PULS3_API_URL=https://example.api.serverpod.space/ --dart-define=HIRE=server --dart-define=PULS3_AUTH_SERVER_SIGNING_KEY=$server_key --dart-define=PULS3_AUTH_HOME_DOMAIN=example.api.serverpod.space --dart-define=PULS3_AUTH_WEB_AUTH_DOMAIN=example.api.serverpod.space --dart-define=STUDIO=server" "$log"; then
  ok "passes PULS3_STUDIO as a dart-define"
else
  bad "passes PULS3_STUDIO as a dart-define" "$(cat "$log")"
fi

# 4a-1. The production branch selects the server Studio with no PULS3_STUDIO.
log="$WORK/studio-production"
run_build "$log" CF_PAGES_BRANCH=main "${pins[@]}"
if grep -qx "flutter cwd=puls3_flutter build web --release --dart-define=PULS3_AUTH_SERVER_SIGNING_KEY=$server_key --dart-define=PULS3_AUTH_HOME_DOMAIN=example.api.serverpod.space --dart-define=PULS3_AUTH_WEB_AUTH_DOMAIN=example.api.serverpod.space --dart-define=STUDIO=server" "$log"; then
  ok "the production branch defaults STUDIO to server"
else
  bad "the production branch defaults STUDIO to server" "$(cat "$log")"
fi

# 4a-2. A preview branch keeps the labelled demo.
log="$WORK/studio-preview"
run_build "$log" CF_PAGES_BRANCH=feat/219-live-studio
if grep -qx "flutter cwd=puls3_flutter build web --release" "$log"; then
  ok "a preview branch keeps the demo Studio"
else
  bad "a preview branch keeps the demo Studio" "$(cat "$log")"
fi

# 4a-3. PULS3_STUDIO=demo opts the production branch out.
log="$WORK/studio-demo"
run_build "$log" CF_PAGES_BRANCH=main PULS3_STUDIO=demo
if grep -qx "flutter cwd=puls3_flutter build web --release --dart-define=STUDIO=demo" "$log"; then
  ok "PULS3_STUDIO=demo opts the production branch out"
else
  bad "PULS3_STUDIO=demo opts the production branch out" "$(cat "$log")"
fi

# 4a-4. The production branch still fails closed without the SEP-10 pins.
log="$WORK/studio-production-no-pins"
if run_build "$log" CF_PAGES_BRANCH=main; then
  bad "the production Studio without pins exits non-zero" "exit 0"
elif grep -q '^git' "$log"; then
  bad "the production Studio without pins stops before cloning" "$(cat "$log")"
elif grep -q "needs PULS3_AUTH_SERVER_SIGNING_KEY" "$log.out"; then
  ok "the production Studio without pins fails closed"
else
  bad "the production Studio without pins fails closed" "$(cat "$log.out")"
fi

# 4a-5. A value that is neither server nor demo is refused.
log="$WORK/studio-typo"
if run_build "$log" PULS3_STUDIO=production; then
  bad "an unknown PULS3_STUDIO exits non-zero" "exit 0"
elif grep -q '^git' "$log"; then
  bad "an unknown PULS3_STUDIO stops before cloning" "$(cat "$log")"
elif grep -q "must be 'server' or 'demo'" "$log.out"; then
  ok "an unknown PULS3_STUDIO is refused"
else
  bad "an unknown PULS3_STUDIO is refused" "$(cat "$log.out")"
fi

# 4b. A real-hire build without every SEP-10 pin stops before cloning.
for missing in PULS3_AUTH_SERVER_SIGNING_KEY PULS3_AUTH_HOME_DOMAIN PULS3_AUTH_WEB_AUTH_DOMAIN; do
  log="$WORK/hire-no-$missing"
  kept=()
  for pin in "${pins[@]}"; do
    [ "${pin%%=*}" = "$missing" ] || kept+=("$pin")
  done
  if run_build "$log" PULS3_HIRE=server "${kept[@]}"; then
    bad "PULS3_HIRE=server without $missing exits non-zero" "exit 0"
  elif grep -q '^git' "$log"; then
    bad "PULS3_HIRE=server without $missing stops before cloning" "$(cat "$log")"
  elif grep -q "needs $missing" "$log.out"; then
    ok "PULS3_HIRE=server without $missing fails closed"
  else
    bad "PULS3_HIRE=server without $missing names the variable" "$(cat "$log.out")"
  fi
done

# 4c. A server key that is not a public G… address is refused, unechoed.
log="$WORK/secret-key"
# Seed-shaped, built at run time so the secret scan never sees a literal.
secret="S$(printf 'A%.0s' {1..55})"
if run_build "$log" PULS3_AUTH_SERVER_SIGNING_KEY=$secret; then
  bad "a secret seed as the server key exits non-zero" "exit 0"
elif grep -q "$secret" "$log.out"; then
  bad "a refused server key is never echoed" "$(cat "$log.out")"
else
  ok "a secret seed as the server key is refused without echoing it"
fi

# 4d. A Pages build stamps the CalVer version of ADR-0015 (#431):
#     YYYY.M.D+<short sha> from the UTC date, with no leading zeros, and the
#     UTC epoch seconds as the build number.
sha=6d7686b1c0ffee00000000000000000000000000
log="$WORK/version-pages"
run_build "$log" CF_PAGES_COMMIT_SHA=$sha CF_PAGES_BRANCH=feat/431-version
if grep -qx "flutter cwd=puls3_flutter build web --release --build-name 2026.8.9+6d7686b --build-number 1786233600" "$log"; then
  ok "a Pages build passes the CalVer build name and the epoch build number"
else
  bad "a Pages build passes the CalVer build name and the epoch build number" "$(cat "$log") $(cat "$log.out")"
fi

# 4e. A local build (no CF_PAGES_COMMIT_SHA) keeps the pubspec.yaml version.
if grep -q -- "--build-name\|--build-number" "$WORK/success"; then
  bad "a local build passes no version flags" "$(cat "$WORK/success")"
else
  ok "a local build passes no version flags"
fi

# 4f. A CF_PAGES_COMMIT_SHA that is not a hex SHA never reaches Flutter, and
#     never stops the deploy: the build warns and keeps the pubspec.yaml version.
log="$WORK/version-bad-sha"
if ! run_build "$log" 'CF_PAGES_COMMIT_SHA=main; echo x'; then
  bad "a malformed CF_PAGES_COMMIT_SHA still builds" "$(cat "$log.out")"
elif ! grep -qx "flutter cwd=puls3_flutter build web --release" "$log"; then
  bad "a malformed CF_PAGES_COMMIT_SHA builds without version flags" "$(cat "$log")"
elif ! grep -q "warning: CF_PAGES_COMMIT_SHA is not a hex commit SHA" "$log.out"; then
  bad "a malformed CF_PAGES_COMMIT_SHA is reported" "$(cat "$log.out")"
elif grep -q "echo x" "$log.out"; then
  bad "a malformed CF_PAGES_COMMIT_SHA is never echoed" "$(cat "$log.out")"
else
  ok "a malformed CF_PAGES_COMMIT_SHA warns and builds without version flags"
fi

# 4g. A failing or unusable `date` never stops the deploy either: the build
#     warns and keeps the pubspec.yaml version.
for mode in fail garbage; do
  log="$WORK/version-date-$mode"
  if ! run_build "$log" DATE_STUB=$mode CF_PAGES_COMMIT_SHA=$sha; then
    bad "a $mode date still builds" "$(cat "$log.out")"
  elif ! grep -qx "flutter cwd=puls3_flutter build web --release" "$log"; then
    bad "a $mode date builds without version flags" "$(cat "$log")"
  elif ! grep -q "warning: could not compute the app version" "$log.out"; then
    bad "a $mode date is reported" "$(cat "$log.out")"
  else
    ok "a $mode date warns and builds without version flags"
  fi
done

# 4h. Testnet is the default and adds nothing. Mainnet needs every value, and
#     any other name stops the build before the clone.
log="$WORK/network-testnet"
run_build "$log" PULS3_NETWORK=testnet
if grep -qx "flutter cwd=puls3_flutter build web --release" "$log"; then
  ok "PULS3_NETWORK=testnet is the default build"
else
  bad "PULS3_NETWORK=testnet is the default build" "$(cat "$log")"
fi
mainnet=(PULS3_NETWORK=mainnet PULS3_API_URL=https://api.example/ PULS3_HIRE=server PULS3_STUDIO=server
  PULS3_ESCROW_CONTRACT=CMAIN PULS3_REGISTRATION_ORIGIN=https://app.example PULS3_RPC_URL=https://rpc.example)
mkdir "$WORK/web"
cp "$REPO_ROOT/puls3_flutter/web/index.html" "$REPO_ROOT/puls3_flutter/web/manifest.json" "$WORK/web/"
mainnet+=("PULS3_WEB_OUT=$WORK/web")
# A mainnet server signs with a key of its own.
mainnet_key="G$(printf 'A%.0s' {1..55})"
log="$WORK/network-mainnet"
if run_build "$log" "${mainnet[@]}" "${pins[@]}" "PULS3_AUTH_SERVER_SIGNING_KEY=$mainnet_key" &&
  ! grep -qi testnet "$WORK/web/index.html" "$WORK/web/manifest.json" &&
  grep -q "Payments use real USDC" "$WORK/web/index.html"; then
  ok "a mainnet build does not describe testnet in its static files"
else
  bad "a mainnet build does not describe testnet in its static files" "$(cat "$log.out")"
fi
if grep -q -- "--dart-define=STUDIO=server --dart-define=PULS3_NETWORK=mainnet --dart-define=PULS3_ESCROW_CONTRACT=CMAIN --dart-define=PULS3_REGISTRATION_ORIGIN=https://app.example --dart-define=PULS3_RPC_URL=https://rpc.example$" "$log"; then
  ok "a complete mainnet build passes its values as dart-defines"
else
  bad "a complete mainnet build passes its values as dart-defines" "$(cat "$log")"
fi
log="$WORK/network-public"
if run_build "$log" "${mainnet[@]}" "${pins[@]}" "PULS3_AUTH_SERVER_SIGNING_KEY=$mainnet_key" PULS3_NETWORK=public &&
  grep -q -- "--dart-define=PULS3_NETWORK=mainnet " "$log"; then
  ok "PULS3_NETWORK=public is mainnet, as in the app"
else
  bad "PULS3_NETWORK=public is mainnet, as in the app" "$(cat "$log.out")"
fi
log="$WORK/network-ignored"
if run_build "$log" PULS3_RPC_URL=https://rpc.example && ! grep -q PULS3_RPC_URL "$log" &&
  grep -q "PULS3_RPC_URL is only used with PULS3_NETWORK=mainnet" "$log.out"; then
  ok "a testnet build says that it ignores PULS3_RPC_URL"
else
  bad "a testnet build says that it ignores PULS3_RPC_URL" "$(cat "$log.out")"
fi
testnet_key="$(sed -n "s/^  serverSigningKey: '\(G[A-Z2-7]*\)',/\1/p" "$REPO_ROOT/puls3_sdk_ts/src/network.ts" | head -1)"
if [ -n "$testnet_key" ]; then ok "the SDK pins the testnet signing key"; else bad "the SDK pins the testnet signing key" "not found"; fi
testnet_escrow="$(sed -n "s/^const String testnetEscrowContractAddress =//;s/^ *'\(C[A-Z2-7]*\)';/\1/p" "$REPO_ROOT/puls3_flutter/lib/src/domain/stellar_explorer.dart" | head -1)"
for change in PULS3_NETWORK=mainet PULS3_API_URL= PULS3_HIRE=demo PULS3_STUDIO=demo PULS3_ESCROW_CONTRACT= \
  PULS3_REGISTRATION_ORIGIN= PULS3_RPC_URL= PULS3_RPC_URL=https://soroban-testnet.stellar.org/ \
  "PULS3_ESCROW_CONTRACT=$testnet_escrow" PULS3_AUTH_HOME_DOMAIN=puls3-testnet.api.serverpod.space \
  "PULS3_AUTH_SERVER_SIGNING_KEY=$testnet_key"; do
  log="$WORK/network-${change%%=*}"
  if run_build "$log" "${mainnet[@]}" "${pins[@]}" "PULS3_AUTH_SERVER_SIGNING_KEY=$mainnet_key" "$change"; then
    bad "a mainnet build with $change fails" "exit 0"
  elif grep -q '^flutter\|^git' "$log"; then
    bad "a mainnet build with $change stops before the clone" "$(cat "$log")"
  else
    ok "a mainnet build with $change stops before the clone"
  fi
done

# 5. A failed clone stops the build before Flutter runs.
log="$WORK/clone-fails"
if run_build "$log" GIT_STUB_FAIL=1; then
  bad "failed clone exits non-zero" "exit 0"
else
  ok "failed clone exits non-zero"
fi
if grep -q '^flutter' "$log"; then
  bad "failed clone skips flutter" "$(cat "$log")"
else
  ok "failed clone skips flutter"
fi

echo "passed $PASS, failed $FAIL"
[ "$FAIL" -eq 0 ]
