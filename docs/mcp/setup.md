# puls3 MCP setup (Cursor and Claude Desktop)

> **Experimental (`0.x`).** The MCP server is at version 0.1.0. Its tools, arguments and errors can change between `0.x` releases.

> [!IMPORTANT]
> **This server cannot sign, fund or submit a transaction.**
> Its tools read the puls3 catalog and, with a wallet session, start and read a hire, run a Studio draft and prepare unsigned envelopes. Nothing it returns is sent to Stellar. To sign and fund an MCP-started hire, approve or reject a hire, or deploy an agent, open the hire in the app ([puls3.org](https://puls3.org/) for the public testnet server; `hire_start` returns its `hireUrl`), where your wallet signs. Headless signing of an MCP-started hire by `hireId` is not available in `@puls3_org/cli` today (it currently offers `hire get`, `hire prepare-complete`, and `hire prepare-reject`; `@puls3_org/sdk` exposes `hire()` with the same `requestId` or lower-level `prepareCreateJob`, `prepareFund`, and `submitEscrowCall`).

`puls3-mcp` is a stdio [MCP](https://modelcontextprotocol.io/) server over the TypeScript SDK [`@puls3_org/sdk`](../../puls3_sdk_ts/) ([ADR-0016](../adr/0016-typescript-is-the-only-sdk.md)). Your MCP client starts it as a local process. It is not a hosted endpoint. The package and its tests are in [`puls3_mcp_ts/`](../../puls3_mcp_ts/).

## 1. Build the server from a clone

**The server starts from a clone with `node` today, not with `npx`.** `@puls3_org/mcp` is version 0.1.0 and private, so `npx @puls3_org/mcp` does not work ([ADR-0015](../adr/0015-branching-and-artifact-versioning.md), [ADR-0016](../adr/0016-typescript-is-the-only-sdk.md) D6).

You need Node.js 20 or later and git:

```bash
git clone https://github.com/Zer0-Knowledge-Hack/puls3.git
cd puls3/puls3_mcp_ts
npm ci
npm run build
```

The client needs two absolute paths:

| Value             | How to find it                                        | Example                                                    |
| ----------------- | ----------------------------------------------------- | ---------------------------------------------------------- |
| The `node` binary | `which node` (macOS, Linux) or `where node` (Windows) | `/usr/local/bin/node`                                      |
| The server script | `<your clone>/puls3_mcp_ts/dist/bin/puls3-mcp.js`     | `/Users/you/code/puls3/puls3_mcp_ts/dist/bin/puls3-mcp.js` |

Use the absolute path to `node`: a desktop app may not see the `PATH` of your shell. On Windows, write the paths with forward slashes or doubled backslashes in JSON (`C:/code/puls3/...` or `C:\\code\\puls3\\...`).

The server reads the API URL from `PULS3_API_URL`. The public testnet server is `https://puls3-hub-on-stellar.api.serverpod.space/`; a local one is `http://localhost:8080/`. For the catalog the server needs no key, token or wallet, so this config holds no secret. The hire and Studio tools need a wallet session, added in [step 5](#5-the-wallet-session).

`PULS3_APP_URL` (optional) is the web app of that server, for the `hireUrl` that `hire_start` returns: `<PULS3_APP_URL>/#/hires/<hireId>`. It defaults to `https://puls3.org` when `PULS3_API_URL` is the public testnet server. For any other server, set it (for example `http://localhost:5000`) or `hire_start` returns no `hireUrl`.

## 2. Cursor

Add the server to `.cursor/mcp.json` in a project, or to `~/.cursor/mcp.json` for every project:

```json
{
  "mcpServers": {
    "puls3": {
      "command": "/usr/local/bin/node",
      "args": ["/Users/you/code/puls3/puls3_mcp_ts/dist/bin/puls3-mcp.js"],
      "env": {
        "PULS3_API_URL": "https://puls3-hub-on-stellar.api.serverpod.space/"
      }
    }
  }
}
```

Restart Cursor, or turn the server off and on in the MCP section of Cursor's settings. The server shows as `puls3` with seven tools.

## 3. Claude Desktop

Open **Settings → Developer → Edit Config**. That is `claude_desktop_config.json`, in `~/Library/Application Support/Claude/` on macOS and `%APPDATA%\Claude\` on Windows. Add the same block:

```json
{
  "mcpServers": {
    "puls3": {
      "command": "/usr/local/bin/node",
      "args": ["/Users/you/code/puls3/puls3_mcp_ts/dist/bin/puls3-mcp.js"],
      "env": {
        "PULS3_API_URL": "https://puls3-hub-on-stellar.api.serverpod.space/"
      }
    }
  }
}
```

If the file already has `mcpServers`, add only the `"puls3": { ... }` entry inside it. Quit and reopen Claude Desktop. The tools appear under `puls3` in the tools menu.

## 4. Try it

Ask the client something like _"List the puls3 agents and their prices"_. It calls `catalog_list` and gets the catalog as JSON. On 2026-12-02 the testnet catalog had 24 agents. The first call after a quiet period can answer `Unreachable` while the testnet server wakes up; call it again.

## 5. The wallet session

The catalog tools work as soon as the server starts. The other five act for your wallet, so they need a **CLI session**: a separate session that the app issues for your wallet. It can start and read your hires, run your drafts and prepare envelopes. It cannot move funds, because nothing here signs.

1. In the app at [puls3.org](https://puls3.org/), connect your wallet, open the wallet sheet and choose **Copy session for CLI**. You can name the session, for example `Cursor`. Choose **Create session**: the app shows the token once.
2. Give it to the server **once**, as `PULS3_REFRESH_TOKEN`, and tell it your wallet's public address:

   ```json
   "env": {
     "PULS3_API_URL": "https://puls3-hub-on-stellar.api.serverpod.space/",
     "PULS3_WALLET": "G...your wallet's public address",
     "PULS3_REFRESH_TOKEN": "paste the token here"
   }
   ```

3. Restart the client and call a hire tool. The server saves the session in a file only you can read (`~/.config/puls3/node-session.json`, or `%APPDATA%\puls3\node-session.json` on Windows; `PULS3_NODE_SESSION_FILE` moves it).
4. **Remove `PULS3_REFRESH_TOKEN` from the config** and restart once more. The token rotates on every refresh, so the one you pasted is already used up, and the saved file is what the server reads from then on.

Things to know:

- **The token is a secret while it is in the config.** Anyone who reads it before step 4 can act as your CLI session. Do not commit that file and do not paste the token into a chat with the agent.
- **`PULS3_WALLET` is not a secret.** It is your public address, and `hire_get` needs it. You can also pass `wallet` in the call.
- **The session ends 72 hours after the app created it.** The tools then answer `error: SessionExpired`: copy a new session and repeat the steps.
- **It is separate from the app's session.** Ending one does not end the other. To end a CLI session early, revoke it in the wallet sheet ([Revoke a CLI session](#revoke-a-cli-session)); otherwise it ends at 72 hours.
- **The `puls3` CLI uses the same file.** Both are Node programs on the same SDK, which locks the file between them. If you already seeded the CLI, the server finds the session with no token in its config: set only `PULS3_WALLET`.
- **A session of the earlier Dart server is not read.** It lived in `session.json`; the TypeScript server reads `node-session.json`. Copy a new session once.
- **More on CLI sessions,** including how an automated test gets one without the app: [CLI sessions outside the app](../sdk/sessions.md).

## Tools

| Tool                    | Arguments                                                                | What it does                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| ----------------------- | ------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `catalog_list`          | none                                                                     | Returns every agent in the catalog: id, registry id, name, skills, price, wallet, model and rating.                                                                                                                                                                                                                                                                                                                                                             |
| `catalog_get`           | `id`                                                                     | Returns one agent by its catalog id, for example `agt-007`, or `NotFound`.                                                                                                                                                                                                                                                                                                                                                                                      |
| `hire_start`            | `agentId`, `input`, `requestId`, `wallet` (optional with `PULS3_WALLET`) | Starts a hire of an agent (its registry id) for your wallet and returns `hireUrl` (`<app>/#/hires/<hireId>`, omitted when the app URL is unknown, see [step 1](#1-build-the-server-from-a-clone)), the stored hire (with exact `status`, `null` until `create_job` confirms on chain) and the unsigned `create_job`. It does not sign, fund or send it. `requestId` is an idempotency key: the same one returns the same hire, and it is used exactly as given. |
| `hire_get`              | `hireId`, `wallet` (optional with `PULS3_WALLET`)                        | Returns one hire of your wallet: status, agent, price, input, result and deadlines.                                                                                                                                                                                                                                                                                                                                                                             |
| `hire_prepare_complete` | `hireId`                                                                 | Prepares the unsigned escrow `complete` (approve) of a hire for your wallet to sign. It does not send it.                                                                                                                                                                                                                                                                                                                                                       |
| `hire_prepare_reject`   | `hireId`, `reason`                                                       | Prepares the unsigned escrow `reject` of a hire for your wallet to sign. It does not send it.                                                                                                                                                                                                                                                                                                                                                                   |
| `studio_test_run`       | `draftId`, `input`                                                       | Runs one of your Studio drafts on an input and returns its output. It uses one of your daily test runs. Both arguments are required.                                                                                                                                                                                                                                                                                                                            |

The two prepare tools return the envelope with `"submitted": false`. To approve or reject, open the hire in the app, where your wallet signs. You can check on [stellar.expert](https://stellar.expert/explorer/testnet) that calling them sent no transaction.

## Complete an MCP-started hire

`puls3-mcp` remains strictly keyless ([ADR-0016](../adr/0016-typescript-is-the-only-sdk.md) D3), so `hire_start` creates and persists the hire without signing or sending a transaction. Complete the same `hireId` in the web app today (Option A); headless signing via CLI/SDK (Option B) is a planned follow-up:

- **In the web app (Option A — Freighter wallet):** Open the `hireUrl` returned by `hire_start` (on the public testnet, `https://puls3.org/#/hires/<hireId>`), or find the hire under **My hires -> Needs your action**. Connect the same wallet and click **Sign & fund**. If `create_job` has not landed yet (`status: null`), the app prepares, signs, and submits `create_job` first, then prepares, signs, and submits `fund`. If `create_job` is already confirmed (`status: 'open'`), it skips directly to `fund`.
- **From the terminal (Option B — follow-up for `@puls3_org/cli`):** `@puls3_org/cli` does **not** yet have a command to sign and fund an MCP-started hire by `hireId` — today it only provides `hire get`, `hire prepare-complete`, and `hire prepare-reject`. Headless signing of an existing `hireId` via CLI/SDK is a planned follow-up governed by [ADR-0010](../adr/0010-npm-sdk-signs-with-a-developer-key.md) D3. Until then, `@puls3_org/sdk` only exposes `hire()` (with the same `requestId`) or the lower-level `prepareCreateJob`, `prepareFund`, and `submitEscrowCall` methods.

## Revoke a CLI session

The app creates CLI sessions from the wallet sheet (**Copy session for CLI**). The same sheet lists the wallet's live sessions under that action: each shows its name, when it was created, last used and when it ends, with a **Revoke** button. **Revoke all** ends every one of them. Neither signs out the app. A revoked session can still answer for up to 10 minutes, because access tokens are checked without a database read until they expire.

## When something fails

Every failure is a tool error with one line, `error: <code>: <message>`:

| Code                                           | Meaning                                                                                                                                                | What to do                                                                                                                        |
| ---------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------- |
| `Unreachable`                                  | The server did not answer in 20 seconds, or the connection failed.                                                                                     | An idle testnet server can take that long to wake up. Call the tool once more.                                                    |
| `AgentCatalogUnavailable`                      | The server is up but cannot read the catalog.                                                                                                          | Try again later. The tool never shows that as an empty list.                                                                      |
| `NotFound`                                     | `catalog_get` with an id the catalog does not have.                                                                                                    | Check the id with `catalog_list`.                                                                                                 |
| `AgentNotFound`                                | `hire_start` with a registry id that is unknown or hidden.                                                                                             | Check the id with `catalog_list` or `catalog_get`: `hire_start` takes the agent's registry id (`registryId`), not its catalog id. |
| `SessionUnavailable`                           | A hire or Studio tool, and the server has no session.                                                                                                  | Follow [step 5](#5-the-wallet-session).                                                                                           |
| `SessionExpired`                               | The server refused the session: 72 hours passed, or it was revoked.                                                                                    | Copy a new session in the app and repeat step 5.                                                                                  |
| `SessionFile`                                  | The session file could not be read or written.                                                                                                         | Check the path in the message and its permissions, or set `PULS3_NODE_SESSION_FILE`.                                              |
| `Usage`                                        | An argument is missing or not valid, for example `hire_get` with no wallet.                                                                            | Fix the argument the message names.                                                                                               |
| `InvalidHireTransition` and other server codes | The server refused the call, for example `hire_prepare_complete` on a hire that is not `submitted` (a `completed` or `expired` hire answers this way). | Read the hire with `hire_get` and check its status. The message can be empty; the code is what matters.                           |
| `Internal`                                     | Something unexpected failed inside the server.                                                                                                         | The detail is in the client's MCP log for `puls3` (the server's stderr). Report it with that line.                                |

If the client shows no tools at all, the process did not start. Run the same command in a terminal:

```bash
PULS3_API_URL=https://puls3-hub-on-stellar.api.serverpod.space/ /usr/local/bin/node /Users/you/code/puls3/puls3_mcp_ts/dist/bin/puls3-mcp.js
```

If `PULS3_API_URL` is missing or invalid, or `PULS3_APP_URL` is set and invalid, it prints `error: Usage: ...` to stderr and exits 64. Otherwise it starts and then waits silently on stdin (stop it with Ctrl+C), because stdout carries only the protocol. A wrong path to `node` or to the script, or a clone that was not built (`npm run build`), fails here with Node's own error.
