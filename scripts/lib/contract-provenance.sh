# Build provenance for the Soroban deploy scripts (ADR-0015, SEP-55).
# Sourced by scripts/deploy-testnet.sh and scripts/deploy-escrow-testnet.sh; not run on its own.
#
# Every deployed WASM must be reproducible from a commit: the build embeds the commit as
# SEP-55 meta (`source_repo`, `revision`), and the deployment record stores `crate_version`
# and `git_commit` next to `wasm_hash_sha256`.

PROVENANCE_SOURCE_REPO="github:Zer0-Knowledge-Hack/puls3"

# provenance_commit <repo-root>: prints the full HEAD commit. Fails when the contract
# sources have uncommitted changes, because that WASM could not be rebuilt from the commit.
# The deployment records under contracts/deployments/ are written by the scripts themselves
# and do not count.
provenance_commit() {
  local root="$1" dirty commit
  dirty="$(git -C "$root" status --porcelain -- contracts ':(exclude)contracts/deployments' 2>/dev/null)" || {
    echo "error: cannot read the git state of $root; the deploy needs a git checkout to record its commit." >&2
    return 1
  }
  if [ -n "$dirty" ]; then
    echo "error: contracts/ has uncommitted changes, so the WASM could not be rebuilt from a commit:" >&2
    printf '%s\n' "$dirty" >&2
    echo "Commit or stash them, then deploy again." >&2
    return 1
  fi
  commit="$(git -C "$root" rev-parse HEAD 2>/dev/null | tr -d '[:space:]')"
  if ! printf '%s' "$commit" | grep -qE '^[0-9a-f]{40}$'; then
    echo "error: could not read the HEAD commit of $root." >&2
    return 1
  fi
  printf '%s\n' "$commit"
}

# crate_version_at <repo-root> <commit> <crate-dir>: prints the [package] version of
# contracts/contracts/<crate-dir>/Cargo.toml at that commit.
crate_version_at() {
  local root="$1" commit="$2" crate="$3" version
  version="$(git -C "$root" show "$commit:contracts/contracts/$crate/Cargo.toml" 2>/dev/null |
    awk '/^\[/{in_pkg = ($0 == "[package]")} in_pkg && /^version *= *"/{print; exit}' |
    sed -E 's/^version *= *"([^"]+)".*/\1/' | tr -d '\r')"
  if [ -z "$version" ]; then
    echo "error: no [package] version in contracts/contracts/$crate/Cargo.toml at $commit." >&2
    return 1
  fi
  printf '%s\n' "$version"
}

# provenance_build_meta <commit>: prints the `stellar contract build` meta arguments, one per line.
provenance_build_meta() {
  printf '%s\n' --meta "source_repo=$PROVENANCE_SOURCE_REPO" --meta "revision=$1"
}

# wasm_revision <wasm>: prints the SEP-55 `revision` meta of a built WASM, or nothing.
wasm_revision() {
  # The JSON is a list of {"sc_meta_v0":{"key":"revision","val":"<commit>"}} entries.
  stellar contract info meta --wasm "$1" --output json 2>/dev/null |
    sed -nE 's/.*"key" *: *"revision" *, *"val" *: *"([0-9a-f]{40})".*/\1/p' | head -n 1 || true
}
