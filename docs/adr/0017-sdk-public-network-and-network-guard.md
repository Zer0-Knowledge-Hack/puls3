# ADR-0017: Public network support in the SDK and the network guard

- **Status:** Proposed (2026-12-21)
- **Date:** 2026-12-21
- **Issue:** #524 (Instaward 2 deliverable 1, SOW2 · Week 1)
- **Amends:** [ADR-0010](0010-npm-sdk-signs-with-a-developer-key.md) (D3 rule 1 and Open decision 2)
- **Related:** [ADR-0003](0003-payment-rail-and-custody.md) (custody) · [ADR-0010](0010-npm-sdk-signs-with-a-developer-key.md) (developer-key signing) · [ADR-0015](0015-branching-and-artifact-versioning.md) (artifact versioning) · [ADR-0016](0016-typescript-is-the-only-sdk.md) (TypeScript-only SDK) · #469 (CLI session signing keys, out of scope)

## Decision summary

`@puls3_org/sdk` may sign on the Stellar public network (`mainnet` / `public`) **only** when the caller explicitly opts in to the public network, the signer's recorded network matches the signing network, and tighter mainnet safety limits pass. This ADR closes [ADR-0010](0010-npm-sdk-signs-with-a-developer-key.md) open decision 2 and specifies the design before implementing it in the follow-up SDK network issue.

- **A key signs only on the network it belongs to.** Any mismatch fails locally before signing with `KeyNetworkMismatch` (extends `SigningRefused`, `rule: 'network'`).
- **Legacy keys remain testnet keys.** Existing keys without a `network` tag continue to work on `testnet` with zero action required from their owners.
- **Public network is opt-in and stricter.** `TESTNET` stays the default, mainnet enforces tighter fee, time-horizon, auth-ledger, fee-bps, and pinning limits, and automatic funding (Friendbot) is forbidden on mainnet.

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

### D3. Extra limits on the public network (mainnet)

Testnet defaults stay as they are today in `puls3_sdk_ts/src/network.ts`. On `public` (mainnet), the SDK enforces the following additional or tighter limits:

| Limit / rule            | Testnet value                               | Mainnet (`public`) value                                                                      | Rationale                                                                                                                                                |
| ----------------------- | ------------------------------------------- | --------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Network selection       | Default (`TESTNET`)                         | Explicit opt-in required (`MAINNET` / `PUBLIC` export)                                        | Prevents accidental real-fund signing by callers who omit `network`.                                                                                     |
| `maxPrice` on `hire()`  | Required parameter                          | Mandatory explicit positive `maxPrice` (no default, no unbounded spend, validated at runtime) | Real USDC leaves the developer's wallet; a missing or unbounded ceiling is unacceptable.                                                                 |
| `maxFeeStroops`         | `50_000_000` (5 XLM)                        | `1_000_000` (0.1 XLM)                                                                         | Caps fee-drain blast radius if a buggy or compromised server returns an inflated fee envelope.                                                           |
| `registrationOrigin`    | Nullable (`string \| null`)                 | Non-null pinned origin (cannot be overridden to `null` via `withNetwork`)                     | `null` disables URI origin verification in `guard.ts`; mainnet MUST pin the real web origin.                                                             |
| `serverSigningKey`      | Nullable (`string \| null`)                 | Non-null pinned `G…` key (cannot be overridden to `null` via `withNetwork`)                   | `null` disables SEP-10 server source and signature checks in `guard.ts`, enabling spoofed login challenges.                                              |
| `homeDomain`            | Nullable (`string \| null`)                 | Non-null pinned domain (cannot be overridden to `null` via `withNetwork`)                     | Prevents SEP-10 challenge replay across unrelated home domains.                                                                                          |
| `webAuthDomain`         | Nullable (`string \| null`)                 | Non-null pinned domain (cannot be overridden to `null` via `withNetwork`)                     | Ensures the challenge's `web_auth_domain` operation matches the expected auth host.                                                                      |
| `maxTimeHorizonSeconds` | `900` (15 min)                              | `600` (10 min)                                                                                | Matches the server's 10-minute preparation window and shrinks stale/replayable envelope lifetime.                                                        |
| `maxAuthLedgers`        | `360` (~30 min)                             | `180` (~15 min)                                                                               | Matches the server's ~180-ledger margin and minimizes the exposure window for `set_agent_wallet` authorizations.                                         |
| `maxFeeBps`             | `0` (production testnet)                    | `0` (matching initial mainnet fee config; integer `0..1000`, contract `MAX_FEE_BPS = 1000`)   | Prevents signing a `fund` call that accepts a higher platform fee than mainnet escrow configures, bounded by `contracts/contracts/escrow/src/lib.rs:31`. |
| Automatic funding       | Friendbot allowed (`keys create --testnet`) | Forbidden (no Friendbot, no auto-funding)                                                     | Friendbot does not exist on mainnet; funding on mainnet must be an explicit, separate action by the owner.                                               |

Mainnet limits are enforced **whenever `network.passphrase === Networks.PUBLIC`**, regardless of whether the caller started from `MAINNET`, `TESTNET`, or a custom base: `withNetwork(overrides, base)` MUST reject `null` for `registrationOrigin`, `serverSigningKey`, `homeDomain`, or `webAuthDomain`, and MUST reject raising `maxFeeStroops`, `maxTimeHorizonSeconds`, `maxAuthLedgers`, or `maxFeeBps` above their mainnet caps unless explicitly allowed by a future ADR. (Pinned mainnet contract addresses themselves are added in the SDK network implementation issue once mainnet contracts are deployed.)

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
| **CLI** (`@puls3_org/cli`) | Single-line `stderr` output, non-zero exit code (no stack trace)                                    | `KeyNetworkMismatch: This key belongs to <keyNetwork> and cannot sign on <signingNetwork>.`                                                                                                       |
| **MCP** (`@puls3_org/mcp`) | Tool result with `isError: true` (if/when MCP propagates SDK errors or encounters a guarded signer) | `KeyNetworkMismatch: This key belongs to <keyNetwork> and cannot sign on <signingNetwork>.`                                                                                                       |

> **Implementation note:** Current `puls3_cli_ts/src/cli.ts:421` formats `SigningRefused` as `error: ${e.code}: ${e.message}` (exit code `ExitCodes.serverError`), and `puls3_mcp_ts/src/server.ts:473` wraps errors as `error: ${code}: ${message}` (though MCP today only reads and prepares unsigned envelopes). Note also that `SigningRefused`'s constructor currently prefixes `Refused to sign (${rule}): `. `KeyNetworkMismatch` MUST override that message with the exact canonical string above, and the CLI/MCP error handlers MUST emit the canonical `code: message` pair verbatim (preserving their surface framing only if standardized repository-wide in the implementation PR).

## Options considered

| Option                                                        | Why not                                                                                                                                                                |
| ------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Keep the SDK testnet-only indefinitely                        | Blocks SOW2 mainnet readiness; leaves developers unable to use `@puls3_org/sdk` on public network.                                                                     |
| Infer key network by probing Horizon or Soroban RPC           | Network calls leak public keys, fail offline, and still cannot distinguish an unfunded key created for mainnet from one created for testnet.                           |
| Refuse untagged legacy keys on testnet until re-tagged        | Breaks every existing developer key and CLI `SavedKey` file without improving security; defaulting untagged keys to `testnet` keeps mainnet completely closed to them. |
| Use a single generic `SigningRefused('network', ...)` message | Does not identify which network the key belongs to, making it harder for users and tooling to recover safely and consistently across SDK, CLI, and MCP.                |
| Allow `null` pinning overrides on mainnet via `withNetwork`   | Disables SEP-10 challenge verification and registration-origin checks on real-fund signing paths.                                                                      |

## Consequences

- **ADR-0010 open decision 2 is closed.** Mainnet signing is allowed under D1–D4 once implemented.
- **Backward compatible for existing testnet users.** Legacy `SavedKey` files without `network` and untagged `keypairSigner(secret)` / `PULS3_SECRET_KEY` signers continue to work on `testnet` with zero migration. Note: untagged signers targeting a **custom/local sandbox passphrase** are no longer accepted silently and must explicitly declare that custom network (D2).
- **Fail-closed for mainnet.** Untagged keys, testnet keys, custom sandbox keys, and `null` pinning overrides are all refused before signing.
- **Follow-up implementation required:**
  - `@puls3_org/sdk`: add `network` tagging on `Puls3Signer` / `keypairSigner` / `keypairSignerFromEnvironment`, add `MAINNET` config with D3 limits, add `KeyNetworkMismatch`, update `guard.ts` and `withNetwork`, and write unit tests covering all 4 decision-matrix rows, custom sandbox passphrases, and every D3 mainnet limit.
  - `@puls3_org/cli`: preserve `network: 'public'` in `SavedKey` parsing (`puls3_cli_ts/src/keys.ts`), reject unknown `network` values, block Friendbot on `public`, and surface `KeyNetworkMismatch` cleanly.
  - `@puls3_org/mcp`: keep read/prepare-only behavior; ensure `KeyNetworkMismatch` maps cleanly if a guarded signer error ever reaches MCP.

## Out of scope

- Implementing the network guard, `MAINNET` contract addresses, or `KeyNetworkMismatch` in `puls3_sdk_ts`.
- Designing or implementing signing keys for the CLI session flow (#469).
