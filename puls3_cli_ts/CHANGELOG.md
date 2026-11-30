# Changelog

This package follows [semantic versioning](https://semver.org/). Before 1.0, a
minor version may change the command line.

## 0.1.0 (unreleased)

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
