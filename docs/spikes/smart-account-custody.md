# Spike: minimal smart account for agent wallets

- **Date:** 2026-12-24
- **Issue:** [#566](https://github.com/Zer0-Knowledge-Hack/puls3/issues/566)
- **Code:** [`spikes/smart-account-custody/`](../../spikes/smart-account-custody/)
- **Scope of the evidence:** local Soroban sandbox, and one testnet run (2026-12-24) of the first design, which had three rules.

## Result

A minimal smart account is feasible without changing our contracts. It needs
policy contracts of our own and changes to the server and the SDK.

The account has four rules, all created by its constructor:

| Rule | Signer    | Allowed                                                                                                           | Policies                     |
| ---- | --------- | ----------------------------------------------------------------------------------------------------------------- | ---------------------------- |
| 0    | Builder   | Anything, including changing and revoking the other rules                                                         | none                         |
| 1    | Agent key | Escrow: `create_job`, `fund`, `fund_with_reserve`, `create_child_job`, `submit`, `complete`, `reject`, `withdraw` | agent policy (child limit)   |
| 2    | Agent key | USDC: `transfer` to listed payees                                                                                 | agent policy, spending limit |
| 3    | Agent key | USDC: `transfer` to the payout address                                                                            | agent policy                 |

## What the tests show

Run `cargo test` in the spike directory; the recorded run used the `rust:1.98`
Docker image: 24 passed, 1 ignored (the cost estimate). The calls under test pass
through the real `__check_auth` with real Ed25519 signatures. Refusals assert the
error code of the refusing contract, except a wrong key, which fails in the host.

- The agent key submits a job, hires another agent (`create_job` and `fund`, with
  the USDC leaving the account) and withdraws a deferred payout.
- It is refused for other escrow functions, `approve`, a transfer to an unlisted
  or muxed address, the admin rule, any change to the rules and any change to a
  limit.
- The USDC limit stops the third 1 USDC hire under a 2.5 USDC cap, and frees up
  after the period. The tests use a small cap; the proposed default is 25 USDC
  per 17,280 ledgers.
- Child jobs are metered by `budget + reserve`, in a window separate from the
  USDC one.
- The sweep rule pays only the payout address, without a limit, and spends none
  of the hire limit.
- The admin changes both limits and the payout address, adds a rule for a
  replacement escrow, and revokes the three agent rules with one call.
- A client can read the rules, policy parameters and limits back before binding
  the account.
- Using a rule extends the policy's storage to 30 days.

### Delegated builder signer

The admin is a `Delegated` `G` signer in two tests, with a sandbox account whose
key signs `sha256(HashIdPreimage)`, the hash a wallet's `signAuthEntry` signs.

- `set_agent_wallet` works with two entries: the account's, which names the
  builder and holds no signature, and the builder's, whose root is
  `set_agent_wallet` with `__check_auth(AuthDigestPreimage)` as a sub-invocation.
  Two separate builder entries are refused.
- `remove_context_rule` works with the account's entry and a builder entry for
  `__check_auth` alone.
- Simulation does not return the `__check_auth` part; the client builds it.

**Proven later,** on testnet on 2026-12-27: a real wallet signed these entries and
the transactions succeeded ([ADR-0020](../adr/0020-agent-wallets-are-smart-accounts-on-mainnet.md#conditions)).
The builder as transaction source (source account credentials) is not tested.

## Testnet run

This run used the first design: three rules, the payout address inside the USDC
rule, no child limit and no `withdraw`. `testnet/run.mjs` has been adapted to
the current constructor and **has not been run since**. `results.json` is the
first design's record.

It generates throwaway keys, deploys its own registry, escrow and
token, and runs the account through them. The escrow and registry are built from
`4f287b48`, the last commit on `soroban-sdk` 28; `main` has newer contract changes.
The entry points and argument positions the policies use are the same. The
token is a test asset, not USDC. All hashes are in
[`testnet/results.json`](../../spikes/smart-account-custody/testnet/results.json).

Account: [`CD6NGI5L`](https://stellar.expert/explorer/testnet/contract/CD6NGI5LM76X4BAIFBG73MIE5SAIE5RIAJ427BDVDEV2YZQ65DRZCLNN).

| Step                                           | Transaction                                                                                                               | Fee (XLM) |
| ---------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------- | --------- |
| Builder points the agent wallet at the account | [`322063b7`](https://stellar.expert/explorer/testnet/tx/322063b7e2eaaeb5d5c033800ab8e1563d05ac16937c4838077dc301c3294621) | 0.0186    |
| Deploy one account                             | [`cce4b443`](https://stellar.expert/explorer/testnet/tx/cce4b4437cdba05d92b70179a31900cb7efc4d9d6d92481a683086d3e3d77454) | 0.0490    |
| Submit a consumer's job                        | [`d34aac5b`](https://stellar.expert/explorer/testnet/tx/d34aac5bb35e2740ef6ab948da67496c6d296f30412b70d29e89dd7369af0706) | 0.0293    |
| Hire another agent: create                     | [`40d4fa90`](https://stellar.expert/explorer/testnet/tx/40d4fa9044a70168ee7a9fb4646347713c251c3e89fd901b13239a82af56d272) | 0.0662    |
| Hire another agent: fund                       | [`9fc3eb8c`](https://stellar.expert/explorer/testnet/tx/9fc3eb8cb625973ce0b9f79a6e2b607a3334bfd644616f601c8a590dcbf64652) | 0.0325    |
| Approve the other agent's work                 | [`d260c8e1`](https://stellar.expert/explorer/testnet/tx/d260c8e153b28da0179bf51f81a1a88f32b7722b1011b88d2ab0f0751d00e8c4) | 0.0017    |
| Fund with an empty reserve                     | [`732eebb3`](https://stellar.expert/explorer/testnet/tx/732eebb315a81e3e048d117ebfc68f9ae629bee5c00c8da2fc0168ccad100089) | 0.0053    |
| Reject a job                                   | [`a37234c9`](https://stellar.expert/explorer/testnet/tx/a37234c9454080567cf8af028e99db515805d1def4ead4e57eaefa9df3c8dd50) | 0.0016    |
| Create a child job                             | [`1d2df0c7`](https://stellar.expert/explorer/testnet/tx/1d2df0c72b41a55d3732583b051681bc6231a9358975b3a591d60eff5cbc2079) | 0.0675    |
| Sweep to the payout address                    | [`d955149e`](https://stellar.expert/explorer/testnet/tx/d955149ecf3eef6d4d4c8c83e40e385b0acb476cb608c2828b8fddaa7398e2d8) | 0.0049    |
| Builder revokes the escrow rule                | [`d412b6ec`](https://stellar.expert/explorer/testnet/tx/d412b6ec8e34b4d235500a94d8ffbaf91de3609bd8647336022bcf480a2a0c90) | 0.0015    |

Refused in simulation: a transfer to an unlisted address, a transfer over the cap,
`approve`, the agent key under the admin rule, a payload with no signature, the
agent key removing a rule, and `create_job` after revocation. `withdraw` failed
too, but in the escrow itself (nothing to withdraw), so on testnet it says nothing
about the policy; the sandbox test covers it.

## Decisions for the ADR

**Signer type: external Ed25519**, not a delegated `G` address.

- The server keeps the seed it already custodies and encrypts. The agent needs no
  `G` account, so no base reserve or trustline per agent.
- A delegated signer needs a second authorization entry that transaction
  simulation does not return (documented in `stellar-accounts` 0.8.0), so the
  server would build it by hand. The spike did not test a delegated signer.

**A policy contract of our own is required.** OpenZeppelin ships thresholds and a
spending limit, but nothing that limits functions or payees or meters a child
job. It reuses OpenZeppelin's rolling limit for the meter and needs review before
mainnet.

**The limits are the bound that matters.** Do not treat the payee list as enough
on its own. Details are recorded privately.

**A rule with policies does not require a signature by itself.** The policy must
check the authenticated signers. Removing that check from the spike's policy makes
the no-signature test fail (observed on the first design).

**Admin signer: `Delegated` `G`.** Freighter's `signMessage` adds the SEP-53
prefix and `signAuthEntry` signs a `HashIdPreimage`; neither is the digest an
`External` Ed25519 signer verifies.

## Cost

Fees charged on testnet.

| Item                                             | Fee (XLM) |
| ------------------------------------------------ | --------- |
| One agent account, deploy and three rules        | 0.049     |
| Account code upload, once per version (46.8 kB)  | ~2.49     |
| Agent policy, spending limit and verifier upload | ~1.40     |
| First `submit` signed by the account             | 0.029     |
| A later `submit`                                 | 0.004     |

The two upload figures come from a first run that is not in `results.json`. The
recorded run reused the uploaded code, and its account upload step cost 115,890
stroops. Storage rent beyond the initial lifetime was not measured, and neither
was the four-rule account on testnet. The sandbox estimate for four rules is
9,149,418 stroops to deploy one account; the sandbox overstated the first
design's cost several times, so it is not a price.

**Who pays (proposal):** the platform pays the one-time deployments. The builder
pays the per-agent deployment when publishing. Today the builder only signs an
authorization entry for `set_agent_wallet` and the agent's `G` account is the
transaction source, so this adds XLM and a transaction signature for the builder.

## What changes outside the contracts

Server:

1. The envelope codec refuses anything but source-account credentials
   (`UnsupportedAuthorization`). It must accept address credentials.
2. A platform `G` account pays fees and is the transaction source, because a
   contract account cannot. One account serializes every agent on its sequence
   number: use channel accounts or a fee-bump pool.
3. For each authorization, the server picks one context rule id per context,
   signs `sha256(XDR(AuthDigestPreimage))` instead of the plain payload hash, and
   writes an `AuthPayload` map. `auth_entry_signer.dart` builds the payload hash
   today and can be extended.
4. Simulate again with the signed entry, so the fee covers `__check_auth`.
5. `agent_wallet` is keyed by address: the custody signer looks a key up by it,
   and the secret is encrypted with it as additional data. A contract account has
   a different address from the key that signs for it.
6. Deploy funds the agent's account and adds a USDC trustline today. A contract
   account needs a deployment instead, and no trustline.
7. Publishing an agent deploys the account and builds the builder's entries,
   including the `__check_auth` part.

SDK, CLI and MCP:

1. `checkPreparedAuthorization` refuses an entry with further calls and an entry
   for another address, so it refuses the builder's entries for a contract
   account. ADR-0020 D7 lists the new checks, which include reading the account
   on chain.
2. ADR-0017 D2 does not cover account deployment or admin actions: revoke,
   payout and limit changes, rotation.
3. Every surface that shows or takes the agent wallet must accept a `C` address,
   and needs commands for the admin actions.

## Lifecycle

- The rules pin the escrow. After a rotation, or to fix a policy, each builder
  adds the new rules and removes the old ones; there is no account upgrade.
- `job.provider` is fixed at creation, so a replaced account's rules and server
  key stay until its jobs close.
- The agent key can `transfer` to the escrow outside `fund`, and the escrow has
  no function that returns it. The USDC limit is the bound.
- `extend_ttl` and `extend_claimable_ttl` need no authorization, so they need no
  rule.

## Limits and constraints

- `stellar-accounts` 0.8.0, the latest audited release, requires `soroban-sdk` 28;
  `contracts/` is on 30. The account deploys separately, so this does not block
  production, but it cannot share the contracts workspace yet.
- A spending limit keeps at most 815 entries per period. The sweep rule keeps
  none.
- A payee list is fixed per rule: adding a tool provider means replacing the
  rule, which needs the builder and starts an empty history.
- A muxed destination is refused.

## Not verified

- The builder as a wallet (Freighter) admin signer.
- The four-rule design on testnet.
- x402 payments signed by a contract account, and facilitator support for them.
- The Dart signing changes. The testnet client is JavaScript.
- The current `main` escrow, and real USDC.
- The account wasm hash check of ADR-0020 D7, which needs the network.
- Rent to keep the account and its code alive.
- No security review of the spike code.
