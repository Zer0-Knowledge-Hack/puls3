#!/usr/bin/env bash
# Rewrites the testnet status in the static files of a mainnet web build: link
# previews and search engines read them without running the app.
# Usage: scripts/mainnet-web-text.sh <build dir>
set -euo pipefail

for file in "$1/index.html" "$1/manifest.json"; do
  sed -i.bak \
    -e 's/ Now on testnet\./ Payments use USDC on Stellar./g' \
    -e 's/puls3 runs on the Stellar testnet and uses test USDC\. It does not move real money yet\./puls3 runs on the Stellar public network. Payments use real USDC./' \
    "$file"
  rm "$file.bak"
  # A new testnet text must be added above, not published on mainnet.
  if grep -qiE 'testnet|test USDC|real money yet' "$file"; then
    echo "$file still describes testnet; update scripts/mainnet-web-text.sh." >&2
    exit 1
  fi
done
