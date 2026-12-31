# ADR-0017: Public network support in the SDK and the network guard

- **Status:** Accepted (2026-12-30), on the approval of #530. Its network guard was implemented (#538) while it was marked Proposed (note 2026-12-30).
- **Implementation:** Partial (checked 2026-12-30). `@puls3_org/sdk` `0.3.2` includes `KeyNetworkMismatch` and the public-network checks in `puls3_sdk_ts/src/network.ts`, `key_network.ts`, `guard.ts` and `errors.ts`, with empty mainnet contract pins. Since 0.3.0 the testnet `maxFeeBps` is `300`, not `0` as the table below says (#592). Open: `puls3_cli_ts/src/keys.ts` still hardcodes `network: 'testnet'` and the CLI has no exit `77` for `KeyNetworkMismatch` (#584); mainnet contract pins wait for the mainnet deploy (#568) and the SDK release that carries them (#570); valid calls above the D3 fee cap are refused (#622).
- **Date:** 2026-12-21
- **Issue:** #524 (Instaward 2 deliverable 1, SOW2 · Week 1)
- **Amends:** [ADR-0010](0010-npm-sdk-signs-with-a-developer-key.md) (D3 rule 1 and Open decision 2)
- **Related:** [ADR-0003](0003-payment-rail-and-custody.md) (custody) · [ADR-0010](0010-npm-sdk-signs-with-a-developer-key.md) (developer-key signing) · [ADR-0015](0015-branching-and-artifact-versioning.md) (artifact versioning) · [ADR-0016](0016-typescript-is-the-only-sdk.md) (TypeScript-only SDK) · #469 (CLI session signing keys, out of scope)

## Decision summary

`@puls3_org/sdk` may sign on the Stellar public network (`mainnet` / `public`) **only** when the caller explicitly opts in to the public network, the signer's recorded network matches the signing network, and the mainnet safety limits pass. This ADR proposes the resolution of [ADR-0010](0010-npm-sdk-signs-with-a-developer-key.md) open decision 2 and specifies the design before implementing it in the follow-up SDK network issue.

- **A key signs only on the network it belongs to.** Any mismatch fails locally before signing with `KeyNetworkMismatch` (extends `SigningRefused`, `rule: 'network'`).
- **Legacy keys remain testnet keys.** Existing keys without a `network` tag continue to work on `testnet` with zero action required from their owners.
- **Public network is opt-in and stricter.** `TESTNET` stays the default; mainnet requires non-null pins, forbids raising the limits above their mainnet caps, and forbids automatic funding (Friendbot). The numeric limits start at today's testnet values, except `maxFeeBps`, which follows #523.

## Context

[ADR-0010](0010-npm-sdk-signs-with-a-developer-key.md) D3 rule 1 restricted signing to Stellar testnet (`Test SDF Network ; September 2015`) and left open decision 2:

> "Whether the SDK may sign on the public network, and with which extra limits. Out of week 3, which is testnet only."

On `main`, the TypeScript SDK (`puls3_sdk_ts/src/network.ts`) refuses `Networks.PUBLIC` in both `withNetwork` and `guard.ts` (`checkNetwork`). The SDK reads its network passphrase, contract IDs, and pinning values from `Puls3Network`, never from the server's answer.

Before relaxing that block for mainnet, the repository needs three contracts locked down:

1. How every key source records its network and how pre-rule keys are classified.
2. A testable decision matrix covering every `(keyNetwork, signingNetwork)` combination.
3. The extra limits applied on mainnet and the exact refusal error across SDK, CLI, and MCP.

## Decision

### D1. Network identifiers and key network recording

Two canonical network identifiers cover Stellar's standard networks:

| Identifier | Alias used in prose | Stellar network passphrase                       |
| ---------- | ------------------- | ------------------------------------------------ |
| `testnet`  | testnet             | `Test SDF Network ; September 2015`              |
| `public`   | mainnet             | `Public Global Stellar Network ; September 2015` |

`PULS3_NETWORK` is read by both `@puls3_org/sdk` and `@puls3_org/mcp`. The MCP server accepts `testnet`, `mainnet` and `public`, where `public` and `mainnet` select the same network. The SDK accepts `testnet` and `public` only; accepting `mainnet` there is left to a later release.

Each key source records its network as follows:

| Surface / key source                                                               | How network is recorded                                                                                          | Allowed values                                  | Notes                                                                              |
| ---------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------- | ----------------------------------------------- | ---------------------------------------------------------------------------------- |
| CLI `KeyStore` (`<keysDir>/<name>.json`, `SavedKey` in `puls3_cli_ts/src/keys.ts`) | JSON field `network`                                                                                             | `'testnet' \| 'public'`                         | Written at key creation time. Unknown values MUST be rejected rather than coerced. |
| SDK `keypairSigner(secret, options?)` (`puls3_sdk_ts/src/signer.ts`)               | Optional `options.network` exposed on `Puls3Signer.network`                                                      | `'testnet' \| 'public'` or custom sandbox label | Never echoes `secret` in errors, `toString`, `toJSON`, or `util.inspect`.          |
| Environment configuration (`PULS3_SECRET_KEY`)                                     | Paired with `PULS3_NETWORK` (overridden by `keypairSignerFromEnvironment(env, { network })` when passed in code) | `'testnet' \| 'public'`                         | Secret MUST come from env or file, never from a CLI flag.                          |
| Custom `Puls3Signer` (KMS, hardware key)                                           | Optional `readonly network?: Puls3KeyNetwork` property                                                           | `'testnet' \| 'public'` or custom sandbox label | Allows external signers to declare their network without exposing secrets.         |

#### Legacy key classification

Keys created before this rule do not break and require no migration from their owners:

- Existing `SavedKey` JSON files with `network: "testnet"` **or** with a missing/omitted `network` field are classified as **`testnet`**.
- Untagged `keypairSigner(secret)` calls (no `options.network`), untagged `PULS3_SECRET_KEY` environment signers (no explicit network binding), and custom `Puls3Signer` implementations with `network === undefined` are classified as **`testnet`**.
- Existing keys therefore continue to sign on `testnet` without any user action, and are refused on `public` (mainnet).
- In `puls3_cli_ts/src/keys.ts`, `fileKeyStore().parse()` currently assigns `network: 'testnet'` unconditionally. The implementation MUST preserve `'public'` when present, default missing/omitted to `'testnet'`, and reject any other value.

### D2. The network guard rule (replaces ADR-0010 D3 rule 1)

Before signing any `PreparedTransaction`, `SorobanAuthorizationEntry`, or SEP-10 login challenge, the SDK evaluates both:

1. **Envelope match:** `prepared.networkPassphrase` (or `challenge.networkPassphrase`) equals `network.passphrase` (the SDK's configured `Puls3Network`, never the server's preference).
2. **Key-to-network match:** the signer's classified `keyNetwork` equals the configured `signingNetwork` derived from `network.passphrase`.

#### Four-case decision matrix

Every row has exactly one outcome (`Sign` or `Refuse`). No case is open or ambiguous.

| #   | Key network (`keyNetwork`)                   | Signing network (`signingNetwork`) | Outcome    | Error / condition                                                                 |
| --- | -------------------------------------------- | ---------------------------------- | ---------- | --------------------------------------------------------------------------------- |
| 1   | `testnet` (including legacy / untagged keys) | `testnet`                          | **Sign**   | Subject to all ADR-0010 D3 checks.                                                |
| 2   | `testnet` (including legacy / untagged keys) | `public` (mainnet)                 | **Refuse** | Throw `KeyNetworkMismatch` (`keyNetwork: 'testnet'`, `signingNetwork: 'public'`). |
| 3   | `public` (mainnet)                           | `public` (mainnet)                 | **Sign**   | Subject to all ADR-0010 D3 checks plus the D3 extra mainnet limits below.         |
| 4   | `public` (mainnet)                           | `testnet`                          | **Refuse** | Throw `KeyNetworkMismatch` (`keyNetwork: 'public'`, `signingNetwork: 'testnet'`). |

#### Custom and local sandbox passphrases

Custom/local sandbox networks (any passphrase other than `Networks.TESTNET` and `Networks.PUBLIC`) follow a strict **no-silent-fallback** rule:

- A signer tagged `testnet` or `public` (including legacy/untagged keys classified as `testnet`) MUST be refused with `KeyNetworkMismatch` when asked to sign for a custom/local sandbox passphrase.
- A signer targeting a local sandbox MUST explicitly declare that matching custom network/passphrase (for example `network: { kind: 'custom', passphrase }` or an explicitly matching custom label bound to the configured passphrase).
- An unrecognized passphrase never falls back to `testnet` or `public`. If the signer's declared network and the configured `Puls3Network.passphrase` do not match exactly, the guard throws `KeyNetworkMismatch`.

#### Check order

The guard checks key-to-network compatibility **before** invoking `signer.signTransaction` or `signer.signAuthEntry`, and before submitting anything to the server or chain. Both signing flows (`deploy`, `hire`, `approve`, `reject`, `rate`) and SEP-10 login (`KeySession`) go through this guard.

> **Note (2026-12-24, #566):** D2 does not cover deploying or administering an agent's smart account. [ADR-0020](0020-agent-wallets-are-smart-accounts-on-mainnet.md) D7 (Proposed) adds the guard rules for what the builder signs there.

### D3. Extra limits on the public network (mainnet)

Testnet defaults stay as they are today in `puls3_sdk_ts/src/network.ts`. On `public` (mainnet), the SDK applies the following limits and rules:

| Limit / rule             | Testnet value                               | Mainnet (`public`) value                                                                  | Rationale                                                                                                                                                                      |
| ------------------------ | ------------------------------------------- | ----------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Network selection        | Default (`TESTNET`)                         | Explicit opt-in required (`MAINNET` / `PUBLIC` export)                                    | Prevents accidental real-fund signing by callers who omit `network`.                                                                                                           |
| `maxPrice` on `hire()`   | Required, above 0                           | Same, no new limit                                                                        | `hire()` already refuses a missing or zero `maxPrice` (`puls3_sdk_ts/src/sdk.ts`). It covers the price only, not the subcontract reserve.                                      |
| `maxReserve` on `hire()` | `0` unless the caller sets it               | Same, no SDK ceiling                                                                      | Real USDC on top of `maxPrice`. It is bounded by the caller's own value: the guard refuses a `fund_with_reserve` above it (see below).                                         |
| `maxFeeStroops`          | `50_000_000` (5 XLM)                        | `50_000_000` until mainnet simulations exist, then set from them (see "Measured fees")    | Successful testnet calls cost millions of stroops (see below), so a lower cap would refuse valid transactions. It still bounds what an inflated fee can drain per transaction. |
| `registrationOrigin`     | Nullable (`string \| null`)                 | Non-null pinned origin (cannot be overridden to `null` via `withNetwork`)                 | `null` disables URI origin verification in `guard.ts`; mainnet MUST pin the real web origin.                                                                                   |
| `serverSigningKey`       | Nullable (`string \| null`)                 | Non-null pinned `G…` key (cannot be overridden to `null` via `withNetwork`)               | `null` disables SEP-10 server source and signature checks in `guard.ts`, enabling spoofed login challenges.                                                                    |
| `homeDomain`             | Nullable (`string \| null`)                 | Non-null pinned domain (cannot be overridden to `null` via `withNetwork`)                 | Prevents SEP-10 challenge replay across unrelated home domains.                                                                                                                |
| `webAuthDomain`          | Nullable (`string \| null`)                 | Non-null pinned domain (cannot be overridden to `null` via `withNetwork`)                 | Ensures the challenge's `web_auth_domain` operation matches the expected auth host.                                                                                            |
| `maxTimeHorizonSeconds`  | `900` (15 min)                              | `900` (15 min)                                                                            | The documented server config prepares for 600 s; 300 s of margin absorbs client clock skew (see below).                                                                        |
| `maxAuthLedgers`         | `360` (~30 min)                             | `360` (~30 min)                                                                           | With a 600 s window the server asks for 180 ledgers past its latest one; a 180 cap would refuse whenever the client's RPC is behind (see below).                               |
| `maxFeeBps`              | `0` (production testnet)                    | The mainnet `fee_bps` recorded by #523 (integer `0..1000`, contract `MAX_FEE_BPS = 1000`) | The mainnet fee is not decided. A cap below the configured fee would refuse every `fund`, and `withNetwork` cannot raise it.                                                   |
| Automatic funding        | Friendbot allowed (`keys create --testnet`) | Forbidden (no Friendbot, no auto-funding)                                                 | Friendbot does not exist on mainnet; funding on mainnet must be an explicit, separate action by the owner.                                                                     |

Mainnet limits are enforced **whenever `network.passphrase === Networks.PUBLIC`**, regardless of whether the caller started from `MAINNET`, `TESTNET`, or a custom base: `withNetwork(overrides, base)` MUST reject `null` for `registrationOrigin`, `serverSigningKey`, `homeDomain`, or `webAuthDomain`, and MUST reject raising `maxFeeStroops`, `maxTimeHorizonSeconds`, `maxAuthLedgers`, or `maxFeeBps` above their mainnet caps unless explicitly allowed by a future ADR. (Pinned mainnet contract addresses themselves are added in the SDK network implementation issue once mainnet contracts are deployed.)

**RPC and contract addresses.** On `public`, `rpcUrl` MUST use `https:`, and `withNetwork` MUST reject `http:`. The caller MAY override `rpcUrl` and the `escrow`, `identityRegistry`, `reputationRegistry` and `usdc` contract addresses, for example to use a private RPC provider. A caller who overrides them takes on that trust: the SDK reads the agent's wallet and the chain state through that RPC and those contracts, so a wrong value can redirect a payment.

Because `maxFeeBps` follows #523, `MAINNET` MUST NOT ship before that decision records `fee_bps`. A later change of the fee on the mainnet escrow above this cap needs a new SDK release.

#### Server windows behind the time limits

Both windows come from one server setting, `PULS3_ESCROW_PREPARATION_VALIDITY_SECONDS` ([`hire_relay_config.dart`](../../puls3_server/lib/src/hire/hire_relay_config.dart)). It has no code default; the [server README](../../puls3_server/README.md) documents `600`.

- **Transaction `maxTime`:** the server's clock plus that setting ([`escrow_relay_service.dart`](../../puls3_server/lib/src/hire/escrow_relay_service.dart), [`studio_deploy_service.dart`](../../puls3_server/lib/src/studio/studio_deploy_service.dart)). A 600 s cap would refuse a client whose clock is slightly behind the server's.
- **Authorization expiration:** `latestLedger + ceil(validity / 5) + 60`, which is 180 ledgers at 600 s ([`studio_deploy_service.dart`](../../puls3_server/lib/src/studio/studio_deploy_service.dart), `_expirationMarginLedgers`). The SDK compares it with the latest ledger of its own RPC.

If the server's setting or margin changes, check these two caps again.

#### A valid call above the fee cap

The cap applies to the whole envelope fee (inclusion plus resource fee). Testnet example: the successful `create_job` `8d40e678fc6ff251f59b7da530a610aaace30d0d4e717eb9fae9235e613fd3a7` carries a fee of 5,609,034 stroops. The review of PR #538 also reports two successful calls above 50,000,000 (90.5M and 662M stroops), so a valid call can exceed the cap.

When it does, the SDK refuses with `SigningRefused` (`rule: 'bounds'`, `the fee <fee> is above the cap of <cap> stroops`) and signs and submits nothing for that call. Steps already on chain stay there: a refused `fund` leaves an unfunded job and no USDC has moved. **There is no override on mainnet.** The user reports the call and its fee, and signing it through the SDK waits for a release that raises the cap.

#### Measured fees

Decided in #622: **the cap stays at 5 XLM.** The calls above it were not expensive by themselves; they paid the rent of the contract. The contracts renew their instance and code when fewer than 518,400 ledgers (about 30 days) are left, and the caller pays. Almost all of it is the code. On 2026-12-30 the same rating was simulated at 163,721,930 stroops before the Reputation Registry was renewed and at 1,659,944 after. A daily job now renews the testnet contracts earlier, from a team account ([runbook](../operations/contract-rent.md)).

Envelope fees on testnet, in stroops: the lowest and highest successful calls to the current contracts between 2026-12-24 and 2026-12-31, and the older rating of #622:

| Call            | Lowest                                                                         | Highest                                                                                                  |
| --------------- | ------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------- |
| `create_job`    | 773,809 (`8b8f3aa0ffe23c31462ce1c7678b09a5a8e6172dacf132c1c884edccd1dea367`)   | 1,670,483 (`185c1cf85d737c1b6dc20d1dd09e4383de05d3e987d5164a7e3d1491c807e247`)                           |
| `fund`          | 383,754 (`885440669dec8eca2f817ac23ab691499774a9c25278c27c43b73ff6babeb718`)   | 653,006 (`4b3e9ff97fadde7618dd53c99faf7640c4773a6845a74473e5127f70a19ca5c8`)                             |
| `complete`      | 20,466 (`9a90a187c2b47d484969d902a0c7608ca4fa46527112f91e9e0eeaca5da74584`)    | 120,358 (`6c7ed7911389518b6e0233bc43e0a1934a76af3381285a64eb66182ddc812cfe`)                             |
| `reject`        | 117,199 (`4b7a45f71f7e514bc8a9b1e88694bea5819302c332a1b97c7ff97d4814698c48`)   | One call                                                                                                 |
| `register_full` | 2,525,458 (`2768f2b54f01bf1a8d13fd8ff911eef370d4bbe73a9cb7d628d1fbeb1ff9d10c`) | 46,772,149 (`8ec21232ee04b7b15978982566d70c8425eb9fdaa54919426d43448dc20a9262`)                          |
| `set_metadata`  | 109,121 (`74d623b12eef68940f34bc808d1c37ea41da073f2841dad10cee6ad682850a85`)   | 109,294 (`8245ee58ef7812d73eeb0b541baa5db9edc6083f5515903048d47b53a233b57e`)                             |
| `give_feedback` | 1,761,715 (`dff8996c7569923383f0ff1363f555c75ab695ff094e25dda953593c4f396771`) | 90,522,696, paying rent (`616483115bf2124552f88cd504464c71fc0428d0ff91aaec2285b651b8ea165d`, 2026-11-18) |

**Still to be measured for mainnet:** the fee of each call, the rent of the three contracts and who pays it. The testnet job does not cover mainnet.

#### Subcontract reserve

`maxReserve` defaults to `0`, and the guard refuses a reserve above it ([`guard.ts`](../../puls3_sdk_ts/src/guard.ts)). The server also has its own ceiling, `PULS3_SUBCONTRACT_RESERVE_MAX_STROOPS` ([`hire_service.dart`](../../puls3_server/lib/src/hire/hire_service.dart)), but it is operator configuration and the SDK does not trust the server, so it is not counted as a client limit.

### D4. Named refusal error and uniform cross-surface reporting

When the guard refuses because a key's network does not match the signing network, the SDK throws `KeyNetworkMismatch`:

- **Class / inheritance:** `KeyNetworkMismatch extends SigningRefused` so existing `instanceof SigningRefused` handlers remain compatible. In `puls3_sdk_ts/src/errors.ts`, `SigningRefused.name` and `SigningRefused.code` currently have literal types (`'SigningRefused'`); widen both to `string` (or `'SigningRefused' | 'KeyNetworkMismatch'`) so the subclass type-checks cleanly without `TS2416`.
- **Fields:**
  - `name`: `'KeyNetworkMismatch'`
  - `code`: `'KeyNetworkMismatch'`
  - `rule`: `'network'`
  - `keyNetwork`: string identifier of the key's network (e.g. `'testnet'`, `'public'`, or the custom label)
  - `signingNetwork`: string identifier of the requested signing network (e.g. `'public'`, `'testnet'`, or the custom label)
  - `message`: canonical string below
- **Secret safety:** The error MUST NEVER contain a secret seed (`S…`), private key, raw envelope, session token, or refresh token.
- **Canonical message format:**

  ```text
  This key belongs to <keyNetwork> and cannot sign on <signingNetwork>.
  ```

  Examples:
  - Testnet key on mainnet: `This key belongs to testnet and cannot sign on public.`
  - Mainnet key on testnet: `This key belongs to public and cannot sign on testnet.`

#### Cross-surface reporting contract

| Surface                    | Delivery mechanism                                                                                  | Exact code and message                                                                                                                                                                            |
| -------------------------- | --------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **SDK** (`@puls3_org/sdk`) | Thrown `KeyNetworkMismatch` instance (`extends SigningRefused`)                                     | `name: 'KeyNetworkMismatch'`, `code: 'KeyNetworkMismatch'`, `rule: 'network'`, `keyNetwork`, `signingNetwork`, `message: 'This key belongs to <keyNetwork> and cannot sign on <signingNetwork>.'` |
| **CLI** (`@puls3_org/cli`) | One `stderr` line, exit code `77`, no stack trace                                                   | `error: KeyNetworkMismatch: This key belongs to <keyNetwork> and cannot sign on <signingNetwork>.`                                                                                                |
| **MCP** (`@puls3_org/mcp`) | Tool result with `isError: true` (if/when MCP propagates SDK errors or encounters a guarded signer) | `error: KeyNetworkMismatch: This key belongs to <keyNetwork> and cannot sign on <signingNetwork>.`                                                                                                |

For a testnet key asked to sign on mainnet, the exact text of the CLI line and of the MCP result's `content[0].text` is:

```text
error: KeyNetworkMismatch: This key belongs to testnet and cannot sign on public.
```

**Exit code `77`.** The [CLI reference](../cli/reference.md#output-and-exit-codes) uses `77` for "no session or wrong wallet", including `WalletMismatch`, a local check that refuses the wrong key before anything is sent. A key of the wrong network is the same kind of refusal. `1` means a server or model error and `64` a wrong command line, so neither fits. Other `SigningRefused` refusals keep exit `1`. `whoami` reports a refused sign-in in its session line and keeps its current exit codes.

> **Implementation note:** Today `puls3_cli_ts/src/cli.ts` (`failure`) prints `SigningRefused` as `error: ${e.code}: ${e.message}` with exit `ExitCodes.serverError`, and `puls3_mcp_ts/src/server.ts` (`error`) returns `error: ${code}: ${message}` (though MCP today only reads and prepares unsigned envelopes). Both framings stay. `SigningRefused`'s constructor prefixes `Refused to sign (${rule}): `; `KeyNetworkMismatch` MUST override that message with the canonical string above.

## Options considered

| Option                                                        | Why not                                                                                                                                                                |
| ------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Keep the SDK testnet-only indefinitely                        | Blocks SOW2 mainnet readiness; leaves developers unable to use `@puls3_org/sdk` on public network.                                                                     |
| Infer key network by probing Horizon or Soroban RPC           | Network calls leak public keys, fail offline, and still cannot distinguish an unfunded key created for mainnet from one created for testnet.                           |
| Refuse untagged legacy keys on testnet until re-tagged        | Breaks every existing developer key and CLI `SavedKey` file without improving security; defaulting untagged keys to `testnet` keeps mainnet completely closed to them. |
| Use a single generic `SigningRefused('network', ...)` message | Does not identify which network the key belongs to, making it harder for users and tooling to recover safely and consistently across SDK, CLI, and MCP.                |
| Allow `null` pinning overrides on mainnet via `withNetwork`   | Disables SEP-10 challenge verification and registration-origin checks on real-fund signing paths.                                                                      |

## Consequences

- **ADR-0010 open decision 2 closes when this ADR is accepted.** Mainnet signing is allowed under D1–D4 once implemented.
- **Backward compatible for existing testnet users.** Legacy `SavedKey` files without `network` and untagged `keypairSigner(secret)` / `PULS3_SECRET_KEY` signers continue to work on `testnet` with zero migration. Note: untagged signers targeting a **custom/local sandbox passphrase** are no longer accepted silently and must explicitly declare that custom network (D2).
- **Fail-closed for mainnet.** Untagged keys, testnet keys, custom sandbox keys, and `null` pinning overrides are all refused before signing.
- **Follow-up implementation required:**
  - `@puls3_org/sdk`: add `network` tagging on `Puls3Signer` / `keypairSigner` / `keypairSignerFromEnvironment`, add `MAINNET` config with D3 limits, add `KeyNetworkMismatch`, update `guard.ts` and `withNetwork`, and write unit tests covering all 4 decision-matrix rows, custom sandbox passphrases, and every D3 mainnet limit.
  - `@puls3_org/cli`: preserve `network: 'public'` in `SavedKey` parsing (`puls3_cli_ts/src/keys.ts`), reject unknown `network` values, and block Friendbot on `public`. Report `KeyNetworkMismatch` with exit `77` and add it to `docs/cli/reference.md`. Because it extends `SigningRefused` with `rule: 'network'`, match it first in both places that would otherwise catch it:
    - `failure` in `cli.ts`, before the `SigningRefused` branch that exits `1`;
    - the `whoami` session check, before the `SigningRefused && rule === 'network'` branch, which blames the server ("is not on Stellar testnet"). The envelope-mismatch case stays in that branch, after it, and names the configured network.
  - `@puls3_org/mcp`: keep read/prepare-only behavior; ensure `KeyNetworkMismatch` maps cleanly if a guarded signer error ever reaches MCP.

## Out of scope

- Implementing the network guard, `MAINNET` contract addresses, or `KeyNetworkMismatch` in `puls3_sdk_ts`.
- Designing or implementing signing keys for the CLI session flow (#469).
