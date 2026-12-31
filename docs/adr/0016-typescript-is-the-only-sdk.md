# ADR-0016: TypeScript is the only developer SDK, and the Dart `puls3_sdk` is deprecated

- **Status:** Accepted (2026-11-30)
- **Implementation:** Partial (checked 2026-12-30). `@puls3_org/sdk` (`0.3.2`), `@puls3_org/cli` (`0.2.1`) and `@puls3_org/mcp` (`0.1.0`, private) are in TypeScript, and the Dart `puls3_mcp` is removed. Open: D4 step 4, `puls3_sdk`, `puls3_cli` and `puls3_server/test/integration/sdk_contract_test.dart` are still in the repository (#584).
- **Date:** 2026-11-29
- **Supersedes:** [ADR-0007](0007-developer-sdk.md) (the Dart SDK)
- **Amends:** [ADR-0010](0010-npm-sdk-signs-with-a-developer-key.md) D1 ("`puls3_sdk` (Dart) stays as the library of the CLI and the MCP server")
- **Affects:** #443 (signing deploy in `puls3_sdk`), #444 (CLI Studio commands), #445 (CLI quickstart), #301, [ADR-0015](0015-branching-and-artifact-versioning.md) decision 2 (CLI and MCP distribution)
- **Related:** [ADR-0006](0006-integrations-and-agent-tools.md) D5 (Dart-native x402 client), which this ADR does not change (D7)

## Context

puls3 has two developer SDKs:

| Package                           | Language   | Signs                                | Consumers in the repository                                                                                                                                                                                                                                                | Size (2026-11-29)                                     |
| --------------------------------- | ---------- | ------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------- |
| `@puls3_org/sdk` (`puls3_sdk_ts`) | TypeScript | Yes, with a developer key (ADR-0010) | none, it is for external Node developers                                                                                                                                                                                                                                   | about 3,750 lines in `src/`                           |
| `puls3_sdk`                       | Dart       | No (ADR-0007 D1)                     | `puls3_cli`, `puls3_mcp`, and the SDK contract tests in `puls3_server/test/integration/sdk_contract`. `puls3_server` also depends on `puls3_mcp` for its MCP contract tests (`test/integration/mcp_contract_test.dart`), and CI builds `puls3_sdk` with the pub.dev checks | about 780 lines in `lib/`; 0.1.0 is on pub.dev (#300) |

The CLI cannot deploy an agent because the Dart SDK does not sign. #443 proposes to bring signing to `puls3_sdk` by porting the npm SDK's local checks (`checkPreparedTransaction`, `checkPreparedAuthorization`) to Dart, and #444 builds the CLI deploy on top of it.

Porting those checks means two implementations of the code that decides what a developer key may sign. They guard money and identity (ADR-0010 D3). If the two drift apart, one SDK signs something the other refuses, and no single test suite sees it.

The npm SDK already pins the network it signs for (`puls3_sdk_ts/src/network.ts`, `TESTNET`), including the escrow contract id. Every contract rotation, such as the escrow 0.3.0 rotation in #421, already needs a release of that package. A signing Dart SDK would need a second release for every rotation.

`puls3_client` is a different package. It is the API client that Serverpod generates, and the Flutter app depends on it (`puls3_flutter/pubspec.yaml`). It is not affected by this decision.

## Decision

### D1. One developer SDK, in TypeScript

`@puls3_org/sdk` is the only developer SDK. Every capability a program needs, reading the catalog, hiring, deploying an agent and signing with a developer key, lives there and only there. The signing rules of ADR-0010 D2 to D4 are unchanged.

### D2. The Dart `puls3_sdk` is deprecated

- It gets no new features. #443 is closed as superseded by this ADR.
- It keeps working until the CLI and the MCP server no longer depend on it (D3). Then it is marked discontinued on pub.dev, pointing to `@puls3_org/sdk`, and removed from the workspace. Users of the published 0.1.0 keep that version as it is, with no new releases after the discontinuation. This also resolves #301 (using `puls3_sdk` from outside the repository), which no longer applies.
- Until then, a security fix in `puls3_sdk` is still released, following `docs/sdk/releasing.md`.

### D3. The CLI and the MCP server move to TypeScript, on top of `@puls3_org/sdk`

- `puls3_cli` is rewritten as a TypeScript package. Its commands, flags, output and exit codes stay those of `docs/cli/reference.md`, so the rewrite is checked against the existing reference. The Studio commands of #444 are built in the TypeScript CLI.
- `puls3_mcp` is rewritten as a TypeScript MCP server. Its tools keep their names and shapes, and still read and prepare only: none signs, funds or submits a transaction.
- The SDK contract tests in `puls3_server/test/integration/sdk_contract` move to the npm SDK. They run against a local server in CI, as the Dart tests do today.

### D4. Order of work

1. This ADR is accepted.
2. The CLI is rewritten in TypeScript, including the Studio commands (#444), and the quickstart (#445) is written for it. It builds on the current `@puls3_org/sdk` 0.2.1, which pins the escrow production uses today (v0.1.0).
3. The MCP server is rewritten in TypeScript.
4. The SDK contract tests move to the npm SDK, and `puls3_sdk` is discontinued and removed.

> **Note (2026-12-24):** `@puls3_org/sdk` is now at `0.3.0`; step 2 records the version at the time of the decision.
>
> **Note (2026-12-30):** `@puls3_org/sdk` is now at `0.3.2`.

#421 (the escrow rotation) does not block this order (decided 2026-11-30 on #421): the CLI deploy signs only on the Identity Registry. The SDK refuses hires to any other escrow, so the day #421 switches the escrow, the `@puls3_org/sdk` release that pins it and the CLI's SDK bump ship together. This ADR sets the order only; dates are handled through the milestones.

### D5. Local manifest validation and the `puls3 run` runner

The TypeScript CLI keeps `puls3 run` working with no network and no session, as `docs/cli/run-locally.md` describes. The manifest rules of `puls3_domain` and the local runner are ported to TypeScript, so the CLI keeps the commands, output and exit codes of D3. The local runner is already a copy today: `puls3_cli/lib/src/local_run.dart` reimplements the server's `AgentRunner`.

- **Shared fixtures keep the two copies honest.** A set of valid and invalid manifests, each invalid one with its expected error, is run by both the Dart tests and the TypeScript tests. Without them this option is not taken.
- **Drift fails safe.** The server validates the manifest again on draft save, on test-run (`studio_test_run_service.dart`) and on deploy (`studio_deploy_service.dart`). The worst case is a manifest the CLI accepts and the deploy refuses, never a wrong signature.
- **Known duplication:** the model allow-list stays in two places (`puls3_server/lib/src/studio/studio_model_policy.dart` and the TypeScript CLI).

### D6. Package names

`@puls3_org/cli` with the `puls3` binary, so every command in `docs/cli/reference.md` stays valid, and `@puls3_org/mcp` with the `puls3-mcp` binary. Choosing these names did not publish anything: distribution is decided in [ADR-0015](0015-branching-and-artifact-versioning.md) (decision 2). Since 2026-12-01 `@puls3_org/cli` is published to npm, and the MCP server stayed source-only until 2026-12-31, when it was decided to publish it too (#573, Instaward 2 deliverable 1).

### D7. ADR-0006 D5 is out of scope

The x402 client of ADR-0006 D5 runs inside the server's agent runtime and pays with the agent's key. This ADR covers developer SDKs, and the server is not one, so it does not apply. #275 keeps following ADR-0006.

## Options considered

| Option                                                    | For                                                                                              | Against                                                                                                                                                                                                 |
| --------------------------------------------------------- | ------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **A. Keep both SDKs, and the Dart SDK also signs (#443)** | The CLI and the MCP server stay in Dart. No rewrite.                                             | Two implementations of the signing checks to keep identical. Two releases for every contract rotation. Shared test vectors would reduce the drift but not remove the second implementation.             |
| **B. TypeScript only (this ADR)**                         | One implementation of the signing checks and of the network pin. One release for every rotation. | The CLI (about 1,300 lines) and the MCP server (about 400 lines) are rewritten. `puls3 run` keeps its local manifest validation only through a TypeScript port of the domain rules and the runner (D5). |
| **C. A Dart CLI that calls the npm SDK through Node**     | No CLI rewrite.                                                                                  | Two runtimes for one command, and errors cross a process boundary. Fragile to install and to debug.                                                                                                     |

## Consequences

- **Good:** the code that decides what a key may sign exists once. A contract rotation needs one SDK release. The CLI and the MCP server can be installed with `npm`/`npx`, which also answers ADR-0015 open decision 2 (no prebuilt binaries per OS needed).
- **Costs:** a rewrite of the CLI and the MCP server before the CLI can deploy, together with their tests (about 114 in the CLI and the MCP server) and the server's MCP contract tests. The port of the manifest rules (about 900 lines of `manifest.dart`) and of the local runner (about 370) comes with it (D5). The CLI deploy (#444) waits for that rewrite instead of #443.
- **Unchanged:** `puls3_client`, the Flutter app, `puls3_domain` and the server. The ADR-0001 rule that the domain is pure Dart still holds, since the domain is not an SDK.
- **Docs to update:** `docs/sdk/` (the Dart quickstart points to the npm SDK), including `docs/sdk/quickstart.md` and `docs/sdk/sessions.md`, `docs/cli/`, `docs/mcp/`, including `docs/mcp/setup.md`, `docs/sow-evidence.md`, the root `README.md`, and ADR-0007's status line.
