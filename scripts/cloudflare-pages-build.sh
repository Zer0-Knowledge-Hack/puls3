#!/usr/bin/env bash
# Build command for the Cloudflare Pages project `puls3`.
#
# Pages runs this from the repository root. It installs the Flutter version
# pinned for this branch and builds the web app into puls3_flutter/build/web
# (the Pages output directory). Keep FLUTTER_VERSION in sync with the
# `flutter-version` in .github/actions/setup-flutter/action.yml; the test
# scripts/tests/cloudflare-pages-build.test.sh fails when they drift.
set -euo pipefail

FLUTTER_VERSION=3.44.4

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FLUTTER_DIR="${PULS3_FLUTTER_DIR:-$REPO_ROOT/flutter}"

# The production branch runs the real Studio. Preview branches and local
# builds keep the labelled demo unless PULS3_STUDIO is set explicitly.
studio="${PULS3_STUDIO:-}"
if [ -z "$studio" ] && [ "${CF_PAGES_BRANCH:-}" = main ]; then
  studio=server
fi
case "$studio" in
  '' | demo | server) ;;
  *)
    echo "PULS3_STUDIO must be 'server' or 'demo'." >&2
    exit 1
    ;;
esac

# The SEP-10 values the app checks every sign-in challenge against (#136).
# A static Pages build has no server-published config.json `auth`, so the
# Pages project pins them. All three are public; the key is the server's
# `G…` account, never its secret.
auth_vars=(PULS3_AUTH_SERVER_SIGNING_KEY PULS3_AUTH_HOME_DOMAIN PULS3_AUTH_WEB_AUTH_DOMAIN)
if [ -n "${PULS3_AUTH_SERVER_SIGNING_KEY:-}" ] &&
  ! [[ "$PULS3_AUTH_SERVER_SIGNING_KEY" =~ ^G[A-Z2-7]{55}$ ]]; then
  # The value is never echoed: it might be a secret seed.
  echo "PULS3_AUTH_SERVER_SIGNING_KEY must be the server's public G… address." >&2
  exit 1
fi
# A real hire or Studio signs in with the wallet, so it must not run with
# unpinned challenge checks.
if [ "${PULS3_HIRE:-}" = server ] || [ "$studio" = server ]; then
  for name in "${auth_vars[@]}"; do
    if [ -z "${!name:-}" ]; then
      echo "PULS3_HIRE=server or the server Studio needs $name (see puls3_server/README.md)." >&2
      exit 1
    fi
  done
fi

# The network the app works on, testnet by default. A mainnet build moves real
# USDC, so it must name everything the app needs: the app would refuse to start
# with a missing or testnet value (puls3_flutter/lib/src/domain/puls3_network.dart).
network="${PULS3_NETWORK:-testnet}"
# The app takes both names.
if [ "$network" = public ]; then network=mainnet; fi
# The public key of the testnet server, as the TypeScript SDK pins it.
TESTNET_SIGNING_KEY=GBEELNIKCJBWCVR4KYEP4LTLXWGD5MOSLRF32CHFULLMPGNTKBBKHOEG
mainnet_vars=(PULS3_ESCROW_CONTRACT PULS3_REGISTRATION_ORIGIN PULS3_RPC_URL)
case "$network" in
  testnet)
    for name in "${mainnet_vars[@]}"; do
      if [ -n "${!name:-}" ]; then
        echo "warning: $name is only used with PULS3_NETWORK=mainnet; this testnet build ignores it." >&2
      fi
    done
    ;;
  mainnet)
    if [ "${PULS3_HIRE:-}" != server ] || [ "$studio" != server ]; then
      echo "PULS3_NETWORK=mainnet needs PULS3_HIRE=server and PULS3_STUDIO=server." >&2
      exit 1
    fi
    for name in PULS3_API_URL "${mainnet_vars[@]}" "${auth_vars[@]}"; do
      if [ -z "${!name:-}" ]; then
        echo "PULS3_NETWORK=mainnet needs $name." >&2
        exit 1
      fi
      # The app refuses these too, but only after the deploy.
      if [[ "${!name,,}" == *testnet* ]]; then
        echo "PULS3_NETWORK=mainnet got a testnet $name." >&2
        exit 1
      fi
    done
    if [ "$PULS3_AUTH_SERVER_SIGNING_KEY" = "$TESTNET_SIGNING_KEY" ]; then
      echo "PULS3_NETWORK=mainnet got a testnet PULS3_AUTH_SERVER_SIGNING_KEY." >&2
      exit 1
    fi
    if grep -qF "\"$PULS3_ESCROW_CONTRACT\"" "$REPO_ROOT/contracts/deployments/testnet.json"; then
      echo "PULS3_NETWORK=mainnet got a testnet PULS3_ESCROW_CONTRACT." >&2
      exit 1
    fi
    ;;
  *)
    echo "PULS3_NETWORK must be 'testnet' or 'mainnet'." >&2
    exit 1
    ;;
esac

# The app version (ADR-0015, decision 1): CalVer YYYY.M.D+<short sha> from the
# UTC build date, with no leading zeros, so it stays valid SemVer. Pages has no
# run counter, so the build number is the UTC build time in seconds since the
# epoch, which only grows. A local build (no CF_PAGES_COMMIT_SHA) keeps the
# pubspec.yaml version. The version is metadata, so it never stops a deploy:
# a malformed SHA (not echoed) or a date that cannot be read is reported, and
# the build keeps the pubspec.yaml version.
build_name=''
build_number=''

# stamp_version <sha>: sets build_name and build_number, or returns 1 and sets
# neither. Every value is checked before it is used.
stamp_version() {
  local now year month day epoch name
  # One date call, so the date and the build number cannot straddle midnight.
  now="$(date -u '+%Y %m %d %s')" || return 1
  read -r year month day epoch <<< "$now"
  [[ "$year" =~ ^[0-9]{4}$ && "$month" =~ ^[0-9]{2}$ &&
    "$day" =~ ^[0-9]{2}$ && "$epoch" =~ ^[0-9]{1,10}$ ]] || return 1
  # 10# reads "08" and "09" as decimal, not as invalid octal.
  name="$year.$((10#$month)).$((10#$day))+${1:0:7}"
  [[ "$name" =~ ^[0-9]{4}\.[1-9][0-9]?\.[1-9][0-9]?\+[0-9a-f]{7}$ ]] || return 1
  build_name="$name"
  build_number="$epoch"
}

if [ -n "${CF_PAGES_COMMIT_SHA:-}" ]; then
  if ! [[ "$CF_PAGES_COMMIT_SHA" =~ ^[0-9a-f]{7,40}$ ]]; then
    echo "warning: CF_PAGES_COMMIT_SHA is not a hex commit SHA; building with the pubspec.yaml version." >&2
  elif ! stamp_version "$CF_PAGES_COMMIT_SHA"; then
    echo "warning: could not compute the app version from the build date; building with the pubspec.yaml version." >&2
  fi
fi

git clone https://github.com/flutter/flutter.git -b "$FLUTTER_VERSION" --depth 1 "$FLUTTER_DIR"
export PATH="$FLUTTER_DIR/bin:$PATH"

build_args=(--release)
if [ -n "$build_name" ]; then
  build_args+=(--build-name "$build_name" --build-number "$build_number")
fi
# Set PULS3_API_URL in the Pages project environment to point the app at the
# deployed server (see puls3_server/README.md).
if [ -n "${PULS3_API_URL:-}" ]; then
  build_args+=("--dart-define=PULS3_API_URL=$PULS3_API_URL")
fi
# Set PULS3_HIRE=server once the server accepts wallet sessions, so hires
# move real testnet USDC through the escrow. Unset keeps the labelled demo.
if [ -n "${PULS3_HIRE:-}" ]; then
  build_args+=("--dart-define=HIRE=$PULS3_HIRE")
fi
for name in "${auth_vars[@]}"; do
  if [ -n "${!name:-}" ]; then
    build_args+=("--dart-define=$name=${!name}")
  fi
done
# The public Studio saves, test-runs and deploys for real on the production
# branch. PULS3_STUDIO=demo opts a production build out; preview branches
# keep the labelled demo.
if [ -n "$studio" ]; then
  build_args+=("--dart-define=STUDIO=$studio")
fi
if [ "$network" = mainnet ]; then
  build_args+=("--dart-define=PULS3_NETWORK=mainnet")
  for name in "${mainnet_vars[@]}"; do
    build_args+=("--dart-define=$name=${!name}")
  done
fi

cd "$REPO_ROOT/puls3_flutter"
flutter build web "${build_args[@]}"
if [ "$network" = mainnet ]; then
  bash "$REPO_ROOT/scripts/mainnet-web-text.sh" "${PULS3_WEB_OUT:-build/web}"
fi
