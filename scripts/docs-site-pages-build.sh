#!/usr/bin/env bash
# Build command for the Cloudflare Pages project of the docs site (#492).
#
# Pages runs this from the repository root and publishes docs-site/build. Until
# docs.puls3.org resolves, set PULS3_DOCS_URL in the Pages project to its
# pages.dev hostname so canonical links and the sitemaps point to it.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../docs-site"

url="${PULS3_DOCS_URL:-}"
if [ -n "$url" ] && ! [[ "$url" =~ ^https://[A-Za-z0-9.-]+/?$ ]]; then
  echo "PULS3_DOCS_URL must be an https origin." >&2
  exit 1
fi

[ -d node_modules ] || npm ci
npm run build
