# Changelog

This package follows [semantic versioning](https://semver.org/). Before 1.0, a
minor version may change the tools.

## 0.1.0 (unreleased)

The puls3 MCP server in TypeScript, on `@puls3_org/sdk` (ADR-0016 D3, #455).
It replaces the Dart `puls3_mcp`.

- The six tools of the Dart server, with the same names, input schemas,
  annotations, result fields and error lines: `catalog_list`, `catalog_get`,
  `hire_get`, `hire_prepare_complete`, `hire_prepare_reject`,
  `studio_test_run`.
- None signs, funds or submits a transaction. The SDK is connected with a
  session at most, never with a signer, and a test checks the sources for it.
- The wallet session is the SDK's `node-session.json`
  (`PULS3_NODE_SESSION_FILE`), shared with the TypeScript `puls3` CLI. A
  session of the Dart server (`session.json`) is not read.
