# ADR-0016: TypeScript is the only developer SDK, and the Dart `puls3_sdk` is deprecated

- **Status:** Proposed
- **Date:** 2026-11-29
- **Supersedes:** [ADR-0007](0007-developer-sdk.md) (the Dart SDK) once this is accepted
- **Amends:** [ADR-0010](0010-npm-sdk-signs-with-a-developer-key.md) D1 ("`puls3_sdk` (Dart) stays as the library of the CLI and the MCP server")
- **Affects:** #443 (signing deploy in `puls3_sdk`), #444 (CLI Studio commands), #445 (CLI quickstart), #301, [ADR-0015](0015-branching-and-artifact-versioning.md) open decision 2
- **Related:** [ADR-0006](0006-integrations-and-agent-tools.md) D5 (Dart-native x402 client)

## Context

puls3 has two developer SDKs:

| Package | Language | Signs | Consumers in the repository | Size (2026-11-29) |
|---|---|---|---|---|
| `@puls3_org/sdk` (`puls3_sdk_ts`) | TypeScript | Yes, with a developer key (ADR-0010) | none, it is for external Node developers | about 3,750 lines in `src/` |
| `puls3_sdk` | Dart | No (ADR-0007 D1) | `puls3_cli`, `puls3_mcp`, and the SDK contract tests in `puls3_server/test/integration/sdk_contract` | about 780 lines in `lib/` |

The CLI cannot deploy an agent because the Dart SDK does not sign. #443 proposes to bring signing to `puls3_sdk` by porting the npm SDK's local checks (`checkPreparedTransaction`, `checkPreparedAuthorization`) to Dart, and #444 builds the CLI deploy on top of it.

Porting those checks means two implementations of the code that decides what a developer key may sign. They guard money and identity (ADR-0010 D3). If the two drift apart, one SDK signs something the other refuses, and no single test suite sees it.

The npm SDK already pins the network it signs for (`puls3_sdk_ts/src/network.ts`, `TESTNET`), including the escrow contract id. Every contract rotation, such as the escrow 0.2.0 rotation in #421, already needs a release of that package. A signing Dart SDK would need a second release for every rotation.

`puls3_client` is a different package. It is the API client that Serverpod generates, and the Flutter app depends on it (`puls3_flutter/pubspec.yaml`). It is not affected by this decision.

## Decision

### D1. One developer SDK, in TypeScript

`@puls3_org/sdk` is the only developer SDK. Every capability a program needs, reading the catalog, hiring, deploying an agent and signing with a developer key, lives there and only there. The signing rules of ADR-0010 D2 to D4 are unchanged.

### D2. The Dart `puls3_sdk` is deprecated

- It gets no new features. #443 is closed as superseded by this ADR.
- It keeps working until the CLI and the MCP server no longer depend on it (D3). Then it is marked discontinued on pub.dev, pointing to `@puls3_org/sdk`, and removed from the workspace.
- Until then, a security fix in `puls3_sdk` is still released, following `docs/sdk/releasing.md`.

### D3. The CLI and the MCP server move to TypeScript, on top of `@puls3_org/sdk`

- `puls3_cli` is rewritten as a TypeScript package. Its commands, flags, output and exit codes stay those of `docs/cli/reference.md`, so the rewrite is checked against the existing reference. The Studio commands of #444 are built in the TypeScript CLI.
- `puls3_mcp` is rewritten as a TypeScript MCP server. Its tools keep their names and shapes, and still read and prepare only: none signs, funds or submits a transaction.
- The SDK contract tests in `puls3_server/test/integration/sdk_contract` move to the npm SDK. They run against a local server in CI, as the Dart tests do today.

### D4. Order of work

1. This ADR is accepted.
2. #421 (escrow 0.2.0) ships together with an `@puls3_org/sdk` release that pins the new escrow.
3. The CLI is rewritten in TypeScript, including the Studio commands (#444), and the quickstart (#445) is written for it.
4. The MCP server is rewritten in TypeScript.
5. The SDK contract tests move to the npm SDK, and `puls3_sdk` is discontinued and removed.

## Options considered

| Option | For | Against |
|---|---|---|
| **A. Keep both SDKs, and the Dart SDK also signs (#443)** | The CLI and the MCP server stay in Dart. No rewrite. | Two implementations of the signing checks to keep identical. Two releases for every contract rotation. Shared test vectors would reduce the drift but not remove the second implementation. |
| **B. TypeScript only (this ADR)** | One implementation of the signing checks and of the network pin. One release for every rotation. | The CLI (about 1,300 lines) and the MCP server (about 400 lines) are rewritten. `puls3 run` loses the local manifest validation it takes from `puls3_domain` (see Open decisions). |
| **C. A Dart CLI that calls the npm SDK through Node** | No CLI rewrite. | Two runtimes for one command, and errors cross a process boundary. Fragile to install and to debug. |

## Consequences

- **Good:** the code that decides what a key may sign exists once. A contract rotation needs one SDK release. The CLI and the MCP server can be installed with `npm`/`npx`, which also answers ADR-0015 open decision 2 (no prebuilt binaries per OS needed).
- **Costs:** a rewrite of the CLI and the MCP server before the CLI can deploy. The CLI deploy (#444) waits for that rewrite instead of #443.
- **Unchanged:** `puls3_client`, the Flutter app, `puls3_domain` and the server. The ADR-0001 rule that the domain is pure Dart still holds, since the domain is not an SDK.
- **Docs to update when accepted:** `docs/sdk/` (the Dart quickstart points to the npm SDK), `docs/cli/`, `docs/mcp/`, the root `README.md`, and ADR-0007's status line.

## Open decisions

1. **Local manifest validation in the TypeScript CLI.** `puls3 run` validates a manifest with `puls3_domain` today. The options are to port the manifest rules to the npm SDK, which is a second copy of a domain rule, or to have the server validate (for example through a draft save), which needs the network. To be decided before the CLI rewrite.
2. **Package names.** For example `@puls3_org/cli` and `@puls3_org/mcp`.
3. **ADR-0006 D5.** It targets a Dart-native x402 client. It can stay server-side Dart, because the server is not an SDK, or follow this ADR. To be decided when ADR-0006 is reviewed.
