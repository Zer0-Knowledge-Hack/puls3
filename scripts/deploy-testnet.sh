#!/usr/bin/env bash
# Builds and deploys the Identity Registry (#13) to Stellar testnet (#15).
# Writes contracts/deployments/testnet.json on success and prints the explorer URL.
#
# Usage:
#   scripts/deploy-testnet.sh [<stellar-identity>]
#
# The deploy identity comes from the first positional argument or $STELLAR_ACCOUNT.
#
# Env:
#   DEPLOY_RECORD_FILE  deployment record (default: contracts/deployments/testnet.json)
#   CARGO_TARGET_DIR    where the build writes the wasm (default: contracts/target)
#
# Provenance (ADR-0015): the build embeds `--meta source_repo=... --meta revision=<HEAD>` and
# refuses uncommitted changes under contracts/; the record gets `crate_version` and
# `git_commit` next to `wasm_hash_sha256`.
# Reputation Registry (#14) is NOT deployed here; testnet.json reserves a null slot for it.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONTRACTS_DIR="$REPO_ROOT/contracts"
DEPLOYMENTS_DIR="$CONTRACTS_DIR/deployments"
RECORD_FILE="${DEPLOY_RECORD_FILE:-$DEPLOYMENTS_DIR/testnet.json}"
TARGET_DIR="${CARGO_TARGET_DIR:-$CONTRACTS_DIR/target}"
# shellcheck source=lib/contract-provenance.sh
. "$REPO_ROOT/scripts/lib/contract-provenance.sh"

IDENTITY="${1:-${STELLAR_ACCOUNT:-}}"
if [ -z "$IDENTITY" ]; then
  echo "error: deploy identity is missing." >&2
  echo "Provide it as the first argument or set STELLAR_ACCOUNT to a Stellar CLI identity." >&2
  echo "Example: scripts/deploy-testnet.sh my-testnet-key" >&2
  exit 1
fi

NETWORK="${STELLAR_NETWORK:-testnet}"
if [ "$NETWORK" != "testnet" ]; then
  echo "error: this script only deploys to 'testnet' (got '$NETWORK')." >&2
  echo "Unset STELLAR_NETWORK or set it to 'testnet'." >&2
  exit 1
fi

REGISTRY_NAME="${REGISTRY_NAME:-Puls3 Agent}"
REGISTRY_SYMBOL="${REGISTRY_SYMBOL:-P3AGENT}"

command -v stellar >/dev/null 2>&1 || {
  echo "error: 'stellar' CLI not found. Install it first (see contracts/README.md Prerequisites)." >&2
  exit 1
}

# Check that the interpreter really runs: on Windows, `python3` can be a
# Microsoft Store alias that exists on PATH but only prints an install prompt.
JSON_RT=""
for candidate in python3 python; do
  if "$candidate" -c "" >/dev/null 2>&1; then
    JSON_RT="python"
    PY="$candidate"
    break
  fi
done
if [ -n "$JSON_RT" ]; then
  :
elif command -v node >/dev/null 2>&1; then
  JSON_RT="node"
else
  echo "error: neither 'python3' nor 'node' found; one is required to write $RECORD_FILE as JSON." >&2
  exit 1
fi

GIT_COMMIT="$(provenance_commit "$REPO_ROOT")" || exit 1
CRATE_VERSION="$(crate_version_at "$REPO_ROOT" "$GIT_COMMIT" identity-registry)" || exit 1

echo "Building identity-registry $CRATE_VERSION at $GIT_COMMIT..."
(
  cd "$CONTRACTS_DIR"
  # shellcheck disable=SC2046 # one meta argument per line, none with spaces
  stellar contract build --package identity-registry $(provenance_build_meta "$GIT_COMMIT")
)

WASM="$TARGET_DIR/wasm32v1-none/release/identity_registry.wasm"
if [ ! -f "$WASM" ]; then
  echo "error: expected WASM artifact not found at $WASM after build." >&2
  exit 1
fi

ADMIN_ADDRESS="$(stellar keys address "$IDENTITY" 2>/dev/null || true)"
if [ -z "$ADMIN_ADDRESS" ]; then
  echo "error: Stellar identity '$IDENTITY' does not exist or has no address." >&2
  echo "Create and fund it first: stellar keys generate $IDENTITY --fund --network $NETWORK" >&2
  exit 1
fi

echo "Deploying identity-registry to $NETWORK as $IDENTITY ($ADMIN_ADDRESS)..."
CONTRACT_ID="$(stellar contract deploy \
  --wasm "$WASM" \
  --source-account "$IDENTITY" \
  --network "$NETWORK" \
  -- \
  --owner "$ADMIN_ADDRESS" \
  --name "$REGISTRY_NAME" \
  --symbol "$REGISTRY_SYMBOL")"
CONTRACT_ID="$(echo "$CONTRACT_ID" | tr -d '[:space:]')"
if [ -z "$CONTRACT_ID" ]; then
  echo "error: 'stellar contract deploy' printed no contract ID." >&2
  exit 1
fi

WASM_HASH="$(sha256sum "$WASM" | awk '{print $1}')"
DEPLOYED_AT="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
SOROBAN_SDK="$(grep -E '^soroban-sdk *= *"' "$CONTRACTS_DIR/Cargo.toml" | head -n 1 | sed -E 's/.*"([^"]+)".*/\1/')"
if [ -z "$SOROBAN_SDK" ]; then
  echo "error: could not read soroban-sdk version from contracts/Cargo.toml." >&2
  exit 1
fi

mkdir -p "$(dirname "$RECORD_FILE")"
TMP_FILE="$(mktemp "$(dirname "$RECORD_FILE")/.testnet.json.XXXXXX")"
trap 'rm -f "$TMP_FILE"' EXIT

if [ "$JSON_RT" = "python" ]; then
  "$PY" -c '
import json, sys
network, deployed_at, deployer, sdk, contract_id, wasm_hash, name, symbol, version, commit, out_path = sys.argv[1:12]
record = {
    "network": network,
    "deployed_at_utc": deployed_at,
    "deployer": deployer,
    "soroban_sdk": sdk,
    "identity_registry": {
        "contract_id": contract_id,
        "wasm_hash_sha256": wasm_hash,
        "crate_version": version,
        "git_commit": commit,
        "constructor": {"owner": deployer, "name": name, "symbol": symbol},
    },
    "reputation_registry": None,
}
with open(out_path, "w", encoding="utf-8") as f:
    json.dump(record, f, indent=2)
    f.write("\n")
' "$NETWORK" "$DEPLOYED_AT" "$ADMIN_ADDRESS" "$SOROBAN_SDK" "$CONTRACT_ID" "$WASM_HASH" "$REGISTRY_NAME" "$REGISTRY_SYMBOL" "$CRATE_VERSION" "$GIT_COMMIT" "$TMP_FILE"
else
  node -e '
const fs = require("fs");
const [, , network, deployedAt, deployer, sdk, contractId, wasmHash, name, symbol, version, commit, outPath] = process.argv;
const record = {
  network,
  deployed_at_utc: deployedAt,
  deployer,
  soroban_sdk: sdk,
  identity_registry: {
    contract_id: contractId,
    wasm_hash_sha256: wasmHash,
    crate_version: version,
    git_commit: commit,
    constructor: { owner: deployer, name, symbol },
  },
  reputation_registry: null,
};
fs.writeFileSync(outPath, JSON.stringify(record, null, 2) + "\n");
' "$NETWORK" "$DEPLOYED_AT" "$ADMIN_ADDRESS" "$SOROBAN_SDK" "$CONTRACT_ID" "$WASM_HASH" "$REGISTRY_NAME" "$REGISTRY_SYMBOL" "$CRATE_VERSION" "$GIT_COMMIT" "$TMP_FILE"
fi

mv -f "$TMP_FILE" "$RECORD_FILE"
trap - EXIT

echo "Deployment recorded in $RECORD_FILE"
echo "identity-registry $CRATE_VERSION built from $GIT_COMMIT"
echo "  tag it: git tag -a contracts/identity-registry-v$CRATE_VERSION-$NETWORK $GIT_COMMIT -m \"identity-registry $CRATE_VERSION on $NETWORK: contract $CONTRACT_ID, wasm sha256 $WASM_HASH\""
echo "Explorer: https://stellar.expert/explorer/${NETWORK}/contract/${CONTRACT_ID}"
