#!/usr/bin/env bash
# Offline tests for scripts/renew-contract-ttl.sh (#622). No network and no real Stellar CLI:
# a PATH stub stands in for `stellar`.
# Run from anywhere: bash scripts/tests/renew-contract-ttl.test.sh
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT="$HERE/../renew-contract-ttl.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PASS=0
FAIL=0
ok() { PASS=$((PASS + 1)); echo "ok   - $1"; }
bad() { FAIL=$((FAIL + 1)); echo "FAIL - $1 ($2)"; }

mkdir -p "$WORK/bin"
cat >"$WORK/bin/stellar" <<'STUBEOF'
#!/usr/bin/env bash
# Fake stellar CLI. Every call is appended to $STUB_CALLS. $STUB_LEFT/<entry> holds the
# ledgers an entry has left (default 1000000); the code of contract C... is wasm-C...
# Knobs: STUB_FEE, STUB_BALANCE, STUB_FAIL (fails calls that contain it), STUB_NO_EFFECT.
echo "$*" >>"$STUB_CALLS"
if [ -n "${STUB_FAIL:-}" ] && [[ "$*" == *"$STUB_FAIL"* ]]; then exit 1; fi
arg() { local want="$1"; shift; while [ $# -gt 0 ]; do if [ "$1" = "$want" ]; then echo "$2"; return; fi; shift; done; }
left() { cat "$STUB_LEFT/$1" 2>/dev/null || echo 1000000; }
case "$1 $2" in
  "ledger entry")
    case "$4" in
      contract-data)
        id="$(arg --contract "$@")"
        echo '{"entries":[{"val":{"contract_data":{"val":{"contract_instance":{"executable":{"wasm":"wasm-'"$id"'"}}}}},"liveUntilLedgerSeq":'$((5000000 + $(left "$id")))'}],"latestLedger":5000000}'
        ;;
      contract-code)
        echo '{"entries":[{"liveUntilLedgerSeq":'$((5000000 + $(left "$(arg --wasm-hash "$@")")))'}],"latestLedger":5000000}'
        ;;
      account) echo '{"entries":[{"val":{"account":{"balance":"'"${STUB_BALANCE:-90000000000}"'"}}}],"latestLedger":5000000}' ;;
    esac
    ;;
  "contract extend") echo "tx:$(arg --id "$@")$(arg --wasm-hash "$@")" ;;
  "tx simulate" | "tx sign") echo "$3" ;;
  "tx decode") echo '{"tx":{"tx":{"fee":'"${STUB_FEE:-42000000}"'}}}' ;;
  "tx hash") echo "hash" ;;
  "tx send") [ -n "${STUB_NO_EFFECT:-}" ] || echo 1036800 >"$STUB_LEFT/${3#tx:}" ;;
  *) echo "stub: unexpected call $*" >&2; exit 9 ;;
esac
STUBEOF
chmod +x "$WORK/bin/stellar"
export PATH="$WORK/bin:$PATH" STUB_CALLS="$WORK/calls" STUB_LEFT="$WORK/left"
export STELLAR_SIGN_WITH_KEY=STUB-KEY-VALUE

ACCOUNT="G$(printf 'A%.0s' {1..55})"
IDENTITY="$(grep -A1 '"identity_registry": {' "$HERE/../../contracts/deployments/testnet.json" | sed -n 's/.*"contract_id": "\(.*\)".*/\1/p')"
ESCROW="$(grep -A1 '"escrow": {' "$HERE/../../contracts/deployments/testnet.json" | sed -n 's/.*"contract_id": "\(.*\)".*/\1/p')"

fresh() { rm -rf "$WORK/left"; mkdir -p "$WORK/left"; : >"$WORK/calls"; }
run() { # run <label> <expected-code> <command...>
  local label="$1" want="$2" code
  shift 2
  OUT="$("$@" 2>&1)"
  code=$?
  if [ "$code" -eq "$want" ]; then ok "$label"; else bad "$label" "exit $code, want $want: $OUT"; fi
}
says() { if grep -qF -- "$2" <<<"$OUT"; then ok "$1"; else bad "$1" "no '$2' in: $OUT"; fi; }
called() { if [ "$(grep -c -- "$2" "$WORK/calls")" -eq "$3" ]; then ok "$1"; else bad "$1" "$(grep -c -- "$2" "$WORK/calls") calls of '$2', want $3"; fi; }

fresh
run "nothing due: exits 0" 0 bash "$SCRIPT" --account "$ACCOUNT"
called "nothing due: signs nothing" "^tx sign" 0
called "reads the instances of the three contracts, and their code" "entry fetch contract-code" 3

fresh
echo 691200 >"$WORK/left/$ESCROW"
run "at the threshold: not due" 0 bash "$SCRIPT" --account "$ACCOUNT"
called "at the threshold: signs nothing" "^tx sign" 0

fresh
echo 691199 >"$WORK/left/wasm-$ESCROW"
run "code due: renews it" 0 bash "$SCRIPT" --account "$ACCOUNT"
called "code due: extends the code by its hash, to 60 days" "^contract extend --wasm-hash wasm-$ESCROW --ledgers-to-extend 1036800 " 1
called "code due: sends one transaction" "^tx send" 1
says "code due: reports the new lifetime" "renewed: 1036800 ledgers left"

fresh
echo 100 >"$WORK/left/$ESCROW"
run "instance due: renews it" 0 bash "$SCRIPT" --account "$ACCOUNT"
called "instance due: extends the contract" "^contract extend --id $ESCROW " 1

fresh
echo 100 >"$WORK/left/$ESCROW"
run "check only, renewal due: fails" 1 bash "$SCRIPT"
called "check only: signs nothing" "^tx sign" 0
fresh
run "check only, nothing due: exits 0" 0 bash "$SCRIPT"

fresh
run "renew one, nothing due: exits 0" 0 bash "$SCRIPT" --account "$ACCOUNT" --renew-one
called "renew one: extends the Identity Registry" "^contract extend --id $IDENTITY " 1
called "renew one: sends one transaction" "^tx send" 1
says "renew one: reports the new lifetime" "renewed: 1036800 ledgers left"

fresh
echo 100 >"$WORK/left/$IDENTITY"
run "renew one, already due: exits 0" 0 bash "$SCRIPT" --account "$ACCOUNT" --renew-one
called "renew one, already due: sends one transaction" "^tx send" 1

fresh
run "renew one, with a key that cannot sign: fails" 1 env STUB_FAIL="tx sign" bash "$SCRIPT" --account "$ACCOUNT" --renew-one
fresh
run "renew one, without an account: refused" 1 bash "$SCRIPT" --renew-one
called "renew one, without an account: calls nothing" "" 0

fresh
echo 100 >"$WORK/left/$ESCROW"
run "a fee at the limit is paid" 0 env STUB_FEE=300000000 bash "$SCRIPT" --account "$ACCOUNT"
fresh
echo 100 >"$WORK/left/$ESCROW"
run "a fee above the limit: fails" 1 env STUB_FEE=300000001 bash "$SCRIPT" --account "$ACCOUNT"
called "a fee above the limit: signs nothing" "^tx sign" 0

fresh
echo 100 >"$WORK/left/$ESCROW"
echo 100 >"$WORK/left/wasm-$ESCROW"
run "one renewal fails: fails" 1 env STUB_FAIL="tx send tx:$ESCROW" bash "$SCRIPT" --account "$ACCOUNT"
says "one renewal fails: the other one is still done" "renewed: 1036800 ledgers left"

fresh
echo 100 >"$WORK/left/$ESCROW"
run "sent without effect: fails" 1 env STUB_NO_EFFECT=1 bash "$SCRIPT" --account "$ACCOUNT"

fresh
run "a read that fails: fails" 1 env STUB_FAIL="fetch contract-code" bash "$SCRIPT" --account "$ACCOUNT"
run "low balance: fails" 1 env STUB_BALANCE=999999999 bash "$SCRIPT" --account "$ACCOUNT"
says "low balance: says so" "low on XLM"
run "balance at the minimum: exits 0" 0 env STUB_BALANCE=1000000000 bash "$SCRIPT" --account "$ACCOUNT"

fresh
echo 100 >"$WORK/left/$ESCROW"
run "another network in the shell is ignored" 0 env STELLAR_NETWORK=mainnet bash "$SCRIPT" --account "$ACCOUNT"
called "every network call names testnet" "mainnet" 0
if grep -qF STUB-KEY-VALUE "$WORK/calls" || grep -qF STUB-KEY-VALUE <<<"$OUT"; then
  bad "the key is never printed nor passed as an argument" "found"
else
  ok "the key is never printed nor passed as an argument"
fi

run "a secret as --account is refused" 1 bash "$SCRIPT" --account "S$(printf 'A%.0s' {1..55})"
run "an unknown option is refused" 1 bash "$SCRIPT" --mainnet

echo
echo "$PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
