#!/usr/bin/env bash
# Keeps the puls3 testnet contracts from expiring, so no user pays their rent (#622).
#
# The contracts renew themselves when fewer than 30 days are left, and whoever calls them
# next pays for it. This script renews the instance and the code of each contract earlier.
# docs/operations/contract-rent.md explains the numbers.
#
# Usage:
#   scripts/renew-contract-ttl.sh                    only checks; signs and sends nothing
#   scripts/renew-contract-ttl.sh --account <G...>   renews what is due, paid by that account
#   scripts/renew-contract-ttl.sh --account <G...> --renew-one
#                                                    also renews one instance that is not due,
#                                                    to prove that the key works
#
# To renew, the Stellar CLI reads the signing key from STELLAR_SIGN_WITH_KEY: the name of a
# CLI identity, or the secret in GitHub Actions. This script never reads or prints it.
#
# Exit codes: 0 nothing is due, or everything due was renewed; 1 something is due and was
# not renewed, a read failed, or the account is low on XLM.
set -euo pipefail

NETWORK=testnet
RENEW_BELOW=691200    # ledgers, about 40 days: 10 days before the contracts' own threshold
EXTEND_TO=1036800     # ledgers, about 60 days: the contracts' own TTL_BUMP
MAX_FEE=300000000     # stroops per renewal (30 XLM)
MIN_BALANCE=1000000000 # stroops (100 XLM), about three renewals of the three contracts
LEDGERS_PER_DAY=17280

usage() { echo "Usage: scripts/renew-contract-ttl.sh [--account <G...> [--renew-one]]" >&2; }

ACCOUNT=""
RENEW_ONE=""
while [ $# -gt 0 ]; do
  case "$1" in
    --account)
      if [ $# -lt 2 ] || ! [[ "$2" =~ ^G[A-Z2-7]{55}$ ]]; then
        echo "error: --account needs a public key (G...)." >&2
        exit 1
      fi
      ACCOUNT="$2"
      shift 2
      ;;
    --renew-one) RENEW_ONE=identity_registry; shift ;;
    -h | --help) usage; exit 0 ;;
    *) usage; exit 1 ;;
  esac
done
if [ -n "$RENEW_ONE" ] && [ -z "$ACCOUNT" ]; then
  echo "error: --renew-one needs --account." >&2
  exit 1
fi

# The network is fixed here: a value left in the shell must not point this elsewhere.
unset STELLAR_NETWORK STELLAR_RPC_URL STELLAR_NETWORK_PASSPHRASE STELLAR_RPC_HEADERS

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RECORD="$REPO_ROOT/contracts/deployments/testnet.json"

PY=""
for candidate in python3 python; do
  if "$candidate" -c "" >/dev/null 2>&1; then PY="$candidate"; break; fi
done
[ -n "$PY" ] || { echo "error: python3 or python is required." >&2; exit 1; }
command -v stellar >/dev/null || { echo "error: the Stellar CLI is required." >&2; exit 1; }

# json <expression>: evaluates it on the JSON of stdin, as `d`.
json() { "$PY" -c "import json, sys; d = json.load(sys.stdin); print($1)" | tr -d '\r'; }

# fetch instance|code <id>: the ledger entry, as JSON.
fetch() {
  if [ "$1" = instance ]; then
    stellar ledger entry fetch contract-data --contract "$2" --instance --network "$NETWORK"
  else
    stellar ledger entry fetch contract-code --wasm-hash "$2" --network "$NETWORK"
  fi
}

ledgers_left() { fetch "$1" "$2" | json 'd["entries"][0]["liveUntilLedgerSeq"] - d["latestLedger"]'; }

# renew instance|code <id>: simulates the renewal, checks its fee, then signs and sends it.
renew() {
  local target=(--id "$2") unsigned prepared fee signed left
  [ "$1" = instance ] || target=(--wasm-hash "$2")
  unsigned="$(stellar contract extend "${target[@]}" --ledgers-to-extend "$EXTEND_TO" \
    --source-account "$ACCOUNT" --network "$NETWORK" --build-only)" || return 1
  prepared="$(stellar tx simulate "$unsigned" --source-account "$ACCOUNT" --network "$NETWORK")" || return 1
  fee="$(stellar tx decode "$prepared" | json 'd["tx"]["tx"]["fee"]')" || return 1
  if ! [[ "$fee" =~ ^[0-9]+$ ]] || [ "$fee" -gt "$MAX_FEE" ]; then
    echo "  error: the fee ($fee stroops) is above the limit of $MAX_FEE; nothing was signed." >&2
    return 1
  fi
  signed="$(stellar tx sign "$prepared" --network "$NETWORK")" || return 1
  echo "  renewing for at most $fee stroops, tx $(stellar tx hash "$signed" --network "$NETWORK")"
  stellar tx send "$signed" --network "$NETWORK" >/dev/null || return 1
  left="$(ledgers_left "$1" "$2")" || return 1
  if [ "$left" -lt "$RENEW_BELOW" ]; then
    echo "  error: only $left ledgers are left after the renewal." >&2
    return 1
  fi
  echo "  renewed: $left ledgers left (about $((left / LEDGERS_PER_DAY)) days)"
}

FAILED=0

# check <name> instance|code <id>
check() {
  local left
  if ! left="$(ledgers_left "$2" "$3")" || ! [[ "$left" =~ ^-?[0-9]+$ ]]; then
    echo "error: could not read the $2 of $1." >&2
    FAILED=1
    return
  fi
  echo "$1 $2: $left ledgers left (about $((left / LEDGERS_PER_DAY)) days)"
  if [ "$left" -ge "$RENEW_BELOW" ]; then
    [ "$1 $2" = "$RENEW_ONE instance" ] || return 0
    echo "  not due: renewed to prove that the key works"
  fi
  if [ -z "$ACCOUNT" ]; then
    echo "  error: the renewal is due, and no --account was given." >&2
    FAILED=1
  elif ! renew "$2" "$3"; then
    echo "  error: the $2 of $1 was not renewed." >&2
    FAILED=1
  fi
}

for name in identity_registry reputation_registry escrow; do
  contract="$(json "d['$name']['contract_id']" <"$RECORD")"
  check "$name" instance "$contract"
  # The hash comes from the chain: an upgrade changes it before the record does.
  if wasm="$(fetch instance "$contract" |
    json 'd["entries"][0]["val"]["contract_data"]["val"]["contract_instance"]["executable"]["wasm"]')"; then
    check "$name" code "$wasm"
  else
    echo "error: could not read the code hash of $name." >&2
    FAILED=1
  fi
done

if [ -n "$ACCOUNT" ]; then
  if balance="$(stellar ledger entry fetch account --account "$ACCOUNT" --network "$NETWORK" |
    json 'd["entries"][0]["val"]["account"]["balance"]')" && [[ "$balance" =~ ^[0-9]+$ ]]; then
    echo "account balance: $balance stroops"
    if [ "$balance" -lt "$MIN_BALANCE" ]; then
      echo "error: the account is low on XLM (below $MIN_BALANCE stroops). Fund it again." >&2
      FAILED=1
    fi
  else
    echo "error: could not read the balance of $ACCOUNT." >&2
    FAILED=1
  fi
fi

exit "$FAILED"
