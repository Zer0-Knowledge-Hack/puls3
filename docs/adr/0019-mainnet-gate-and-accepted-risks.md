# ADR-0019: Mainnet gate, contract upgrade policy and accepted risks

- **Status:** Accepted (2026-12-30): the five maintainers completed the [acceptance table](#acceptance).
- **Implementation:** Partial (checked 2026-12-31). The `approval_window` snapshot (#552) and the cap per job (D2, #555) are in escrow `0.3.0` on `main` (`contracts/contracts/escrow/src/lib.rs`), the catalog rule is implemented (#564, #605) and off by default, the server, the Studio and the CLI apply the minimum price (D3, #567), the escrow invariant property tests are merged (#583), both internal review sign-offs of the escrow are in (#565), and the Identity Registry upgrade is in its `0.2.0` source with the testnet upgrade rehearsal done (#527, #617), and the testnet escrow charges the 3% fee (D5, [#528 rehearsal](../verification/528-multisig-accounts.md#treasury-and-3-fee)). Open: turning the catalog rule on in the mainnet server (#569), the mainnet multisig accounts (#568), deploying the upgradeable Identity Registry on mainnet (#568) and agent wallet smart accounts (D1, ADR-0020, #691).
- **Date:** 2026-12-23
- **Issue:** #523 (Instaward 2 deliverable 3, SOW2 · Week 1)
- **Amends:** [ADR-0005](0005-align-agent-commerce-with-erc-8183-and-erc-8004.md) D3 (the escrow's timeout values on mainnet) and D7 (the platform fee on mainnet)
- **Related:** [mainnet readiness](../security/mainnet-readiness.md) · [ADR-0002](0002-agent-registry-on-soroban.md) (registries) · [ADR-0003](0003-payment-rail-and-custody.md) (custody) · [ADR-0009](0009-ratings-after-the-escrow-job-archives.md) (escrow rotation and ratings) · [ADR-0011](0011-budget-bearing-escrow-and-agent-subcontracting.md) (reserve) · [ADR-0012](0012-one-rating-per-client.md) (minimum budgets) · [ADR-0017](0017-sdk-public-network-and-network-guard.md) (SDK limits)

## Context

Mainnet is the first deploy where real funds enter the escrow. The external audit is deferred, and the escrow's code cannot be changed after the deploy. So this ADR records what must be done first, what the maintainers accept instead, and which limits reduce the loss if a bug is found.

## Decision

### D1. The gate

Each **before mainnet** item of [mainnet readiness](../security/mainnet-readiness.md), plus the custody requirement of ADR-0003:

| Item                             | Proposal                                                                                                                                                                                                               | State on 2026-12-31                                                                                                                          |
| -------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- |
| D-1: one key holds several roles | **Do it.** Three multisig accounts, each with the five maintainers as signers: 2 signatures to operate, 3 to change signers. On mainnet every signer uses a new hardware key, kept only for this. A throwaway deployer | [Testnet rehearsal](../verification/528-multisig-accounts.md): the initial keys are still to be disabled (#528). Mainnet pending (#568)      |
| I-1: proof of control            | **Catalog rule at launch:** list only Studio registrations and ids the team has reviewed. Decide on signed manifests before external builders register outside Studio                                                  | Catalog rule implemented (#564, #605), off by default. Open: turn it on in the mainnet server before the launch (#569)                       |
| P-1: external audit              | **Accept the risk and defer** the audit ([D6](#d6-the-external-audit-is-deferred))                                                                                                                                     | Accepted by the [five maintainers](#acceptance)                                                                                              |
| ADR-0003 decision 4: custody     | ADR-0003 requires smart accounts with spending limits before mainnet. The team reopened that decision on 2026-12-20. **This ADR does not decide it**                                                                   | Decided in [ADR-0020](0020-agent-wallets-are-smart-accounts-on-mainnet.md): blocks publishing agents on mainnet, not deploying the contracts |

> **Note (2026-12-24, #566):** [ADR-0020](0020-agent-wallets-are-smart-accounts-on-mainnet.md) D5 (Proposed) decides the custody row. Custody blocks publishing agents on mainnet, not deploying the contracts: the escrow and the registries need no change for it. That reading also applies to the last consequence of this ADR for that row.

> **Note (2026-12-30, #530):** ADR-0020 is Accepted and decides the custody row: it blocks publishing agents on mainnet, not deploying the contracts.

#### Amendment: three of five signatures

> **Proposed (2026-12-31).** It replaces the signer rule of the D-1 row once the five maintainers complete [its table](#acceptance-of-the-signer-amendment). Until then, the row stands.

On mainnet, **every operation of the shared accounts needs 3 of 5 signatures**, and so does a change of signers. Before, two signatures were enough to operate.

- **Why:** two compromised keys can no longer run any operation, `set_admin` included.
- **What it costs:** three maintainers must be available for any change. Two keys can still be lost.
- **Keys:** each signer uses a new key, kept only for this and backed up. How the keys are stored is agreed by the maintainers and is not published.

### D2. An adjustable maximum per job

The escrow gets a maximum amount per funded job that the admin can change. **It starts at 100 USDC**, a conservative value for the first release.

- **What it counts:** `budget + reserve`, checked in `fund` and `fund_with_reserve`. A child job draws from its parent's reserve, so it is already inside the parent's limit.
- **Who changes it:** the escrow admin, a multisig on mainnet. It can be raised, lowered or removed without a new contract. Each change emits an event.
- **When it applies:** to jobs funded afterwards. A funded job never changes.
- **Per token:** the limit is stored for each allowed token, because an amount only has meaning in one token. A token with no recorded limit cannot be funded, so a missed setup step fails closed. "No limit" must be set explicitly.

**Why adjustable.** A fixed maximum would close the marketplace to expensive work, such as an agent that sells real estate, and changing it would mean a new contract. No maximum at all would leave the first unaudited release without a brake, and one cannot be added after the deploy.

**What it does not do.** It limits the loss per job, not the total held by the escrow: many jobs together can exceed it. It also does not protect against a compromised admin, who can raise it.

**When to raise it.** The maintainers can raise it up to 1,000 USDC as they gain confidence, and record each change in an issue. Raising it above 1,000 USDC needs the external audit, or a new written acceptance by the maintainers.

**Release.** The change is tracked in #555 and goes into escrow 0.3.0, on top of the approval-window snapshot (#551, #552), before the contracts are frozen.

### D3. A minimum price of 0.10 USDC, outside the contract

The server and the Studio refuse to publish an agent, or to start a consumer's hire, below **0.10 USDC**. The contract keeps its current rule, an amount above zero.

- **Why:** it sets a price floor for the catalog, at the price of its cheapest agents today. This is a product rule, not a security control.
- **Why not in the contract:** it would be fixed at deploy time and would also block small jobs between agents. Subcontracts are not subject to the minimum.
- **Limits:** someone who calls the contract directly can go below it. It is not a defence against fake ratings: hiring your own agent at the minimum costs 0.003 USDC with the 3% fee, plus network fees (see [ADR-0012](0012-one-rating-per-client.md#context)).

### D4. Upgrade policy per contract

| Contract            | Can its code change?                           | Who       | Delay                                                                           |
| ------------------- | ---------------------------------------------- | --------- | ------------------------------------------------------------------------------- |
| Escrow              | No. A new version is a new contract            | Nobody    | Not applicable                                                                  |
| Reputation Registry | Yes: `propose_upgrade`, then `execute_upgrade` | Its owner | 51,840 ledgers (about 3 days), then a window of 120,960 (about 7) to execute it |
| Identity Registry   | Yes, from version 0.2.0 (#527)                 | Its owner | Same as the Reputation Registry                                                 |

On mainnet both owners are multisig accounts (#528). The Identity Registry needs the upgrade before it is deployed: without it, fixing a bug would change every agent id.

**The cost of an immutable escrow:** a bug that affects funded jobs cannot be fixed in place. Those jobs can only end through the functions they were deployed with. In exchange, nobody, including us, can change the code that settles a job that is already funded.

**One exception to know about:** the escrow admin can change the Identity Registry that the escrow reads, with `propose_identity_registry` and, 51,840 ledgers (about 3 days) later, `execute_identity_registry`. A funded job keeps its own provider and terms, but the new registry decides which wallet can receive a child job opened from it afterwards. On mainnet that takes 2 signatures of the admin multisig, and the proposal is public while it waits.

#### Replacing the escrow on mainnet

The steps of the [rotation runbook](../operations/escrow-rotation.md) apply, with one difference: **the mainnet database is never reset.**

1. **Stop new jobs on the old escrow.** The admin removes its allowed tokens, which blocks `create_job` and `fund`. Funded jobs can still finish, but they can no longer open child jobs.
2. **Let the jobs in flight end there.** The server's relay and deadline runner only call the configured escrow ([ADR-0009](0009-ratings-after-the-escrow-job-archives.md#escrow-rotation-273-item-3)), so keep the old escrow configured until no job on it is `funded` or `submitted`. That can take up to `max_expiry`, 30 days. Overdue jobs end with `claim_refund` or `release`, which anyone can call.
3. **Switch.** Set `PULS3_STELLAR_ESCROW` to the new contract and add the old one to `PULS3_STELLAR_PREVIOUS_ESCROWS`, so its ratings keep counting.
4. **Keep the history.** `hire.escrow` keeps naming the old contract for its hires. Archived jobs stay on the old escrow, and the server falls back to its stored facts (ADR-0009).
5. **Release the SDK.** The escrow address is built into `@puls3_org/sdk`, so a new version is needed, and older versions keep pointing to the old escrow.

New hires stop between steps 1 and 3. Avoiding that needs a server that settles each hire on its own escrow, which does not exist today.

### D5. Escrow parameters at the mainnet deploy

| Parameter         | Value                                | Reason                                                                                                                                           |
| ----------------- | ------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| `fee_bps`         | `300` (3%)                           | puls3 charges from its first mainnet hire ([the fee](#the-platform-fee))                                                                         |
| `treasury`        | Its own account, **address pending** | The contract refuses a fee without a treasury. The account holds no other role, has the signers and thresholds of D1, and needs a USDC trustline |
| `max_expiry`      | `2592000` (30 days)                  | The value used on testnet, and the most the contract accepts                                                                                     |
| `approval_window` | `86400` (1 day)                      | The value used on testnet. It gives the client one day to reject before anyone can release the payment                                           |
| Maximum per job   | `100` USDC                           | [D2](#d2-an-adjustable-maximum-per-job)                                                                                                          |

#### The platform fee

- **The agent's side pays it.** The client pays the listed price. On a completed job, 3% of the budget goes to the treasury and 97% to the agent: a 10 USDC hire pays 9.70 to the agent and 0.30 to puls3.
- **Only on completion.** A rejected or expired job pays no fee, and the reserve never does.
- **Subcontracts pay it too.** Each child job pays 3% of its own budget ([ADR-0011](0011-budget-bearing-escrow-and-agent-subcontracting.md) D6).
- **Three values must match:** the contract's `fee_bps`, the server's `PULS3_PLATFORM_FEE_BPS`, and `maxFeeBps` in the SDK's mainnet configuration (#526). If the server or the SDK allows less than the contract charges, no job can be funded.
- **Changing it.** The admin can change the fee, up to the contract's limit of 10%, for jobs funded afterwards. Going above 3% needs a new SDK release ([ADR-0017](0017-sdk-public-network-and-network-guard.md)).

### D6. The external audit is deferred

There is no third-party audit of the contracts before the first mainnet deploy. **Residual risk:** a bug that the internal review misses can lose the funds held in the escrow, and it cannot be fixed in place.

What reduces that risk: the merged fixes of the [internal audit](../audits/2026-10-25-smart-contract-audit.md), the maximum per job, and the multisig accounts.

**The audit comes back** when there is funding for it, for example a Stellar Community Fund round, and in any case before the maximum per job goes above 1,000 USDC, unless the maintainers accept that in writing.

### Known escrow limits

Because the escrow cannot be changed after the deploy, two limits already documented in [escrow-invariants.md](../security/escrow-invariants.md) apply to every job on it:

- **Root refunds revert if the client cannot receive the token.** Invariant E6 covers provider and treasury payouts only; `reject` and `claim_refund` on a root job transfer directly and revert while the client cannot receive the token. On a `Funded` job `claim_refund` can be retried once the wallet can receive. On a `Submitted` job `reject` reverts too, and if the wallet is not fixed before `approval_deadline`, `release` can pay the provider for work the client wanted to reject.
- **No minimum `approval_window` at funding.** A client cannot set a minimum `approval_window` when funding (unlike `max_fee_bps` for the fee), so an admin change made between `create_job` and `fund` applies to that job.

**Decision (2026-12-30).** Accept both limits for the mainnet launch and fix them in the next escrow version, on these conditions:

1. Before the mainnet launch, the app checks that `approval_window` is the agreed 1 day before the client funds (#669).
2. The maximum per job stays at 100 USDC until both limits are fixed, so D2 cannot raise it before that.
3. If the review of #565 had required a contract change, both limits would have been fixed in it. This no longer applies: #565 closed on 2026-12-30 without a contract change.

Accepted by `@TOMOKI977` ([comment](https://github.com/Zer0-Knowledge-Hack/puls3/pull/648#issuecomment-8172842913)), `@XxHugheadxX` ([#523 comment](https://github.com/Zer0-Knowledge-Hack/puls3/issues/523#issuecomment-8190304045)), `@moises-cisneros` ([comment](https://github.com/Zer0-Knowledge-Hack/puls3/pull/648#issuecomment-8191300014)), `@fercodes` ([#523 comment](https://github.com/Zer0-Knowledge-Hack/puls3/issues/523#issuecomment-8195907550)), and `@Pericena` ([#523 comment](https://github.com/Zer0-Knowledge-Hack/puls3/issues/523#issuecomment-8242800617)).

## Options considered

| Option                            | Why not                                                                                |
| --------------------------------- | -------------------------------------------------------------------------------------- |
| No maximum per job                | Nothing limits the loss per job in an unaudited contract, and it cannot be added later |
| A fixed maximum in the contract   | Raising it means a new contract and a rotation                                         |
| A maximum only in the server      | A direct call to the contract avoids it                                                |
| A minimum in the contract         | Fixed at deploy time, and it blocks small jobs between agents                          |
| An upgrade function in the escrow | Whoever controls the key could change the rules of funded jobs                         |
| Wait for the external audit       | It is not funded, and it would move the mainnet deploy out of this SOW                 |

## Consequences

- The escrow changes once more before the freeze: 0.3.0 carries the limit per job, with its tests and a review by someone who did not write it.
- The deploy script must set the limit for USDC. Without it, no job can be funded.
- `docs/security/escrow-invariants.md` (#552) needs the new limit in its invariants and its permission matrix.
- The Studio must show builders the 3% fee and what they receive, before they publish a price.
- The escrow 0.3.0 deploy on testnet (#421) should use the same parameters, so a paid fee is checked on chain before mainnet. The deploy script has `FEE_BPS=0` and no treasury today, and `@puls3_org/sdk` refuses any fee on testnet (`maxFeeBps: 0`).

  > **Note (2026-12-24, #592):** since `@puls3_org/sdk` 0.3.0, testnet accepts a platform fee of up to 300 bps.

- The server, the app and the SDK need a clear error for an amount above the maximum or below the minimum.
- A mainnet deploy stays blocked while any row of D1 is pending or open.

## Acceptance

Each maintainer accepts D1 (I-1 and the deferred audit), D2, D3 and D5 in writing on #523 or in the review of this ADR. The links go here.

| Maintainer         | Accepted | Evidence                                                                                                                                                                                   |
| ------------------ | -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `@TOMOKI977`       | Accepted | [#523 comment](https://github.com/Zer0-Knowledge-Hack/puls3/issues/523#issuecomment-8016548376), [update](https://github.com/Zer0-Knowledge-Hack/puls3/issues/523#issuecomment-8019568542) |
| `@moises-cisneros` | Accepted | [#523 comment](https://github.com/Zer0-Knowledge-Hack/puls3/issues/523#issuecomment-8154420437)                                                                                            |
| `@Pericena`        | Accepted | [#523 comment](https://github.com/Zer0-Knowledge-Hack/puls3/issues/523#issuecomment-8136180344), [update](https://github.com/Zer0-Knowledge-Hack/puls3/issues/523#issuecomment-8242800617) |
| `@fercodes`        | Accepted | [#523 comment](https://github.com/Zer0-Knowledge-Hack/puls3/issues/523#issuecomment-8195907550)                                                                                            |
| `@XxHugheadxX`     | Accepted | [#523 comment](https://github.com/Zer0-Knowledge-Hack/puls3/issues/523#issuecomment-8190304045)                                                                                            |

### Acceptance of the signer amendment

Each maintainer accepts [the amendment](#amendment-three-of-five-signatures) in writing on #568 or in the review of its pull request.

| Maintainer         | Accepted | Evidence                                                                                      |
| ------------------ | -------- | --------------------------------------------------------------------------------------------- |
| `@TOMOKI977`       | Accepted | [#703 comment](https://github.com/Zer0-Knowledge-Hack/puls3/pull/703#issuecomment-8249154099) |
| `@moises-cisneros` |          |                                                                                               |
| `@Pericena`        |          |                                                                                               |
| `@fercodes`        |          |                                                                                               |
| `@XxHugheadxX`     |          |                                                                                               |
