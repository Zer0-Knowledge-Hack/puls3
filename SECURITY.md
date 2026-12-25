# Security Policy

puls3 is pre-mainnet: the contracts and services run on Stellar testnet. We still treat every finding seriously, especially in `contracts/`, which will hold funds.

## Reporting a vulnerability

**Do not open a public issue or pull request for a security problem.**

Report it privately through GitHub:
[Report a vulnerability](https://github.com/Zer0-Knowledge-Hack/puls3/security/advisories/new)

Please include:

- the affected component (see [Scope](#scope)) and the commit, deployment or package version;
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

- The latest commit on `main`.
- The latest npm release of `@puls3_org/sdk` and of `@puls3_org/cli`.

## How fixes are delivered

- Server and app: a new deployment from `main`.
- SDK and CLI: a new npm release. Older releases are not patched, so update to the latest one.
- MCP server: a fix on `main`.
- Contracts: the escrow cannot be upgraded, so a fix is a new deployment that the server, app and SDK then move to. Contracts that support upgrades follow their upgrade process.

Target times to deliver a fix, counted from the acknowledgement:

| Severity | Target               |
| -------- | -------------------- |
| Critical | 7 days               |
| High     | 30 days              |
| Medium   | 90 days              |
| Low      | Next planned release |
