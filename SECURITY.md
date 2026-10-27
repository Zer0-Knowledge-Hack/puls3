# Security Policy

puls3 is pre-mainnet: the contracts and services run on Stellar testnet. We still treat every finding seriously, especially in `contracts/`, which will hold funds.

## Reporting a vulnerability

**Do not open a public issue or pull request for a security problem.**

Report it privately through GitHub:
[Report a vulnerability](https://github.com/Zer0-Knowledge-Hack/puls3/security/advisories/new)

Please include:

- the affected component (`contracts/`, `puls3_server/`, `puls3_flutter/`, infra) and commit or deployment;
- steps to reproduce or a proof of concept;
- the impact you expect (funds, data exposure, denial of service, privilege).

We aim to acknowledge a report within 5 business days and will keep you updated until it is fixed. We will credit you in the advisory if you want.

## Scope

In scope: the code in this repository and the testnet deployments built from it.

Out of scope: third-party services (Stellar network, wallets, hosting providers), social engineering, and automated scanner output without a demonstrated impact.

## Supported versions

Only the latest commit on `main` is supported.
