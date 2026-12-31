# Changelog

This package follows [semantic versioning](https://semver.org/). Before 1.0, a
minor version may change the command line.

## Unreleased

- **`--network testnet|mainnet`** (#620), testnet by default, before or after any
  command that reads or writes a network. puls3 is not on mainnet yet, so
  `--network mainnet` answers `Network "mainnet" is not available.`
- **The CLI asks the server for its network** and sends nothing else to a server
  of another one (`ServerNetworkMismatch`).
- **Text output starts with a `network` line.** With `--json` it goes to stderr,
  so stdout does not change. `whoami --json` gains `network`.
- **Keys and sessions belong to one network.** The saved ones are testnet's. A
  session for a server other than the public testnet one now has its own file:
  copy a new session for it. A session copied from the mainnet app goes in
  `PULS3_MAINNET_REFRESH_TOKEN`; `PULS3_REFRESH_TOKEN` is read on testnet only.
- **Every error of a Studio command names the network**, and the catalog commands
  never open the wallet session.
- **`hire prepare-complete` and `hire prepare-reject` label the network
  passphrase `passphrase`**, not `network`. `--json` does not change.
- **`keys create` needs no `--testnet`**, which stays as a short form of
  `--network testnet`.
- **`studio deploy` on mainnet asks for confirmation**; `--yes` skips it.

- **A price below 0.10 USDC is refused** (#567, ADR-0019 D3): a manifest with one
  lists `priceBelowMinimum`, as the server does.

## 0.2.1 (2026-12-28)

- **The default server is `https://puls3-testnet.api.serverpod.space/`** (#579).
  The old one is no longer available. An install of 0.2.0 made before SDK 0.3.2
  also refuses to sign in to the new server, even with `--api`: update it.
- **On `@puls3_org/sdk` 0.3.2:** `studio deploy` and the key sign-in accept the
  new server, and the SDK knows escrow 0.3.0 (#421).

## 0.2.0 (2026-12-24)

- **On `@puls3_org/sdk` 0.3.0 (#531):** `studio deploy` accepts the manifest hash
  under `puls3.manifestHash` as well as `manifestHash`. Update before the server
  starts sending the new key: 0.1.0 refuses to sign that registration.
- `studio deploy` still signs on testnet only, and does not read `PULS3_NETWORK`.
- **Subcontract from the CLI (#456):**
  `studio create` and `studio update` save the manifest's `subcontract`.
  Before, a manifest with one exited 65.
- **`studio update` never drops a subcontract silently:** when the revision it
  replaces subcontracts and the file has no `subcontract` key, it exits 65
  with `SubcontractDropped` and saves nothing. `"subcontract": null` removes
  it. Before, the update removed it without a word.

## 0.1.0 (2026-12-01), the first release on npm

- **On npm:** `npm install -g @puls3_org/cli`. No clone or build is needed.
- **The public testnet server by default:** with neither `--api` nor
  `PULS3_API_URL`, every command uses
  `https://puls3-hub-on-stellar.api.serverpod.space/`. Before, a missing URL
  was a usage error (exit 64). `whoami` now checks the sign-in against that
  server too.

### Simpler deploy credentials

Simpler deploy credentials (#468), after the first testnet run mixed up a
session, a public address and a key from another wallet.

- **`keys create --testnet`**, **`keys list`**, **`keys remove`**: a testnet key
  made on this machine. It is saved owner-only, funded by Friendbot, and its
  secret is never printed.
- **`--key <name>`** on `studio drafts`, `create`, `update`, `test-run` and
  `deploy` (and `PULS3_KEY_NAME` for `deploy`). The command signs in with the
  saved key, so the session and the key are always the same wallet. Without
  `--key`, nothing changes.
- **`whoami`**: whether the session works, the declared and the key wallets,
  whether they match, and the key's testnet XLM.
- **Errors that say what was pasted:** a CLI session or a public address in
  `PULS3_SECRET_KEY`. `WalletMismatch` names both wallets and what to change.
  The exit codes are the same.

### The TypeScript port

The `puls3` command line in TypeScript, on `@puls3_org/sdk` (ADR-0016, #444).
It replaces the Dart `puls3_cli`, with the same commands, output and exit
codes.

- **Ported:** `catalog list`, `catalog get`, `hire get`,
  `hire prepare-complete`, `hire prepare-reject`, `studio test-run`,
  `studio hire-as` and `run`.
- **New:** `studio drafts`, `studio create --manifest`, `studio update --draft
--revision --manifest` (saved against the revision the builder names, so a
  newer revision, for example from the app, is never overwritten) and
  `studio deploy --draft`.
- **Session file:** the SDK's own `node-session.json`
  (`PULS3_NODE_SESSION_FILE`), never the MCP server's `session.json`.
- **Signing:** `studio deploy` is the only command that signs, with the key in
  `PULS3_SECRET_KEY`, after the SDK checks each envelope. A missing or invalid
  key exits 78, and a key that is not `PULS3_WALLET`'s exits 77, before
  anything is sent.
- **Manifest rules:** `studio create`, `studio update` and `run` check a
  manifest with the rules of `puls3_domain` before connecting. Shared invalid
  manifests (`docs/architecture/examples/manifest-problems.json`), read by the
  Dart and the TypeScript tests, keep the two copies in agreement (ADR-0016 D5).
