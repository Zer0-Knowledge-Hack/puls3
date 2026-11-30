#!/usr/bin/env bash
# Offline tests for the build provenance of scripts/deploy-testnet.sh (ADR-0015, SEP-55).
# No network, no real Stellar CLI or git history: PATH stubs stand in for `stellar` and `git`.
# Run from anywhere: bash scripts/tests/registry-deploy.test.sh
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$HERE/../.." && pwd)"
SCRIPT="$REPO_ROOT/scripts/deploy-testnet.sh"

PY=""
for candidate in python3 python; do
  if "$candidate" -c "" >/dev/null 2>&1; then PY="$candidate"; break; fi
done
if [ -z "$PY" ]; then
  echo "error: python3 or python is required to read the record." >&2
  exit 2
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PASS=0
FAIL=0
ok() { PASS=$((PASS + 1)); echo "ok   - $1"; }
bad() { FAIL=$((FAIL + 1)); echo "FAIL - $1 ($2)"; }

STUB_DIR="$WORK/bin"
mkdir -p "$STUB_DIR"
cat >"$STUB_DIR/stellar" <<'STUBEOF'
#!/usr/bin/env bash
# Fake stellar CLI: every call is appended to $STUB_CALLS.
echo "$*" >>"$STUB_CALLS"
arg() { local want="$1"; shift; while [ $# -gt 0 ]; do if [ "$1" = "$want" ]; then echo "$2"; return; fi; shift; done; }
case "$1 $2" in
  "keys address") echo "GADMIN" ;;
  "contract build")
    pkg="$(arg --package "$@")"
    mkdir -p "$CARGO_TARGET_DIR/wasm32v1-none/release"
    printf 'built-%s-wasm' "$pkg" >"$CARGO_TARGET_DIR/wasm32v1-none/release/$(echo "$pkg" | tr - _).wasm"
    ;;
  "contract deploy") echo "CREGISTRYNEW" ;;
  *) echo "stub: unexpected call $*" >&2; exit 9 ;;
esac
STUBEOF
cat >"$STUB_DIR/git" <<'STUBEOF'
#!/usr/bin/env bash
# Fake git. Env knobs: STUB_GIT_SHA, STUB_GIT_DIRTY.
echo "git $*" >>"$STUB_CALLS"
[ "$1" != "-C" ] || shift 2
case "$1" in
  rev-parse) echo "${STUB_GIT_SHA:-4444444444444444444444444444444444444444}" ;;
  status) [ -z "${STUB_GIT_DIRTY:-}" ] || echo " M contracts/contracts/identity-registry/src/lib.rs" ;;
  show) printf '[package]\nname = "identity-registry"\nversion = "0.1.0"\n\n[dependencies]\nsoroban-sdk = { version = "9.9.9" }\n' ;;
  *) echo "stub git: unexpected $*" >&2; exit 9 ;;
esac
STUBEOF
chmod +x "$STUB_DIR/stellar" "$STUB_DIR/git"

export PATH="$STUB_DIR:$PATH" STUB_CALLS="$WORK/calls" CARGO_TARGET_DIR="$WORK/target"
export DEPLOY_RECORD_FILE="$WORK/record.json" STELLAR_ACCOUNT=admin
unset STELLAR_NETWORK

fresh_env() { rm -rf "$WORK/target" "$WORK/record.json"; : >"$WORK/calls"; }

expect_exit() { # expect_exit <label> <expected-code> <command...>
  local label="$1" want="$2"
  shift 2
  LAST_OUT="$("$@" 2>&1)"
  local code=$?
  if [ "$code" -eq "$want" ]; then ok "$label"; else bad "$label" "exit $code, want $want: $LAST_OUT"; fi
}
expect_call() { if grep -q -- "$2" "$WORK/calls"; then ok "$1"; else bad "$1" "no call matching '$2'"; fi; }
expect_no_call() { if grep -q -- "$2" "$WORK/calls"; then bad "$1" "unexpected call matching '$2'"; else ok "$1"; fi; }
expect_out() { case "$LAST_OUT" in *"$2"*) ok "$1" ;; *) bad "$1" "output lacks '$2': $LAST_OUT" ;; esac; }
expect_json() { # expect_json <label> <python-expression over d> <expected>
  local got
  got="$("$PY" -c "import json,sys;d=json.load(open(sys.argv[1]));print($2)" "$WORK/record.json" 2>&1 | tr -d '\r')"
  if [ "$got" = "$3" ]; then ok "$1"; else bad "$1" "got '$got', want '$3'"; fi
}

echo "# provenance of the identity registry build"
fresh_env
expect_exit "deploy exits 0" 0 bash "$SCRIPT"
expect_call "build embeds source_repo" "^contract build --package identity-registry .*--meta source_repo=github:Zer0-Knowledge-Hack/puls3"
expect_call "build embeds the HEAD commit as revision" "^contract build .*--meta revision=4444444444444444444444444444444444444444"
expect_call "deploys the built wasm" "^contract deploy --wasm $WORK/target/wasm32v1-none/release/identity_registry.wasm"
expect_json "record: git_commit is HEAD" "d['identity_registry']['git_commit']" "4444444444444444444444444444444444444444"
expect_json "record: crate_version is the [package] version, not a dependency's" "d['identity_registry']['crate_version']" "0.1.0"
expect_json "record: wasm hash is the built wasm's" "d['identity_registry']['wasm_hash_sha256']" "$(printf 'built-identity-registry-wasm' | sha256sum | awk '{print $1}')"
expect_json "record: contract id kept" "d['identity_registry']['contract_id']" "CREGISTRYNEW"
expect_out "prints the annotated tag to create" "git tag -a contracts/identity-registry-v0.1.0-testnet 4444444444444444444444444444444444444444 -m"

echo "# uncommitted contract changes"
fresh_env
expect_exit "uncommitted contract changes exit 1" 1 env STUB_GIT_DIRTY=1 bash "$SCRIPT"
expect_out "uncommitted changes message" "uncommitted changes"
expect_no_call "no build" "^contract build"
expect_no_call "no deploy" "^contract deploy"
if [ -e "$WORK/record.json" ]; then bad "no record written" "record exists"; else ok "no record written"; fi

echo
echo "passed: $PASS, failed: $FAIL"
[ "$FAIL" -eq 0 ]
