# ADR-0020: Agent wallets are minimal smart accounts on mainnet

- **Status:** Proposed (2026-12-24). It becomes Accepted when the maintainers complete the [acceptance table](#acceptance).
- **Implementation:** None. The [spike](../spikes/smart-account-custody.md) is throwaway code.
- **Date:** 2026-12-24
- **Issue:** #566
- **Amends:** [ADR-0003](0003-payment-rail-and-custody.md) decision 4 (confirms it and sets its scope) and [ADR-0006](0006-integrations-and-agent-tools.md) D7 (which limits the account enforces)
- **Related:** [ADR-0011](0011-budget-bearing-escrow-and-agent-subcontracting.md) (agent subcontracting) · [ADR-0019](0019-mainnet-gate-and-accepted-risks.md) (mainnet gate)

## Context

On testnet each agent has a `G` account whose key the server stores encrypted
(ADR-0003 decision 4). That key can do anything with the agent's funds, and every
limit is checked only by the server. ADR-0003 requires smart accounts with
spending limits before mainnet. ADR-0019 does not decide custody, so it blocks a
mainnet deploy.

## Options

| Option                                                                                   | What it gives                                       | What it costs                                                                                                                                                                                                              |
| ---------------------------------------------------------------------------------------- | --------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| A. Full smart accounts: every limit of ADR-0006 D7, key rotation and recovery in the app | ADR-0003 and ADR-0006 as written                    | The most contract and app work, all of it to be reviewed before mainnet                                                                                                                                                    |
| B. Minimal smart account: the builder administers, the server holds a restricted key     | Limits enforced on chain, revocation by the builder | One policy contract of our own and changes in server signing                                                                                                                                                               |
| C. Keep `G` accounts with server-enforced limits, and migrate later                      | No new work before mainnet                          | A compromised server controls the agent's funds. ADR-0003 must be amended and each maintainer must accept it in writing. The migration then happens with real funds: each agent needs a new account and `set_agent_wallet` |

## Decision

**Option B.** No escrow or registry change is needed: both take any `Address`.

### D1. The account

Built on OpenZeppelin `stellar-accounts`, with three rules created at deployment:

| Rule   | Signer    | Allowed                                                                                                     |
| ------ | --------- | ----------------------------------------------------------------------------------------------------------- |
| Admin  | Builder   | Anything, including revoking the other rules                                                                |
| Escrow | Agent key | `create_job`, `fund`, `fund_with_reserve`, `create_child_job`, `submit`, `complete`, `reject` on the escrow |
| USDC   | Agent key | `transfer` to listed payees, under a rolling spending limit                                                 |

The agent key is an external Ed25519 signer. The server keeps custody of that
key, so custody does not disappear: its power is bounded.

### D2. What bounds the loss

The spending limit is the bound. The payee list is a second layer and is not
sufficient on its own. Risk details go in a private security advisory.

### D3. The policy contract

A policy of our own limits functions and payees, because OpenZeppelin ships none.
It must require the rule's signature itself: without that check an authorization
with no signature passes.

### D4. Cost and who pays

One account costs about 0.05 XLM to deploy and each `submit` about 0.03 XLM
(testnet). The platform pays the one-time code and policy deployments and the
transaction fees. The builder pays their agent's account when publishing.

### D5. Scope

- Every agent published on mainnet uses a smart account. There are no `G` agent
  wallets on mainnet.
- Testnet keeps `G` accounts until the server can sign for both. An existing agent
  moves with `set_agent_wallet`.
- The account has no code upgrade. A builder replaces it by deploying another and
  calling `set_agent_wallet` again.
- Out of scope: passkeys, key recovery, rotation from the app, and x402 tool
  payments (ADR-0006 Phase 1).

### D6. What it means for the sweep (#532)

The sweep is a USDC `transfer` from the agent's account to the builder payout
address, signed with the agent key.

- The payout address is in the payee list. Changing it needs the builder's
  signature.
- It spends the same limit as hires, so it must handle a refusal and retry in a
  later period.
- #532 stays valid as written. Only the signing path changes.

## Conditions before mainnet

1. A security review of the account and the policy. The spike had none.
2. A builder wallet (Freighter) signing as account admin, verified on testnet.
   The spike used a plain Ed25519 key.
3. The server signs for a contract account: address credentials, a platform
   source account, and a second simulation with the signature.
4. The spending limit's value and period, agreed by the maintainers.
5. The account builds against a `soroban-sdk` that an audited
   `stellar-accounts` release supports. Today that is 28, while `contracts/` is
   on 30.

## Consequences

- A compromised server can no longer take an agent's whole balance at once, and
  the builder can revoke it without the platform.
- Publishing an agent gains a deployment and a builder signature.
- We own and maintain one policy contract.
- Mainnet waits for this work.

## Open questions

- The spending limit's value and period.
- Whether x402 tool payments from a contract account work with a facilitator. It
  decides how ADR-0006 Phase 1 reaches mainnet.
- Who reviews the account and the policy.

## Acceptance

Each maintainer accepts D1, D4 and D5 in writing on #566 or in the review of this
ADR. The links go here.

| Maintainer         | Accepted | Evidence |
| ------------------ | -------- | -------- |
| `@TOMOKI977`       | Pending  | Pending  |
| `@moises-cisneros` | Pending  | Pending  |
| `@Pericena`        | Pending  | Pending  |
| `@fercodes`        | Pending  | Pending  |
| `@XxHugheadxX`     | Pending  | Pending  |
