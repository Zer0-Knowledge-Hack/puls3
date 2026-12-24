# Spike: minimal smart account for agent wallets

- **Date:** 2026-12-24
- **Issue:** [#566](https://github.com/Zer0-Knowledge-Hack/puls3/issues/566)
- **Code:** [`spikes/smart-account-custody/`](../../spikes/smart-account-custody/)
- **Scope of the evidence:** local Soroban sandbox and one testnet run (2026-12-24).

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

## Testnet run

`testnet/run.mjs` generates throwaway keys, deploys its own registry, escrow and
token, and runs the account through them. The escrow and registry are built from
`4f287b48`, one change behind `main` ([#551](https://github.com/Zer0-Knowledge-Hack/puls3/issues/551)),
and the token is a test asset, not USDC. All hashes are in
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
spending limit, but nothing that limits functions or payees. It is about 120 lines
and needs review before mainnet.

**The spending limit is the bound that matters.** Do not treat the payee list as
enough on its own. Details belong in a private security advisory.

**A rule with policies does not require a signature by itself.** The policy must
check the authenticated signers. Removing that check from the spike's policy makes
the no-signature test fail.

## Cost

Fees charged on testnet.

| Item                                             | Fee (XLM) |
| ------------------------------------------------ | --------- |
| One agent account, deploy and three rules        | 0.049     |
| Account code upload, once per version (46.8 kB)  | ~2.49     |
| Agent policy, spending limit and verifier upload | ~1.40     |
| `submit` signed by the account                   | 0.029     |

The upload figures come from a first run; the recorded run reused the uploaded
code. A sandbox estimate had put one account at ~0.38 XLM. Storage rent beyond the
initial lifetime was not measured.

**Who pays (proposal):** the platform pays the one-time deployments. The builder
pays the per-agent deployment when publishing, as the builder already signs
`set_agent_wallet` at that step.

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

- The builder as a wallet (Freighter) admin signer. The spike's admin is an
  Ed25519 key.
- x402 payments signed by a contract account, and facilitator support for them.
- The Dart signing changes. The testnet client is JavaScript.
- The current `main` escrow, and real USDC.
- Rent to keep the account and its code alive.
- No security review of the spike code.
