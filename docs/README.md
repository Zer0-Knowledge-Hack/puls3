# Documentation map

What each folder of `docs/` holds and who it is for.

The [docs site](https://docs.puls3.org/) publishes four of them: `sdk/`, `cli/`, `mcp/` and `studio/`. It reads the files from here, so there is no second copy to update. The rest is read on GitHub.

English is the source. Translations of the published pages live in [`docs-site/i18n/`](../docs-site/i18n/), and the [glossary](glossary.md) fixes the product terms.

To know where a docs change goes, see [CONTRIBUTING.md](../CONTRIBUTING.md#36-where-docs-live).

## For people who build with puls3

On the docs site.

| Folder                               | Audience                                             | What it holds                                                                             |
| ------------------------------------ | ---------------------------------------------------- | ----------------------------------------------------------------------------------------- |
| [`sdk/`](sdk/quickstart.md)          | Developers who call puls3 from code                  | Quickstart, sessions and the wire protocol. The two `releasing` pages are for maintainers |
| [`cli/`](cli/quickstart.md)          | Developers who use the `puls3` command               | Quickstart, running an agent locally and the command reference                            |
| [`mcp/`](mcp/setup.md)               | Developers who connect an MCP client, such as Cursor | Setup and tools of the MCP server                                                         |
| [`studio/`](studio/builder-guide.md) | Builders who create agents in the web app            | Guide from an empty Studio to an agent that can be hired                                  |

## For the team and contributors

| Folder                                         | Audience                                       | What it holds                                                                                    |
| ---------------------------------------------- | ---------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| [`adr/`](adr/)                                 | Anyone who changes or questions a decision     | Architecture decision records                                                                    |
| [`architecture/`](architecture/api.md)         | App and server developers                      | API contract between the app and the server, C4 diagrams, models and examples                    |
| [`blueprints/`](blueprints/README.md)          | Designers and app developers                   | User flows, screen specs, wireframes and the docs site design                                    |
| [`brand/`](brand/README.md)                    | Designers and anyone who writes UI             | Brand guide and design tokens                                                                    |
| [`domain/`](domain/model.md)                   | App, server and contract developers            | Domain model, hire lifecycle and reputation                                                      |
| [`infra/`](infra/secrets.md)                   | Everyone who runs the project                  | Secrets, and the setup against testnet from a fresh clone                                        |
| [`operations/`](operations/escrow-rotation.md) | Maintainers who operate deployments            | Runbooks: admin multisig, contract rent, escrow rotation, Cloudflare handover, Serverpod upgrade |
| [`spikes/`](spikes/)                           | Developers who want the research behind an ADR | Results of technical experiments, as of their date                                               |
| [`testing/`](testing/local-environment.md)     | Developers who run integration tests           | Local Stellar network for tests                                                                  |

## For reviewers and auditors

| Folder                                       | Audience                                   | What it holds                                                               |
| -------------------------------------------- | ------------------------------------------ | --------------------------------------------------------------------------- |
| [`audits/`](audits/)                         | Security reviewers                         | Published audits and their findings                                         |
| [`security/`](security/mainnet-readiness.md) | Security reviewers and contract developers | Escrow invariants, mainnet readiness and the records of two security issues |
| [`verification/`](verification/onchain.md)   | Anyone who checks a claim on chain         | Evidence with transaction hashes, and how to read it again                  |
| [`research/`](research/latam-b2b-market.md)  | Product owners                             | Market research                                                             |
| [`submission/`](submission/friction-log.md)  | Hackathon and grant reviewers              | Friction log and Serverpod notes                                            |

## Single files

| File                                 | Audience                    | What it holds                                   |
| ------------------------------------ | --------------------------- | ----------------------------------------------- |
| [`vision.md`](vision.md)             | Everyone                    | Product vision and MVP scope                    |
| [`glossary.md`](glossary.md)         | Writers and translators     | Spanish translation of each product term        |
| [`sow-evidence.md`](sow-evidence.md) | Reviewers of the grant work | Evidence for each week of the Statement of Work |

## Packages

| Package                                                    | What it is                                                                                 | Docs                                                                   |
| ---------------------------------------------------------- | ------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------- |
| [`puls3_sdk_ts`](../puls3_sdk_ts/)                         | `@puls3_org/sdk`, the TypeScript SDK                                                       | [SDK on the docs site](https://docs.puls3.org/sdk/quickstart)          |
| [`puls3_cli_ts`](../puls3_cli_ts/)                         | `@puls3_org/cli`, the `puls3` command                                                      | [CLI on the docs site](https://docs.puls3.org/cli/quickstart)          |
| [`puls3_mcp_ts`](../puls3_mcp_ts/)                         | The MCP server, experimental and not on npm                                                | [MCP on the docs site](https://docs.puls3.org/mcp/setup)               |
| [`puls3_flutter`](../puls3_flutter/)                       | The web app, with the Agent Studio                                                         | [Studio on the docs site](https://docs.puls3.org/studio/builder-guide) |
| [`puls3_server`](../puls3_server/)                         | The Serverpod backend and the agent runtime                                                | [README](../puls3_server/README.md)                                    |
| [`puls3_client`](../puls3_client/)                         | The Dart API client that Serverpod generates. Do not edit it by hand                       | [API contract](architecture/api.md)                                    |
| [`puls3_domain`](../puls3_domain/)                         | The domain model, in pure Dart                                                             | [Domain model](domain/model.md)                                        |
| [`puls3_sdk`](../puls3_sdk/), [`puls3_cli`](../puls3_cli/) | The Dart SDK, deprecated, and the Dart CLI that uses it. New code uses the TypeScript ones | [ADR-0016](adr/0016-typescript-is-the-only-sdk.md)                     |

The Soroban contracts are in [`contracts/`](../contracts/), not in a `puls3_*` package.
