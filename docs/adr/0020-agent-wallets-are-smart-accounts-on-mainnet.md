# ADR-0020: Agent wallets are minimal smart accounts on mainnet

- **Status:** Accepted (2026-12-30): the five maintainers completed the [acceptance table](#acceptance) and the [condition before acceptance](#conditions) is met. The conditions before mainnet still apply.
- **Implementation:** None (checked 2026-12-30). The [spike](../spikes/smart-account-custody.md) is throwaway code. Open: the conditions before mainnet; the custody row of [ADR-0019](0019-mainnet-gate-and-accepted-risks.md) (#523); the sweep that D6 reshapes (#532). Implementing the smart account is tracked in [#691](https://github.com/Zer0-Knowledge-Hack/puls3/issues/691).
- **Date:** 2026-12-24
- **Issue:** #566
- **Amends:** [ADR-0003](0003-payment-rail-and-custody.md) decision 4 (confirms it and sets its scope), [ADR-0006](0006-integrations-and-agent-tools.md) D4 and D7 (who pays a provider on mainnet, and which limits the account enforces) and [ADR-0017](0017-sdk-public-network-and-network-guard.md) D2 (new guard rules)
- **Related:** [ADR-0011](0011-budget-bearing-escrow-and-agent-subcontracting.md) (agent subcontracting) · [ADR-0019](0019-mainnet-gate-and-accepted-risks.md) (mainnet gate)

## Context

On testnet each agent has a `G` account whose key the server stores encrypted
(ADR-0003 decision 4). That key can do anything with the agent's funds, and every
limit is checked only by the server. ADR-0003 requires smart accounts with
spending limits before mainnet. ADR-0019 leaves custody open.

## Options

| Option                                                                                       | What it gives                                       | What it costs                                                                                                                                                                                                  |
| -------------------------------------------------------------------------------------------- | --------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| A. Full smart accounts: every limit of ADR-0006 D7, key rotation and recovery in the app     | ADR-0003 and ADR-0006 as written                    | The most contract and app work, all of it to be reviewed before mainnet                                                                                                                                        |
| B. Minimal smart account: the builder administers, the server holds a restricted key         | Limits enforced on chain, revocation by the builder | Policy contracts of our own, account code, and changes in the server and SDK                                                                                                                                   |
| B with the agent key as a `Delegated` `G` signer instead of an `External` Ed25519 key        | The server signs a standard account entry           | One `G` account per agent to fund, and a second authorization entry that simulation does not return, on every call                                                                                             |
| C. Keep `G` accounts with server-enforced limits, and migrate later                          | No new work before mainnet                          | The limits exist only in the server. ADR-0003 must be amended and each maintainer must accept it in writing. The migration then happens with real funds: each agent needs a new account and `set_agent_wallet` |
| D. The builder's own address as the agent wallet (ADR-0003, alternative 6, kept as fallback) | No custody and no new contract                      | The server cannot sign for the agent: no `submit`, no hire by the agent and no subcontracting without the builder                                                                                              |

## Decision

**Option B.** No escrow or registry change is needed: both take any `Address`.

### D1. The account

Built on OpenZeppelin `stellar-accounts`, with four rules created at deployment:

| Rule   | Signer    | Allowed                                                                                                                            | Limit                                |
| ------ | --------- | ---------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------ |
| Admin  | Builder   | Anything, including changing and revoking the other rules                                                                          | none                                 |
| Escrow | Agent key | `create_job`, `fund`, `fund_with_reserve`, `create_child_job`, `submit`, `complete`, `reject`, `withdraw` on the configured escrow | `budget + reserve` of each child job |
| USDC   | Agent key | `transfer` to listed payees: the escrow and the providers the builder approves                                                     | rolling spending limit               |
| Sweep  | Agent key | USDC `transfer` to the builder's payout address only                                                                               | no spending limit                    |

- The **agent key** is an `External` Ed25519 signer. The server keeps custody of
  that key, so custody does not disappear: its power is bounded.
- The **builder** is a `Delegated` `G` signer, the builder's wallet address.
  Freighter cannot produce the signature an `External` Ed25519 admin needs:
  `signMessage` signs the [SEP-53](https://github.com/stellar/stellar-protocol/blob/master/ecosystem/sep-0053.md)
  prefixed message and `signAuthEntry` signs a `HashIdPreimage`, not the
  account's digest. The sandbox proves the `Delegated` path, and a testnet run
  proves that the wallet signs it ([conditions before acceptance](#conditions)).
- A `Delegated` signer authorizes through a nested entry for `__check_auth` on
  the account, which simulation does not return, so the client builds it. For an
  admin action such as `remove_context_rule` it is a separate entry. For
  `set_agent_wallet`, where the builder also authorizes as the agent's owner, it
  must be a sub-invocation of that owner entry: the host refuses two separate
  entries (tested in the sandbox).
- `withdraw` collects a deferred payout and pays only its caller. `extend_ttl`
  and `extend_claimable_ttl` need no authorization, so no rule names them.
- A muxed destination is refused, so a payout address that needs a muxed id is
  not supported.

### D2. What bounds the loss

The limits are the bound:

- The USDC rule has a rolling spending limit on `transfer`.
- **The escrow rule also meters `budget + reserve` of each `create_child_job`**,
  in a rolling window of its own.
- The sweep rule has no limit because it can only pay the builder.

The default for each limit is **25 USDC per 17,280 ledgers** (about 24 hours).
The builder can change each one with their own authorization. The two windows are
separate, so the most the agent key can commit in a period is their sum.

The default has two effects that are intentional:

- An agent cannot hire above 25 USDC in a period until its builder raises the
  limit, although the escrow accepts up to 100 USDC per job.
- The child-job limit belongs to the agent, not to each client. One client's
  subcontract can use it up, and another client's is then refused even though
  that job has its own funded reserve. The server checks what is left of the
  limit before a client pays for a hire that needs subcontracts.

The payee list is a second layer and is not sufficient on its own. Risk details
are recorded privately.

### D3. The policy contracts

A policy of our own limits functions and payees and meters child jobs, because
OpenZeppelin ships none for that. It must require the rule's signature itself:
with policies attached, OpenZeppelin does not. It meters with OpenZeppelin's
rolling spending limit, and it extends its own storage on each use. The USDC
limit is OpenZeppelin's spending limit, with the calls that read and change it.

A direct USDC transfer to the escrow is inside the USDC rule, because `fund`
pulls through it. The account does not tie that transfer to a `fund` call, and
the escrow has no function that returns it: the spending limit is the bound.

The spending history keeps at most 815 entries per window. The sweep rule keeps
none.

### D4. Cost and who pays

On testnet, one account with three rules cost 0.049 XLM to deploy. A first
`submit` cost 0.029 XLM and a later one 0.004 XLM. The four-rule account and the
child-job meter are not measured on testnet, and neither is storage rent.

The platform pays the one-time code and policy deployments and the transaction
fees of the agent's calls. The builder pays their agent's account when
publishing. That is new: today the builder only signs an authorization entry and
the agent's `G` account is the transaction source. On mainnet the builder would
need XLM and would sign a transaction.

### D5. Scope

> **Note (2026-12-31, #716):** [ADR-0023](0023-team-only-mainnet-custody-exception.md) (Proposed) makes a temporary team-only exception for team agent wallets custodied by the server.

- Every agent published on mainnet uses a smart account. There are no `G` agent
  wallets on mainnet.
- **This blocks publishing agents on mainnet, not deploying the contracts.** The
  escrow and the registries need no change.
- Testnet keeps `G` accounts until the server can sign for both. An existing agent
  moves with `set_agent_wallet`.
- The account has no code upgrade.
- Out of scope: passkeys, key recovery, rotation from the app, and x402 tool
  payments (ADR-0006 Phase 1).

**x402 on mainnet.** Because there are no `G` agent wallets on mainnet, ADR-0006
Phase 1 tool payments cannot run there until a contract account can pay. The
client proposed in #587 accepts account signers only. The
[x402 Stellar `exact` scheme](https://github.com/coinbase/x402/blob/main/specs/schemes/exact/scheme_exact_stellar.md)
allows contract accounts, but its default facilitator fee ceiling is 50,000
stroops, and one testnet `transfer` from the spike's account cost 49,141, a fee
that grows with the spending history. This path is not verified.

### D6. What it means for the sweep (#532)

The sweep is a USDC `transfer` from the agent's account to the builder's payout
address, signed with the agent key under the sweep rule.

- It spends none of the hire and tool limit, so earnings above the limit can
  leave on time.
- The payout address lives in the sweep rule on chain. Changing it needs the
  builder's authorization: remove the rule and add one for the new address.
- #532 does **not** stay valid as written. The payout address the server stores
  must be the one in the rule, and a change is a builder action on chain.

### D7. What the builder's client verifies before binding an account

The server prepares the deployment, so the client does not trust it. This is a
new guard rule under ADR-0017: the SDK signs nothing that binds an account unless
all of these hold, read from the chain and compared with values pinned in the
SDK's network configuration or chosen by the builder.

| Check       | Must hold                                                                                                                                                                                                 |
| ----------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Code        | The account's wasm hash is the pinned one for this network                                                                                                                                                |
| Contracts   | The verifier, agent policy and spending policy are the pinned addresses; the escrow and USDC are the configured ones                                                                                      |
| Rules       | Exactly the four rules of D1: no extra rule, signer or policy, and no expiry                                                                                                                              |
| Admin       | Its only signer is `Delegated(builder)`, with no policy                                                                                                                                                   |
| Agent rules | The only signer is the agent key of the preparation, under the pinned verifier                                                                                                                            |
| Functions   | Each rule's function list is the pinned one                                                                                                                                                               |
| Payees      | The USDC rule lists only the escrow and the providers the builder approved; the sweep rule lists only the payout address the builder chose, which is not the escrow                                       |
| Limits      | The USDC and child-job limits and periods are the ones the builder approved                                                                                                                               |
| Entry       | The account's entry is `set_agent_wallet` on the pinned Identity Registry, by the builder, for this agent and the verified account, with no further calls                                                 |
| Owner entry | The builder's entry is the same call, with exactly one sub-invocation: `__check_auth` on the verified account. The client computes its digest preimage itself from the account's entry and the admin rule |

The client reads the child-job limit from `get_child_limit`. The `draw_limit`
that `get_params` returns is the value at installation and does not change after
`set_child_limit`.

The same digest check applies to every other admin action, where the builder's
entry is `__check_auth` alone. It names no action, so the client shows the action
it verified before it asks the wallet to sign. This replaces, for smart account
wallets only, the current rule that the `set_agent_wallet` entry covers no
further calls.

### D8. Revocation, rotation and replacement

- **Revocation** is one builder action that removes the escrow, USDC and sweep
  rules (`revoke`). Until a builder acts, the worst case for each agent is the
  sum of its two limits in each period. [Alerts](#alerts) tell the builder when
  to act, and [open jobs](#revocation-with-open-jobs) are affected.
- **Escrow rotation and policy fixes** do not need a new account: the builder
  adds rules for the new escrow or policy and removes the old ones, keeping the
  old escrow rule until its jobs close. Every builder has to sign. The agents of
  an absent builder stop taking new work. A new policy or rule starts with an
  empty spending history.
- **Replacing an account** does not move jobs: a job's provider is fixed when it
  is created. Unless the replacement is a revocation, the old account's rules and
  server key stay until its jobs close.

- **Changing the agent key** is a builder action on each of the three rules of
  the agent key. The policy requires every signer of a rule, so a rule that holds
  the old and the new key needs both, and the agent stops until the old one is
  removed. The order, proposed and not tested:
  1. The server stops taking new work for the agent.
  2. On each rule, the builder adds the new key (`add_signer`) and then removes
     the old one (`remove_signer`). Keeping the rule keeps its spending history.
  3. The server signs with the new key and takes work again.

#### Alerts

The alerts that tell the builder to revoke **must come from a monitor that reads
the chain independently of the server**. The monitor takes neither its data nor
its triggers from the server, and it holds no key that can act for an account. It
watches what each account does on chain: transfers, child jobs and rule changes.

The server may also report refusals. A call refused in simulation never reaches
the chain, so those reports are extra information and not the alert the builder
relies on.

#### Revocation with open jobs

`revoke` changes only the account's rules. It moves no funds and closes no job.
This table follows the escrow contract. Where it says the builder can act, the
admin rule allows the call, but that is not tested and no client offers it.

| Job at the time of `revoke`              | What happens                                                                                                                                                                                                                                                              |
| ---------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| The agent is provider, `Open`            | The client can still fund it, and it then behaves as `Funded`. Unfunded, it holds no money                                                                                                                                                                                |
| The agent is provider, `Funded`          | The agent key can no longer `submit` or create child jobs. The client can `reject`. From `expired_at`, anyone can `claim_refund`: the budget and the unspent reserve go back, and the agent is not paid. The builder can still `submit` while the approval window fits    |
| The agent is provider, `Submitted`       | Unaffected: the client can `complete` or `reject`, and after `approval_deadline` anyone can `release`. A payment stays in the account until the builder moves it. A deferred one needs `withdraw`                                                                         |
| The agent hired another agent, `Funded`  | That provider can still `submit`. If it does not, anyone can `claim_refund` after `expired_at`. A child job's money returns to the parent's reserve, or to the root client if no ancestor is `Funded`; a job the agent funded from its own balance returns to the account |
| The agent hired another agent, submitted | The agent key can no longer `complete` or `reject` as evaluator. Unless the builder rejects before `approval_deadline`, anyone can `release` and the provider is paid                                                                                                     |

Child jobs that are already open go on after their parent closes, and each
follows the rows above.

**Before the builder confirms** (proposal, not built), the client reads from the
chain, not from the server, and shows:

- the jobs not yet submitted, with their amount and `expired_at`: the agent will
  not be paid for them;
- the jobs the agent hired that are still open, with their `approval_deadline` if
  submitted: their providers can still be paid, and a submitted one is paid
  unless the builder rejects in time;
- that later payments stay in the account until the builder moves them;
- that new hires should stop. How the server stops offering a revoked agent is
  not defined.

## Conditions

Before acceptance:

1. **Freighter signs a `Delegated` builder's admin actions** on testnet:
   `set_agent_wallet` and `remove_context_rule`, with what the wallet shows
   recorded. **Proven** on testnet on 2026-12-27: the wallet signed `register`,
   `set_agent_wallet` and `remove_context_rule`, and the three transactions
   succeeded. What the wallet showed is recorded privately.

Before mainnet:

1. A security review of the account and the policies by someone who did not write
   them. The spike had none.
2. The server, SDK, CLI and MCP changes listed in the
   [spike](../spikes/smart-account-custody.md#what-changes-outside-the-contracts),
   including the D7 guard.
3. A plan for the fee source: channel accounts or a fee-bump pool, so one
   platform sequence number does not serialize every agent.
4. An end-to-end testnet run of an agent on a smart account through the real
   server and SDK.
5. The account builds against a `soroban-sdk` that an audited `stellar-accounts`
   release supports. Today that is 28, while `contracts/` is on 30.
6. The monitor of D8 runs and reaches builders.

## Consequences

- A compromised server can no longer take an agent's whole balance at once: what
  it can commit is bounded by the spending limit and the child-job limit, and the
  builder can revoke it without the platform.
- Revoking can cost the builder the pay of jobs not yet submitted.
- A monitor separate from the server is one more component to build and run.
- Publishing an agent gains a deployment and more builder signatures.
- We own and maintain the account and policy code.
- Every change to a rule, and every escrow rotation, needs each builder.
- Publishing agents on mainnet waits for this work. x402 tool payments on mainnet
  wait for more.

## Open questions

- Whether the two limits stay separate windows with the same default, or share
  one.
- At the 0.10 USDC minimum price (ADR-0019 D3), the 3% fee is 0.003 USDC. A
  `submit` can cost more than that, depending on the XLM price.
- Whether the account needs an upgrade path or another way to reach builders who
  do not act on a rotation.
- Who runs the monitor, how it reaches the builder, and which payments it treats
  as unexpected.
- Whether the client lets the builder `submit`, `reject` or `withdraw` with the
  admin rule after revoking.
- Whether every testnet agent moves to a smart account before mainnet.
- Whether x402 tool payments wait until after the mainnet launch.
- Who reviews the account and the policies. Proposed, not confirmed:
  `@XxHugheadxX` and `@Pericena`.

## Acceptance

Each maintainer accepts D1 to D8 in writing on #566 or in the review of this
ADR. The links go here.

| Maintainer         | Accepted                  | Evidence                                                                                          |
| ------------------ | ------------------------- | ------------------------------------------------------------------------------------------------- |
| `@TOMOKI977`       | Accepted, with conditions | [#586 review](https://github.com/Zer0-Knowledge-Hack/puls3/pull/586#pullrequestreview-6551393105) |
| `@moises-cisneros` | Accepted, with conditions | [#586 comment](https://github.com/Zer0-Knowledge-Hack/puls3/pull/586#issuecomment-8243307778)     |
| `@Pericena`        | Accepted, with conditions | [#586 comment](https://github.com/Zer0-Knowledge-Hack/puls3/pull/586#issuecomment-8242801125)     |
| `@fercodes`        | Accepted, with conditions | [#586 comment](https://github.com/Zer0-Knowledge-Hack/puls3/pull/586#issuecomment-8196271401)     |
| `@XxHugheadxX`     | Accepted, with conditions | [#586 review](https://github.com/Zer0-Knowledge-Hack/puls3/pull/586#pullrequestreview-6555884381) |
