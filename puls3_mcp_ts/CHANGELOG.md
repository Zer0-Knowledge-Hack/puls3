# Changelog

This package follows [semantic versioning](https://semver.org/). Before 1.0, a
minor version may change the tools.

## 0.1.1

- First version published by the release workflow, with npm provenance. The
  tools are those of 0.1.0.

## 0.1.0

The puls3 MCP server in TypeScript, on `@puls3_org/sdk` (ADR-0016 D3, #455).
It replaces the Dart `puls3_mcp`.

- `rating` is null in `catalog_list` and `catalog_get` when nobody has rated the
  agent (#670), so a client does not take the starting value for a rating.
- `hire_start` (#405, the design of #454): starts a hire through
  `createHire` with the `requestId` passed exactly as given, and returns the
  stored hire with its unsigned `create_job`. It signs, funds and sends nothing.
  For a registry id that is unknown or hidden, it answers
  `error: AgentNotFound: no visible agent with registry id <N>` (#467), the
  way `catalog_get` names the id in its `NotFound`.
- `hire_start` hand-off to the web app (#525): the result has
  `hireUrl` (`<app>/#/hires/<hireId>`), where the wallet signs and funds. The
  app is `PULS3_APP_URL`, or `https://puls3.org` when `PULS3_API_URL` is the
  public testnet server; otherwise `hireUrl` is omitted. `hire.status` is now
  `null` until `create_job` confirms on chain (it was reported as `open`), so a
  client that checked `status === 'open'` sees `null`.
- The six tools of the Dart server, with the same names, input schemas,
  annotations, result fields and error lines: `catalog_list`, `catalog_get`,
  `hire_get`, `hire_prepare_complete`, `hire_prepare_reject`,
  `studio_test_run`.
- `PULS3_NETWORK` (#529): `testnet` (the default) or `mainnet`, also accepted
  as `public`, the name `@puls3_org/sdk` uses. On mainnet the
  catalog is empty until puls3 is deployed there, and the hire and Studio tools
  answer `error: NetworkUnavailable`. Needs `@puls3_org/sdk` 0.3.0.
- None signs, funds or submits a transaction. The SDK is connected with a
  session at most, never with a signer, and a test checks the sources for it.
- The wallet session is the SDK's `node-session.json`
  (`PULS3_NODE_SESSION_FILE`), shared with the TypeScript `puls3` CLI. A
  session of the Dart server (`session.json`) is not read.
