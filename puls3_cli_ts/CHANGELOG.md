# Changelog

This package follows [semantic versioning](https://semver.org/). Before 1.0, a
minor version may change the command line.

## 0.2.0 (unreleased)

The `puls3` command line in TypeScript, on `@puls3_org/sdk` (ADR-0016, #444).
It replaces the Dart `puls3_cli`, with the same commands, output and exit
codes.

- **Ported:** `catalog list`, `catalog get`, `hire get`,
  `hire prepare-complete`, `hire prepare-reject`, `studio test-run`,
  `studio hire-as` and `run`.
- **New:** `studio drafts`, `studio create --manifest`, `studio update --draft
  --manifest` (saved against the revision it read, so a change made in the app
  is never overwritten) and `studio deploy --draft`.
- **Signing:** `studio deploy` is the only command that signs, with the key in
  `PULS3_SECRET_KEY`, after the SDK checks each envelope. A missing or invalid
  key exits 78, and a key that is not `PULS3_WALLET`'s exits 77, before
  anything is sent.
- **Manifest rules:** `studio create`, `studio update` and `run` check a
  manifest with the rules of `puls3_domain` before connecting; drift tests read
  the Dart sources.
