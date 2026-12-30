# Security Policy

puls3 is pre-mainnet: the contracts and services run on Stellar testnet. We still treat every finding seriously, especially in `contracts/`, which will hold funds.

## Reporting a vulnerability

**Do not open a public issue or pull request for a security problem.**

Report it privately through GitHub:
[Report a vulnerability](https://github.com/Zer0-Knowledge-Hack/puls3/security/advisories/new)

Please include:

- the affected component (contracts, server, web app, SDK, CLI, MCP server or infrastructure) and its version, commit or deployment;
- steps to reproduce or a proof of concept;
- the impact you expect (funds, data exposure, denial of service, privilege).

We aim to acknowledge a report within 5 business days and will keep you updated until it is fixed. We will credit you in the advisory if you want.

## How we handle security findings

- Findings from our own reviews are tracked in draft security advisories, never in public issues. Drafts are visible only to maintainers and invited collaborators.
- Dependency vulnerabilities are tracked in their Dependabot alert. The fix goes through a normal pull request, such as the ones Dependabot opens.
- A pull request that fixes a security problem uses a neutral title and does not describe how to exploit it.
- Maintainers review open alerts and drafts, and close or update the ones that no longer apply.

## Scope

In scope: the code in this repository, the testnet deployments built from it and the npm packages published from it. The components are:

- contracts (`contracts/`);
- server (`puls3_server/`) and app (`puls3_flutter/`);
- SDK (`@puls3_org/sdk`, `puls3_sdk_ts/`), CLI (`@puls3_org/cli`, `puls3_cli_ts/`) and MCP server (`puls3_mcp_ts/`);
- infrastructure and CI workflows.

Out of scope: third-party services (Stellar network, wallets, hosting providers), social engineering, and automated scanner output without a demonstrated impact.

## Supported versions

| Component                             | Supported                                     |
| ------------------------------------- | --------------------------------------------- |
| Server and web app                    | the version deployed from `main`              |
| `@puls3_org/sdk` and `@puls3_org/cli` | the latest release on npm                     |
| MCP server                            | the latest commit on `main` (not on npm yet)  |
| Contracts                             | the ones recorded in `contracts/deployments/` |

## How fixes are delivered

- **Server and web app:** a deploy from `main`.
- **SDK and CLI:** a new npm release. The affected versions are deprecated on npm with a message that names the fixed one.
- **Registries:** an on-chain upgrade, after its timelock.
- **Escrow:** it cannot be upgraded. A fix is a new contract, and new hires move to it ([rotation](docs/operations/escrow-rotation.md)).

Target times, counted from the day we confirm the problem:

| Severity | Fix or mitigation |
| -------- | ----------------- |
| Critical | 2 days            |
| High     | 7 days            |
| Medium   | 30 days           |
| Low      | 90 days           |

These are goals. When a fix takes longer, such as a new escrow, we first reduce the risk and tell the reporter. We publish the advisory once the fix is available to users.
