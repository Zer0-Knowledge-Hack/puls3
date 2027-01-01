# Compatibility

Which SDK and CLI version works with the public testnet server and its escrow, and what an older version does. Stellar testnet only: puls3 is not on mainnet yet.

## Current versions

| Part                 | Version | Where it comes from                                                                                        |
| -------------------- | ------- | ---------------------------------------------------------------------------------------------------------- |
| `@puls3_org/sdk`     | 0.3.2   | [`puls3_sdk_ts/package.json`](../../puls3_sdk_ts/package.json)                                             |
| `@puls3_org/cli`     | 0.2.1   | [`puls3_cli_ts/package.json`](../../puls3_cli_ts/package.json)                                             |
| `@puls3_org/mcp`     | 0.1.1   | [`puls3_mcp_ts/package.json`](../../puls3_mcp_ts/package.json). Published on npm                           |
| Escrow contract      | 0.3.0   | `escrow` in [`contracts/deployments/testnet.json`](../../contracts/deployments/testnet.json)               |
| Server wire protocol | 4.1.2   | `serverpod` in [`puls3_server/pubspec.yaml`](../../puls3_server/pubspec.yaml). See [protocol](protocol.md) |

## What works together

The SDK pins the escrow and the sign-in domain of the server, and refuses to sign for any other. The CLI signs through the SDK, so what counts is the SDK version it has installed. The MCP server never signs.

| SDK             | CLI                                         | Escrow it signs for | Public testnet server                                     |
| --------------- | ------------------------------------------- | ------------------- | --------------------------------------------------------- |
| 0.3.2           | 0.2.1, or 0.2.0 installed with SDK 0.3.2    | 0.3.0               | Reads, key sign-in, deploys and hires                     |
| 0.3.1 and older | 0.1.0, or 0.2.0 installed with an older SDK | 0.1.0               | Nothing that signs. Catalog reads need the new server URL |

- Escrow 0.3.0 is `CCFZ6NLPBVZ3NVJLN2S5UFCU6Z5WUR6DUAUGGKEFUL6VUNQ5QGA553ZO`.
- Escrow 0.1.0 is `CBRD7A7MXINM7LREKCL3RMKRQ5UMLGKNHAEYY4JT7MVBBB7R5QV4TPE2`. It takes no new hires.

## See what you have

Run this where the package is installed, or with `-g` for a global CLI. It also shows the SDK the CLI uses:

```bash
npm ls @puls3_org/cli @puls3_org/sdk
```

## What an outdated CLI does

There is no version check: the server does not refuse an old client, and the CLI does not say that a newer version exists. These are the results of the published versions on 2026-12-28:

| Command                                                               | CLI 0.1.0 and 0.2.0                                           | CLI 0.2.1 |
| --------------------------------------------------------------------- | ------------------------------------------------------------- | --------- |
| `puls3 catalog list`                                                  | exit 69, `error: Unreachable: … The server answered HTTP 404` | exit 0    |
| `puls3 --api https://puls3-testnet.api.serverpod.space/ catalog list` | exit 0                                                        | exit 0    |

The default server of 0.1.0 and 0.2.0 moved, so they report it as unreachable. `--api` or `PULS3_API_URL` fixes the reads. It does not fix signing: with SDK 0.3.1 or older, the key sign-in and `studio deploy` refuse the new server.

If an older CLI fails with exit 69, or refuses to sign in with a key, update it:

```bash
npm install -g @puls3_org/cli@latest
```

What changed in each version: [SDK changelog](changelog.md), [CLI changelog](../cli/changelog.md) and [MCP changelog](../mcp/changelog.md).
