# @puls3_org/mcp

**Experimental (`0.x`):** version 0.1.1; tools, arguments and errors can change between `0.x` releases.

`puls3-mcp`, a stdio [MCP](https://modelcontextprotocol.io/) server for puls3. An agent in an MCP client, such as Cursor or Claude, can read the puls3 catalog with it and, with a wallet session, start and read a hire, prepare its approve or reject, and run a Studio draft. It is a client of [`@puls3_org/sdk`](https://www.npmjs.com/package/@puls3_org/sdk), like the `puls3` CLI, and it does not call the CLI. It replaces the Dart `puls3_mcp` with the same tools (ADR-0016 D3).

**No tool signs, funds, approves, rejects, rates or submits a transaction.** The hire tools return an unsigned envelope for a wallet to sign; nothing is sent. The server never builds a signer: the SDK is connected with a session at most.

## Tools

| Tool                    | Arguments                                                                  | Returns                                                                                                                                    |
| ----------------------- | -------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| `catalog_list`          | none                                                                       | Every agent, as a JSON array                                                                                                               |
| `catalog_get`           | `id` (for example `agt-007`)                                               | One agent as JSON, or `error: NotFound`                                                                                                    |
| `hire_start`            | `agentId`, `input`, `requestId`, and `wallet` unless `PULS3_WALLET` is set | The stored hire and its unsigned `create_job`, with `"submitted": false`. `requestId` is the idempotency key, sent exactly as given (#405) |
| `hire_get`              | `hireId`, and `wallet` unless `PULS3_WALLET` is set                        | One hire of the session wallet: status, agent, price, input, result, deadlines                                                             |
| `hire_prepare_complete` | `hireId`                                                                   | The unsigned `complete` (approve) envelope, with `"submitted": false`                                                                      |
| `hire_prepare_reject`   | `hireId`, `reason`                                                         | The unsigned `reject` envelope, with `"submitted": false`                                                                                  |
| `studio_test_run`       | `draftId`, `input`, both required; there is no default draft               | The draft's output and the test runs left today                                                                                            |

The two catalog tools need nothing. The other five need a wallet **session**: the CLI session the app issues ("Copy session for CLI"), read by the SDK's `CliSession` from `PULS3_REFRESH_TOKEN` once and then from its session file (`node-session.json`, shared with the TypeScript `puls3` CLI). Without one they answer `error: SessionUnavailable` and call nothing; when the server refuses it, `error: SessionExpired`.

A failure is a tool error with one line, `error: <code>: <message>`: `Usage`, `NotFound`, `SessionUnavailable`, `SessionExpired`, `SessionFile`, `Unreachable`, `AgentCatalogUnavailable`, or the server's own code. Anything else is `Internal`, with the detail on stderr, never as a stack trace to the client. A URL in an error never carries user info, and refresh and bearer tokens are redacted from every answer and log line.

## Run it

With Node 20 or later:

```bash
PULS3_API_URL=https://puls3-testnet.api.serverpod.space/ npx -y @puls3_org/mcp@0.1.1
```

An MCP client starts it; it prints nothing for a person except errors on stderr. Without `PULS3_API_URL`, or with a URL that is not absolute `http`/`https`, it exits 64. `PULS3_APP_URL` (optional) is the web app of that server, used for the `hireUrl` of `hire_start`; it defaults to `https://puls3.org` for the public testnet server only, and a value that is not `http`/`https` also exits 64. To set it up in Cursor or Claude Desktop, follow [the setup guide](https://github.com/Zer0-Knowledge-Hack/puls3/blob/main/docs/mcp/setup.md).

## Networks

`PULS3_NETWORK` chooses the Stellar network when the server starts: `testnet` (the default) or `mainnet`. `public`, the name `@puls3_org/sdk` uses, also selects mainnet. Any other value exits 64 and lists the valid ones.

| Network   | Catalog tools                               | Hire and Studio tools       |
| --------- | ------------------------------------------- | --------------------------- |
| `testnet` | The agents of the server at `PULS3_API_URL` | Work with a wallet session  |
| `mainnet` | An empty list until puls3 is deployed there | `error: NetworkUnavailable` |

On mainnet the server reads no wallet session. `PULS3_API_URL` is still required; while the SDK has no mainnet contracts, nothing is sent to it.

To connect an MCP client, add `PULS3_NETWORK` next to `PULS3_API_URL` in the `env` of its server entry ([setup guide](https://github.com/Zer0-Knowledge-Hack/puls3/blob/main/docs/mcp/setup.md)):

```json
{
  "mcpServers": {
    "puls3": {
      "command": "npx",
      "args": ["-y", "@puls3_org/mcp@0.1.1"],
      "env": {
        "PULS3_API_URL": "https://puls3-testnet.api.serverpod.space/",
        "PULS3_NETWORK": "testnet"
      }
    }
  }
}
```

## Library

The protocol is the official [`@modelcontextprotocol/sdk`](https://www.npmjs.com/package/@modelcontextprotocol/sdk), pinned to one version. The server uses only its low-level `Server` and the stdio transport, with the input schemas written as JSON Schema, the same as the Dart server's. The package also ships HTTP and OAuth code that this server never loads.

## Test

From a clone of the repository:

```bash
cd puls3_mcp_ts
npm ci
npm test       # unit tests: every tool, its errors, redaction and the package rules
```

The contract tests against the real server are `puls3_server/test/integration/mcp_contract_test.dart`. They start this binary with `node`, so build it first. CI does that in the `server` job.

## License

Apache-2.0
