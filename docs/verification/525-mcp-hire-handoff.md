# Verifying the MCP-to-app hire hand-off (#525)

**Verdict: the hand-off works with the app change of #540.** On 2026-12-30 a hire
started with `hire_start` was signed, funded and approved with Freighter in the
production web app, see
[Browser run with Freighter](#browser-run-with-freighter-on-2026-12-30).

The first check, on `05e99db9` (2026-12-21), found that it did **not** work: the
backend could resume a hire with only `hireId`, but the web app had no way to
sign and fund an unpaid hire created outside browser `localStorage`. `/hires/:id`
was a passive waiting screen, `/hires` filed unpaid hires under **In progress**,
and `/agent/:id` started a duplicate hire. The trace and the break points below
describe that first state.

This spike records the evidence for
[issue #525](https://github.com/Zer0-Knowledge-Hack/puls3/issues/525) before
extending the MCP hire tools to mainnet.

## Summary

|                  |                                                                                                                                                                                                                                                                                 |
| ---------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Date             | 2026-12-21                                                                                                                                                                                                                                                                      |
| Base commit      | `05e99db9`                                                                                                                                                                                                                                                                      |
| Network          | Stellar testnet                                                                                                                                                                                                                                                                 |
| Server           | `https://puls3-hub-on-stellar.api.serverpod.space`                                                                                                                                                                                                                              |
| Soroban RPC      | `https://soroban-testnet.stellar.org`                                                                                                                                                                                                                                           |
| Issue            | [#525](https://github.com/Zer0-Knowledge-Hack/puls3/issues/525)                                                                                                                                                                                                                 |
| Verdict          | **Works with the app change of #540** (did not work on `05e99db9`)                                                                                                                                                                                                              |
| On-chain tx hash | `create_job`: `8d40e678fc6ff251f59b7da530a610aaace30d0d4e717eb9fae9235e613fd3a7` (ledger `6373419`, `SUCCESS`) · `fund`: `7c4755e7861d49a7b127eb033c62b63a4e12c81782d1e10f8032d2af7e668e3d` (ledger `6373421`, `SUCCESS`); see [Live check](#live-check-and-transaction-status) |

## End-to-end trace (MCP client -> server -> web app)

> Note: this trace describes `05e99db9`, before this branch. It is derived from
> code inspection and existing tests; the live run on this branch is recorded
> below.

| Step | Component                   | Call / route                                                                                 | Persisted or returned state                                                                                                                                                                                                                                                                                                                                            | What the consumer sees                                                                                                                                                                                                         | Evidence                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| ---- | --------------------------- | -------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1    | MCP server                  | `hire_start(agentId, input, requestId, wallet?)`                                             | Calls `sdk.createHire(...)`. Returns `{ hire: { id, status, agentId, consumer, priceUsdcStroops, priceUsdc }, preparedCreateJob: { preparationId, purpose, signer, networkPassphrase, unsignedTransactionXdr, expiresAt, submitted: false, next } }`. `status` is coerced to `'open'` when server returns `null`. No top-level `submitted` field and no app deep link. | JSON with `hire.id` and unsigned `create_job` envelope. `next` says to sign and submit from the wallet ("the app does this") without naming a URL or route.                                                                    | `puls3_mcp_ts/src/server.ts:401-437`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| 2    | Server                      | `HireEndpoint.createHire` -> `HireService.createHire`                                        | Stores hire row with `jobId: null` and `status: null` plus the `create_job` preparation in one DB transaction. `requestId` is checked for idempotency per consumer.                                                                                                                                                                                                    | Not visible in the MCP response as `null` because `startedHireJson` substitutes `'open'`.                                                                                                                                      | `puls3_server/lib/src/hire/hire_endpoint.dart:65-103`, `puls3_server/lib/src/hire/hire_service.dart:107-229`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| 3    | Docs                        | User reads MCP setup guide                                                                   | States the MCP server cannot sign/fund/submit and that `hire_start` leaves the hire `open` "until your wallet signs in the app". Header only mentions approving, rejecting, or deploying in the app.                                                                                                                                                                   | No route or instructions explain how to finish paying an MCP-started hire.                                                                                                                                                     | `docs/mcp/setup.md:7`, `docs/mcp/setup.md:113`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| 4    | Web app                     | `/hires` (`MyHiresScreen` -> `MyHiresView`)                                                  | Calls `HireEndpoint.listMyHires`, which returns all hires of the session wallet with no `status` or `jobId` filter (newest first, cap 100). `HireQueryService._needsAction` returns `false` for `status == null` and `HireStatus.open`. `HireSummaryItem.tab` maps those rows to `HireListTab.inProgress`.                                                             | The unpaid hire is labeled **Waiting for payment**, but sits under **In progress** rather than **Needs your action**. `initialTab` opens **Needs your action** if any submitted/failed hire exists, otherwise **In progress**. | `puls3_server/lib/src/hire/hire_endpoint.dart:186-202`, `puls3_server/lib/src/hire/serverpod_hire_repository.dart:153-168`, `puls3_server/lib/src/hire/hire_query_service.dart:139-151`, `puls3_flutter/lib/src/hire/hire_gateway.dart:157-163`, `puls3_flutter/lib/src/screens/my_hires_screen.dart:193-195`, `puls3_flutter/lib/src/ui/organisms/my_hires_view.dart:231`, `puls3_flutter/lib/l10n/app_en.arb:648`                                                                                                                                                                                                                                     |
| 5    | Web app                     | `/hires/:id` (`HireDetailScreen` -> `HireDetailView`)                                        | Calls `HireEndpoint.getHire(hireId, consumer)`. Maps both `status == null` and `status == 'open'` to `HireStage.awaitingPayment`. `isFinal` is `false`, so the screen polls every 4 seconds. `showApproveAt`, `showRejectAt`, `canClaimRefundAt`, and `canRate` are all `false`.                                                                                       | Shows status chip **Awaiting payment**, step 1 active with `"Waiting for the payment to confirm on Stellar."`, and `_note` returns `null`. **There is no Sign, Pay, Fund, or Cancel button anywhere on this screen.**          | `puls3_flutter/lib/src/app.dart:84-96`, `puls3_flutter/lib/src/hire/hire_gateway.dart:171`, `puls3_flutter/lib/src/hire/hire_gateway.dart:199-203`, `puls3_flutter/lib/src/hire/hire_gateway.dart:398`, `puls3_flutter/lib/src/hire/hire_gateway.dart:431-482`, `puls3_flutter/lib/src/screens/hire_detail_screen.dart:43`, `puls3_flutter/lib/src/screens/hire_detail_screen.dart:164`, `puls3_flutter/lib/src/ui/organisms/hire_detail_view.dart:402`, `puls3_flutter/lib/src/ui/organisms/hire_detail_view.dart:427`, `puls3_flutter/lib/src/ui/organisms/hire_detail_view.dart:452`, `puls3_flutter/lib/src/ui/organisms/hire_detail_view.dart:478` |
| 6    | Web app (alternate attempt) | `/agent/:id` (`AgentDetailScreen` -> `showHireSheet` -> `HireSheet` -> `HireFlowController`) | `HireFlowController.restore(consumer)` only reads `BrowserHireFlowStore` (`localStorage`) under `puls3.hire.pending.$consumer.$agent`. An MCP client never writes browser `localStorage`.                                                                                                                                                                              | Shows an empty hire form with no `resumedInput`. Confirming calls `_newRequestId()` and creates a **duplicate hire** instead of signing the MCP-started one.                                                                   | `puls3_flutter/lib/src/app.dart:71-73`, `puls3_flutter/lib/src/screens/agent_detail_screen.dart:163`, `puls3_flutter/lib/src/hire/hire_flow_controller.dart:40-46`, `puls3_flutter/lib/src/hire/hire_flow_controller.dart:117-130`, `puls3_flutter/lib/src/hire/hire_flow_controller.dart:309`, `puls3_flutter/lib/src/hire/hire_flow_controller.dart:329-330`, `puls3_flutter/lib/src/hire/hire_flow_controller.dart:352`, `puls3_flutter/lib/src/hire/hire_flow_store.dart:68-69`, `puls3_flutter/lib/src/hire/hire_flow_store_web.dart:5-6`, `puls3_flutter/lib/src/hire/hire_flow_store_web.dart:23-26`                                             |

### Exact break points

1. **No sign-and-fund UI on `/hires/:id`**: `HireDetailScreen` and
   `HireDetailView` have no action button for `HireStage.awaitingPayment` — the
   consumer is left on a passive polling screen that waits forever for a
   payment that cannot be initiated there.
2. **No deep link from `hire_start`**: `startedHireJson` returns
   `{ hire, preparedCreateJob }` (with `submitted: false` inside
   `preparedCreateJob`) and no `https://puls3.org/#/hires/<hireId>` URL.
   `startedHireJson` also coerces `status: null` to `'open'`, obscuring whether
   `create_job` has actually landed on chain yet.
3. **Misleading tab placement on `/hires`**: Unpaid hires have
   `needsAction == false` on the server, so they are grouped under **In
   progress** instead of **Needs your action**.
4. **`localStorage`-only resume on `/agent/:id`**: Resuming requires
   `pendingHireKey(consumer, agent)` in browser `localStorage`, which an
   external MCP client cannot populate.
5. **Documentation gap in `docs/mcp/setup.md`**: Setup docs tell users to sign
   in the app after `hire_start` without pointing to a route, while the app
   does not yet support completing that hand-off.

## Server-side readiness check

No server contract change is required to resume an MCP-started hire from
`/hires/:id`. The backend already exposes everything the web app needs using
only `hireId` (no `requestId` required):

| Capability                                                                   | Behavior & constraints                                                                                                                                                                                                                                                                                                                  | Evidence                                                                                                                                                                                                                                                                                                                                                                                                                             |
| ---------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `HireEndpoint.prepareCreateJob(hireId)`                                      | Takes only `hireId`. Requires session wallet matching `hire.consumer` (`_ownedHire`, else `HireNotFound` / `HireNotOwned`). Allowed when `hire.status == null`. Supersedes any prior preparation in a DB transaction (`supersedeCurrent`), builds a fresh unsigned `create_job` using the agent's current live wallet and `hire.price`. | `puls3_server/lib/src/hire/hire_endpoint.dart:128-132`, `puls3_server/lib/src/hire/escrow_relay_service.dart:118-121`, `puls3_server/lib/src/hire/escrow_relay_service.dart:169-173`, `puls3_server/lib/src/hire/escrow_relay_service.dart:194-201`, `puls3_server/lib/src/hire/escrow_relay_service.dart:229`, `puls3_server/lib/src/hire/escrow_relay_service.dart:631`, `puls3_server/lib/src/hire/escrow_relay_service.dart:643` |
| `HireEndpoint.prepareFund(hireId)`                                           | Takes only `hireId`. Same ownership check. Allowed when `hire.status == HireStatus.open`. Calls `fund_with_reserve` when `hire.subcontractReserve > 0`, else `fund`. Blocks duplicates with `SubmissionInProgress`, `OutcomeUnknown`, or `PaymentAlreadySubmitted`.                                                                     | `puls3_server/lib/src/hire/hire_endpoint.dart:135-136`, `puls3_server/lib/src/hire/escrow_relay_service.dart:123`, `puls3_server/lib/src/hire/escrow_relay_service.dart:183-189`, `puls3_server/lib/src/hire/escrow_relay_service.dart:592`, `puls3_server/lib/src/hire/escrow_relay_service.dart:608`, `puls3_server/lib/src/hire/escrow_relay_service.dart:644`                                                                    |
| `HireEndpoint.submitEscrowCall(hireId, preparationId, signedTransactionXdr)` | Verifies ownership, preparation existence (`PreparationNotFound`), not superseded (`PreparationExpired: superseded`), not expired (`PreparationExpired: timeBounds`), body equality (`EnvelopeMismatch`), and signature (`InvalidTransactionSignature`). Idempotent per `preparationId` via `findByPreparation`.                        | `puls3_server/lib/src/hire/hire_endpoint.dart:205-217`, `puls3_server/lib/src/hire/escrow_relay_service.dart:369-451`                                                                                                                                                                                                                                                                                                                |
| Preparation expiry & job duration                                            | Both durations are mandatory environment settings with no hardcoded defaults (`PULS3_ESCROW_PREPARATION_VALIDITY_SECONDS`, `PULS3_HIRE_JOB_DURATION_SECONDS`); missing or invalid values raise `HireConfigurationMissing`.                                                                                                              | `puls3_server/lib/src/hire/hire_relay_config.dart:15-25`                                                                                                                                                                                                                                                                                                                                                                             |
| `HireEndpoint.listMyHires()` / `getHire(hireId, consumer)`                   | `listByConsumer` filters only by `consumer` (no status or `jobId` filter), returning unpaid hires (`status == null` and `status == 'open'`). `getHire` returns unpaid hires with `expiresAt: null` until `jobId` is bound.                                                                                                              | `puls3_server/lib/src/hire/serverpod_hire_repository.dart:153-168`, `puls3_server/lib/src/hire/hire_query_service.dart:81-131`, `puls3_server/lib/src/hire/hire_query_service.dart:176-224`                                                                                                                                                                                                                                          |
| Flutter gateway already supports resume                                      | `ServerHireGateway.prepareCreateJob`, `prepareFund`, and `submit` already exist; `prepareFund` polls past `InvalidHireTransition` (when `status == null`) and `SubmissionInProgress` every 3 seconds up to 2 minutes (`confirmationTimeout`).                                                                                           | `puls3_flutter/lib/src/hire/server_hire_gateway.dart:85-87`, `puls3_flutter/lib/src/hire/server_hire_gateway.dart:201-217`, `puls3_flutter/lib/src/hire/server_hire_gateway.dart:462-464`                                                                                                                                                                                                                                            |

## Live check and transaction status

### Read-only testnet checks executed on 2026-12-21

Public catalog check:

```powershell
$r = Invoke-RestMethod -Method Post -Uri "https://puls3-hub-on-stellar.api.serverpod.space/agent/list" -ContentType "application/json" -Body "{}" -TimeoutSec 25
"agent_count=$($r.Count)"
$r | Where-Object { $_.registryId -eq 30 } | Select-Object -First 1 | ConvertTo-Json -Compress
```

Observed output (HTTP 200, exit code 0):

```text
agent_count=24
{"__className__":"AgentSummary","id":"studio-4","registryId":30,"name":"Soroban Pre-Audit","description":"Paste a Soroban smart contract (Rust) and get a security pre-audit before paying for a full audit: findings ranked by severity, the exact function affected, why it is exploitable and a concrete fix.","skills":["soroban-security-review","authorization-checks","storage-and-ttl-review","arithmetic-and-overflow-checks"],"priceUsdcStroops":5000000,"wallet":"GDQHKMYJLDOMS5YDOS3MQ2XRTCSKK3VBUYHJAIHR4H7FSPETQCOTNFBB","model":"@cf/meta/llama-3.3-70b-instruct-fp8-fast","rating":4.17,"paidHireCount":2,"hireable":true}
```

Soroban testnet RPC health check:

```powershell
Invoke-RestMethod -Method Post -Uri "https://soroban-testnet.stellar.org" -ContentType "application/json" -Body '{"jsonrpc":"2.0","id":1,"method":"getHealth"}' -TimeoutSec 15 | ConvertTo-Json -Compress
```

Observed output (exit code 0):

```json
{"jsonrpc":"2.0","id":1,"result":{"status":"healthy","latestLedger":6372619,"latestLedgerCloseTime":"1797886752","oldestLedger":6251660,"oldestLedgerCloseTime":"1797281953","ledgerRetentionWindow":120960}}
```

### Live MCP-started testnet hire executed on 2026-12-21

After implementing Option A on this branch, a real testnet hire was started through `puls3_mcp_ts/dist/server.js` (`callTool('hire_start', ...)`) and funded using the exact resume-by-`hireId` endpoints that the Flutter **Sign & fund** flow calls (`submitEscrowCall` for `create_job`, then `prepareFund(hireId)` → `submitEscrowCall` for `fund`). Signing was performed programmatically with the `alice` testnet identity and `@puls3_org/sdk`'s `checkPreparedTransaction` guard (not via a manual Freighter browser click):

| Field            | Value                                                                                                                                                                                                                                                    |
| ---------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Date (UTC)       | `2026-12-21T22:05Z–22:06Z`                                                                                                                                                                                                                               |
| Consumer         | `GABKNX5HWXUYTWF6ORIKYO2NHTAPJ67OIF46TPP2IEMVGWXGBQXIHF5H` (`alice`)                                                                                                                                                                                     |
| Agent            | `studio-17` (`registryId: 51`, _Puls3 Demo Summarizer 202612012029_), `1000000` stroops (`0.10 USDC`)                                                                                                                                                    |
| Request ID       | `mcp-525-b493e4cc-7539-42e8-a431-7a6f00216c7c`                                                                                                                                                                                                           |
| MCP `hire_start` | `hireId: 31`, `status: null`, `hireUrl: https://puls3.org/hires/31` (as returned then; fixed since to `https://puls3.org/#/hires/31`), `submitted: false`                                                                                                |
| Escrow job ID    | `50`                                                                                                                                                                                                                                                     |
| `create_job` tx  | [`8d40e678fc6ff251f59b7da530a610aaace30d0d4e717eb9fae9235e613fd3a7`](https://stellar.expert/explorer/testnet/tx/8d40e678fc6ff251f59b7da530a610aaace30d0d4e717eb9fae9235e613fd3a7) — ledger `6373419` (`2026-12-21T22:05:52Z`), Soroban RPC **`SUCCESS`** |
| `fund` tx        | [`7c4755e7861d49a7b127eb033c62b63a4e12c81782d1e10f8032d2af7e668e3d`](https://stellar.expert/explorer/testnet/tx/7c4755e7861d49a7b127eb033c62b63a4e12c81782d1e10f8032d2af7e668e3d) — ledger `6373421` (`2026-12-21T22:06:02Z`), Soroban RPC **`SUCCESS`** |

Both transactions were checked on Horizon testnet (`successful: true`) and Soroban testnet RPC (`getTransaction` returned `status: "SUCCESS"`). The browser click with Freighter was done on 2026-12-30, see the next section.

**Known gap (follow-up):** an unpaid hire stays in **Needs your action**
indefinitely. It has no `expired_at` until `create_job` lands, and the app has no
way to cancel it.

### Browser run with Freighter on 2026-12-30

The MCP server was built from a clean checkout of `main` (`ce407092`) and used
over stdio against `https://puls3-testnet.api.serverpod.space/`. The hire was
completed at `https://puls3.org` with the Freighter extension. The clicks were
scripted on the desktop, with the authorization of the wallet's owner, and each
escrow envelope was decoded before it was confirmed.

| Field           | Value                                                                                                                                                                                                          |
| --------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Consumer        | `GCCB4MKFLRRD4HBXNGMXQMIIU5TSYX2TBAQIQRIGE5LSILPW77E44GOZ`                                                                                                                                                     |
| Agent           | Writing Tutor (`registryId: 55`), `5000000` stroops (`0.50 USDC`)                                                                                                                                              |
| Request ID      | `mcp-525-2026-12-30-a`                                                                                                                                                                                         |
| Escrow          | `CCFZ6NLPBVZ3NVJLN2S5UFCU6Z5WUR6DUAUGGKEFUL6VUNQ5QGA553ZO` (0.3.0), job `6`                                                                                                                                    |
| `create_job` tx | [`be626fc65fbc84151e2ece546ca8df4577623a25be8d86d5b7d58a064b6df37c`](https://stellar.expert/explorer/testnet/tx/be626fc65fbc84151e2ece546ca8df4577623a25be8d86d5b7d58a064b6df37c), ledger `6526998`, `SUCCESS` |
| `fund` tx       | [`f4d5f436199de16fbb18d0a2a72a24d922636e4c3cd52df6545c7b3f9163d739`](https://stellar.expert/explorer/testnet/tx/f4d5f436199de16fbb18d0a2a72a24d922636e4c3cd52df6545c7b3f9163d739), ledger `6527005`, `SUCCESS` |
| `complete` tx   | [`83317101a53c6de4d7299e8675ef497ae1b47e1678cc785220fea6dadcb8089c`](https://stellar.expert/explorer/testnet/tx/83317101a53c6de4d7299e8675ef497ae1b47e1678cc785220fea6dadcb8089c), ledger `6527022`, `SUCCESS` |

The three statuses come from `getTransaction` on the Soroban testnet RPC.

What the consumer did and saw:

1. In the wallet panel, **Copy session for CLI** created a session, and the MCP
   server received it once as `PULS3_REFRESH_TOKEN`.
2. `hire_start` returned `hireId: 2`, `status: null`, `submitted: false` and
   `hireUrl: https://puls3.org/#/hires/2`.
3. That link, with the wallet signed in, showed **Awaiting payment**, the task,
   the agent, the price, the escrow and the **Sign & fund** button.
4. **Sign & fund** asked for two Freighter signatures: `create_job`, then `fund`,
   whose only transfer was `0.50 USDC` from the consumer to the escrow.
5. The page moved to **Funded · Running** by itself, and `hire_get` returned
   `status: "funded"` and `jobId: 6`.
6. The agent delivered in under a minute. **Approve** asked for one more
   signature, and the page and `hire_get` showed the hire as completed.

Seen on the way, none of them blocking: before any signature the first step says
"Waiting for the payment to confirm on Stellar", the approval deadline is a raw
ISO timestamp, the result shows its Markdown marks, and with the app in Spanish
the page mixes both languages.

### Existing test evidence confirming this behavior

These references describe the tests on `05e99db9`, before this branch.

- `puls3_mcp_ts/test/server.test.ts:378`: `hire_start returns the hire and its unsigned create_job, and sends nothing` verifies `{ hire, preparedCreateJob }` with `status: 'open'`, `submitted: false` inside `preparedCreateJob`, and no app URL.
- `puls3_server/test/hire/hire_query_service_test.dart:720`: `returns only the session wallet hires, newest first` confirms `listMyHires` returns `status: 'open'` hires.
- `puls3_flutter/test/screens/hire_detail_screen_test.dart:515` checks only the `'Awaiting payment'` label for `status: null`; `:530` uses `status: 'open'` and checks `'Waiting for the payment to confirm on Stellar.'` with no explorer button (`'View payment on StellarExpert'`) and no `'Held in escrow'` label (neither test explicitly asserts the absence of a Sign/Pay/Fund button — the view code cited above proves that).
- `puls3_flutter/test/hire/server_hire_gateway_test.dart:832` and `:997-998`: confirm both `status: null` and `status: 'open'` map to `HireStage.awaitingPayment`.
- `puls3_flutter/test/hire/hire_flow_controller_test.dart:182`: `a resumed pending hire reuses its stored reserve and flag` verifies reusing the stored reserve and flag from `HireFlowStore`; that `restore()` reads exclusively from `pendingHireKey(...)` comes from `puls3_flutter/lib/src/hire/hire_flow_controller.dart:117-130`.

## Alternatives considered

| Option              | Approach                                                                                                                                                                                                                                                                                                                                                                                                                                                                            | Pros                                                                                                                                                                                                                                                          | Cons                                                                                                                                                                                                                                                                           |
| ------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **A (Recommended)** | **Add hand-off completion to the web app**: add a **Sign & fund** flow on `/hires/:id` when `stage == HireStage.awaitingPayment` calling the existing `prepareCreateJob(hireId)` (when `status == null`) -> Freighter sign -> `submit` -> `prepareFund(hireId)` -> Freighter sign -> `submit`; classify unpaid hires in **Needs your action** on `/hires`; return a deep link (`https://puls3.org/#/hires/<hireId>`) from `hire_start`; update `docs/mcp/setup.md`.                 | Keeps MCP keyless (preserves ADR-0016 D3). Preserves Freighter signing for consumer wallets. Reuses existing server endpoints and `ServerHireGateway` with zero or minimal server changes (only `_needsAction` if server-side tab classification is updated). | Requires a small, scoped change in `puls3_flutter` plus a deep link string in `puls3_mcp_ts` and doc updates before mainnet rollout.                                                                                                                                           |
| **B**               | **CLI / SDK local-key signing (follow-up)**: add headless signing of an existing `hireId` via `@puls3_org/cli` / `@puls3_org/sdk` using a local keypair guarded by [ADR-0010](../adr/0010-npm-sdk-signs-with-a-developer-key.md) D3. Today `@puls3_org/cli` only has `hire get`, `hire prepare-complete`, and `hire prepare-reject`, and `@puls3_org/sdk` only exposes `hire()` with the same `requestId` or lower-level `prepareCreateJob`, `prepareFund`, and `submitEscrowCall`. | Fits headless, scripted, or developer-wallet flows without opening a browser.                                                                                                                                                                                 | Does not work for consumers whose wallet lives in Freighter, requires managing a local secret key, and requires a follow-up CLI/SDK command to sign an existing `hireId`.                                                                                                      |
| **C**               | **MCP holds a signing key**: let `puls3-mcp` sign and submit `create_job` and `fund` directly.                                                                                                                                                                                                                                                                                                                                                                                      | Zero browser hop.                                                                                                                                                                                                                                             | Violates [ADR-0016](../adr/0016-typescript-is-the-only-sdk.md) D3 (read and prepare only) and expands blast radius to any compromise or prompt-injection in the MCP client/host. Only appropriate as a separate explicit opt-in developer mode, not the default consumer flow. |

## Decision

The MCP-to-app hire hand-off did **not** work as-is on `05e99db9`, so we adopt **Option A**, implemented in #540 and confirmed with Freighter on 2026-12-30, with **Option B** as a planned follow-up for the same persisted `hireId`, keeping `puls3-mcp` keyless ([ADR-0016](../adr/0016-typescript-is-the-only-sdk.md) D3). Under Option A, unpaid hires (`status` `null` or `'open'`) appear under **Needs your action**, `/hires/:id` offers **Sign & fund** through the connected wallet (skipping `prepareCreateJob` when `status` is `'open'`), `hire_start` returns `hireUrl` (`https://puls3.org/#/hires/<hireId>`, since the app uses hash URLs; another server's app comes from `PULS3_APP_URL`) with the server's `status` unchanged, and `docs/mcp/setup.md` documents the hand-off. Option B is headless signing under [ADR-0010](../adr/0010-npm-sdk-signs-with-a-developer-key.md) D3: today `@puls3_org/cli` only offers `hire get`, `hire prepare-complete` and `hire prepare-reject`, and `@puls3_org/sdk` only `hire()` with the same `requestId` or the lower-level `prepareCreateJob`, `prepareFund` and `submitEscrowCall`. Option C, giving MCP a signing key, is rejected because it breaks ADR-0016 D3 and widens the blast radius of a compromised MCP client or host.

### Implementation status

- **Code and unit/widget tests:** Implemented in #540 (`puls3_flutter`,
  `puls3_mcp_ts`, and `docs/mcp/setup.md`).
- **Live testnet funded hire:** recorded above twice: signed with `alice` through
  the SDK on 2026-12-21, and signed with Freighter in the production web app on
  2026-12-30.
