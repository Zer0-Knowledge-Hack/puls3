#!/usr/bin/env bash
# Build of the docs site (#492), run from the repository root by CI and by
# .github/workflows/deploy-docs.yml, which publishes docs-site/build.
# PULS3_DOCS_URL is the origin of canonical links and the sitemaps; it defaults
# to https://docs.puls3.org.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../docs-site"

url="${PULS3_DOCS_URL:-}"
if [ -n "$url" ] && ! [[ "$url" =~ ^https://[A-Za-z0-9.-]+/?$ ]]; then
  echo "PULS3_DOCS_URL must be an https origin." >&2
  exit 1
fi

[ -d node_modules ] || npm ci
npm run build
