# Spike: minimal smart account for agent wallets

- **Date:** 2026-12-24
- **Issue:** [#566](https://github.com/Zer0-Knowledge-Hack/puls3/issues/566)
- **Code:** [`spikes/smart-account-custody/`](../../spikes/smart-account-custody/)
- **Scope of the evidence:** local Soroban sandbox. Nothing ran on testnet.

## Result

A minimal smart account is feasible without changing our contracts. It needs one
policy contract of our own and changes to the server's signing path.

The account has three rules, all created by its constructor:

| Rule | Signer    | Allowed                                                                                               | Policies                     |
| ---- | --------- | ----------------------------------------------------------------------------------------------------- | ---------------------------- |
| 0    | Builder   | Anything, including revoking the other rules                                                          | none                         |
| 1    | Agent key | Escrow: `create_job`, `fund`, `fund_with_reserve`, `create_child_job`, `submit`, `complete`, `reject` | agent policy                 |
| 2    | Agent key | USDC: `transfer` to listed payees                                                                     | agent policy, spending limit |

## What the tests show

Run `cargo test` in the spike directory. The calls under test pass through the
real `__check_auth` with real Ed25519 signatures.

- The agent key submits a job, and hires another agent: `create_job` and `fund`,
  with the USDC leaving the account.
- It is refused for `withdraw`, `approve`, a transfer to an unlisted address,
  the admin rule and any change to the rules.
- The spending limit stops the third 1 USDC hire under a 2.5 USDC cap, and
  frees up after the period.
- The builder revokes the agent rule, and the next `submit` fails.
- A payload with no signature, or signed by another key, is refused.

## Decisions for the ADR

**Signer type: external Ed25519**, not a delegated `G` address.

- The server keeps the seed it already custodies and encrypts. The agent needs no
  `G` account, so no base reserve or trustline per agent.
- A delegated signer needs a second authorization entry that transaction
  simulation does not return (documented in `stellar-accounts` 0.8.0), so the
  server would build it by hand. The spike did not test a delegated signer.

**A policy contract of our own is required.** OpenZeppelin ships thresholds and a
spending limit, but nothing that limits functions or payees. It is about 120 lines
and needs review before mainnet.

**The spending limit is the bound that matters.** Do not treat the payee list as
enough on its own. Details belong in a private security advisory.

**A rule with policies does not require a signature by itself.** The policy must
check the authenticated signers. Removing that check from the spike's policy makes
the no-signature test fail.

## Cost

Sandbox estimates from `cargo test cost -- --ignored --nocapture`, after
`stellar contract build`. They exclude the transaction inclusion fee and are not
a substitute for a testnet measurement.

| Item                                       | Wasm size         | Estimated fee                      |
| ------------------------------------------ | ----------------- | ---------------------------------- |
| Account code upload (once per version)     | 46.8 kB           | ~2.84 XLM                          |
| One agent account (deploy and three rules) | -                 | ~0.38 XLM                          |
| Agent policy, spending limit, verifier     | 9.9, 14.1, 1.2 kB | one deployment each, not estimated |

**Who pays (proposal):** the platform pays the one-time deployments. The builder
pays the per-agent deployment when publishing, as the builder already signs
`set_agent_wallet` at that step. Storage rent must also be extended over time.

## What changes in the server

1. The envelope codec refuses anything but source-account credentials
   (`UnsupportedAuthorization`). It must accept address credentials.
2. A platform `G` account pays fees and is the transaction source, because a
   contract account cannot.
3. For each authorization, the server picks one context rule id per context,
   signs `sha256(XDR(AuthDigestPreimage))` instead of the plain payload hash, and
   writes an `AuthPayload` map. `auth_entry_signer.dart` builds the payload hash
   today and can be extended.
4. Simulate again with the signed entry, so the fee covers `__check_auth`.
5. Deploying the account becomes part of publishing an agent.

## Limits and constraints

- `stellar-accounts` 0.8.0, the latest audited release, requires `soroban-sdk` 28;
  `contracts/` is on 30. The account deploys separately, so this does not block
  production, but it cannot share the contracts workspace yet.
- A sweep to the builder ([#532](https://github.com/Zer0-Knowledge-Hack/puls3/issues/532))
  spends the same limit as hires and tool payments.
- The spending limit keeps at most 815 transfers per period.
- The payee list is fixed per rule: adding a tool provider needs the builder's
  signature.

## Not verified

- Testnet deployment, transaction hashes and real fees.
- The builder as a wallet (Freighter) admin signer. The spike's admin is an
  Ed25519 key.
- `set_agent_wallet` with the account's address, signed by a real wallet.
- x402 payments signed by a contract account, and facilitator support for them.
- `create_child_job`, `complete`, `reject` and `fund_with_reserve` through the
  account: they are on the allow-list but no test exercises them.
- The Dart signing changes.
- Resource cost of `__check_auth` per call.
- No security review of the spike code.
