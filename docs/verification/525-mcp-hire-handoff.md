# Verifying the MCP-to-app hire hand-off (#525)

**Verdict: Does not work as-is — requires a named app change.** A consumer can
start a hire through the MCP server (`hire_start`), and the backend already
supports resuming it with only `hireId`. However, the web app at
[puls3.org](https://puls3.org/) has no UI to sign and fund an unpaid hire
created outside browser `localStorage`: `/hires/:id` renders a passive waiting
screen with no action buttons, `/hires` files unpaid hires under **In
progress** instead of **Needs your action**, and `/agent/:id` starts a
duplicate hire because it only resumes from `localStorage`.

This spike records the evidence for
[issue #525](https://github.com/Zer0-Knowledge-Hack/puls3/issues/525) before
extending the MCP hire tools to mainnet.

## Summary

|                  |                                                                                                                 |
| ---------------- | --------------------------------------------------------------------------------------------------------------- |
| Date             | 2026-12-21                                                                                                      |
| Base commit      | `05e99db9`                                                                                                      |
| Network          | Stellar testnet                                                                                                 |
| Server           | `https://puls3-hub-on-stellar.api.serverpod.space`                                                              |
| Soroban RPC      | `https://soroban-testnet.stellar.org`                                                                           |
| Issue            | [#525](https://github.com/Zer0-Knowledge-Hack/puls3/issues/525)                                                 |
| Verdict          | **Does not work as-is — requires named app change**                                                             |
| On-chain tx hash | None produced in this session (blocked by missing app UI; see [Live check](#live-check-and-transaction-status)) |

## End-to-end trace (MCP client -> server -> web app)

> Note: `hire_start` was not executed live in this session; the **What the
> consumer sees** column below is derived from code inspection and existing
> tests.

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
   `preparedCreateJob`) and no `https://puls3.org/hires/<hireId>` URL.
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

### Why no `SUCCESS` funded-job transaction hash through the app exists

No MCP-started hire was signed or funded through the web app in this session,
and no transaction hash is recorded here. The web app cannot currently execute
that hand-off: `/hires/:id` offers no sign/fund control for
`HireStage.awaitingPayment`, and `/agent/:id` only resumes hires stored in
browser `localStorage`. (Server- and chain-side funded-hire evidence from a
direct API run already exists in [live-hire.md](live-hire.md); that run did
not start from MCP or use the browser app.)

### Existing test evidence confirming this behavior

- `puls3_mcp_ts/test/server.test.ts:378`: `hire_start returns the hire and its unsigned create_job, and sends nothing` verifies `{ hire, preparedCreateJob }` with `status: 'open'`, `submitted: false` inside `preparedCreateJob`, and no app URL.
- `puls3_server/test/hire/hire_query_service_test.dart:720`: `returns only the session wallet hires, newest first` confirms `listMyHires` returns `status: 'open'` hires.
- `puls3_flutter/test/screens/hire_detail_screen_test.dart:515` checks only the `'Awaiting payment'` label for `status: null`; `:530` uses `status: 'open'` and checks `'Waiting for the payment to confirm on Stellar.'` with no explorer button (`'View payment on StellarExpert'`) and no `'Held in escrow'` label (neither test explicitly asserts the absence of a Sign/Pay/Fund button — the view code cited above proves that).
- `puls3_flutter/test/hire/server_hire_gateway_test.dart:832` and `:997-998`: confirm both `status: null` and `status: 'open'` map to `HireStage.awaitingPayment`.
- `puls3_flutter/test/hire/hire_flow_controller_test.dart:182`: `a resumed pending hire reuses its stored reserve and flag` verifies reusing the stored reserve and flag from `HireFlowStore`; that `restore()` reads exclusively from `pendingHireKey(...)` comes from `puls3_flutter/lib/src/hire/hire_flow_controller.dart:117-130`.

## Alternatives considered

| Option              | Approach                                                                                                                                                                                                                                                                                                                                                                                                                                                                            | Pros                                                                                                                                                                                                                                                          | Cons                                                                                                                                                                                                                                                                           |
| ------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **A (Recommended)** | **Add hand-off completion to the web app**: add a **Sign & fund** flow on `/hires/:id` when `stage == HireStage.awaitingPayment` calling the existing `prepareCreateJob(hireId)` (when `status == null`) -> Freighter sign -> `submit` -> `prepareFund(hireId)` -> Freighter sign -> `submit`; classify unpaid hires in **Needs your action** on `/hires`; return a deep link (`https://puls3.org/hires/<hireId>`) from `hire_start`; update `docs/mcp/setup.md`.                   | Keeps MCP keyless (preserves ADR-0016 D3). Preserves Freighter signing for consumer wallets. Reuses existing server endpoints and `ServerHireGateway` with zero or minimal server changes (only `_needsAction` if server-side tab classification is updated). | Requires a small, scoped change in `puls3_flutter` plus a deep link string in `puls3_mcp_ts` and doc updates before mainnet rollout.                                                                                                                                           |
| **B**               | **CLI / SDK local-key signing (follow-up)**: add headless signing of an existing `hireId` via `@puls3_org/cli` / `@puls3_org/sdk` using a local keypair guarded by [ADR-0010](../adr/0010-npm-sdk-signs-with-a-developer-key.md) D3. Today `@puls3_org/cli` only has `hire get`, `hire prepare-complete`, and `hire prepare-reject`, and `@puls3_org/sdk` only exposes `hire()` with the same `requestId` or lower-level `prepareCreateJob`, `prepareFund`, and `submitEscrowCall`. | Fits headless, scripted, or developer-wallet flows without opening a browser.                                                                                                                                                                                 | Does not work for consumers whose wallet lives in Freighter, requires managing a local secret key, and requires a follow-up CLI/SDK command to sign an existing `hireId`.                                                                                                      |
| **C**               | **MCP holds a signing key**: let `puls3-mcp` sign and submit `create_job` and `fund` directly.                                                                                                                                                                                                                                                                                                                                                                                      | Zero browser hop.                                                                                                                                                                                                                                             | Violates [ADR-0016](../adr/0016-typescript-is-the-only-sdk.md) D3 (read and prepare only) and expands blast radius to any compromise or prompt-injection in the MCP client/host. Only appropriate as a separate explicit opt-in developer mode, not the default consumer flow. |

## Decision

The MCP-to-app hire hand-off did **not** work as-is on `05e99db9`. We adopt
**Option A + B combined** as the target architecture, keeping `puls3-mcp`
strictly keyless ([ADR-0016](../adr/0016-typescript-is-the-only-sdk.md) D3):
**Option A (web app)** is implemented on this branch, while **Option B
(headless CLI/SDK signing)** is a planned follow-up for the same persisted
`hireId`:

- **Option A (consumer web app, implemented in this branch):**
  - Classify unpaid hires (`status == null || status == 'open'`) under **Needs
    your action** in `HireSummaryItem.tab` (`puls3_flutter`).
  - Add a **Sign & fund** flow on `/hires/:id` (`HireDetailScreen` /
    `HireDetailView`) for `HireStage.awaitingPayment` reusing
    `ensureSignedIn`, `prepareCreateJob` (skipped when `status == 'open'`),
    `submit`, `prepareFund`, and `submit` through the connected wallet.
  - Return `hireUrl: https://puls3.org/hires/<hireId>` from `hire_start` in
    `puls3_mcp_ts/src/server.ts`, preserve `hire.status` as returned by the
    server (no `null` -> `'open'` coercion), and point `preparedCreateJob.next`
    to that URL (noting CLI headless signing is not yet available).
  - Document the hand-off in `docs/mcp/setup.md`.
- **Option B (developer CLI/SDK, follow-up under ADR-0010 D3):**
  - `@puls3_org/cli` currently only offers `hire get`, `hire prepare-complete`,
    and `hire prepare-reject` — it cannot sign or fund an MCP-started hire by
    `hireId` today. Headless signing of the same `hireId` is a follow-up;
    today `@puls3_org/sdk` only exposes `hire()` with the same `requestId` or
    the lower-level `prepareCreateJob`, `prepareFund`, and `submitEscrowCall`
    methods.

Option C (giving MCP a signing key) is rejected because it violates
ADR-0016 D3's read-and-prepare-only boundary and widens the blast radius of
any MCP client or host compromise.

### Implementation status

- **Code and unit/widget tests:** Implemented in this branch (`puls3_flutter`,
  `puls3_mcp_ts`, and `docs/mcp/setup.md`).
- **Live testnet funded-hire tx hash:** Not yet produced in this session; no
  tx hash is fabricated here. Verify end-to-end with a real testnet wallet
  before extending MCP hire tools to mainnet.
