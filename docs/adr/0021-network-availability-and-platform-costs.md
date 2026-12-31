# ADR-0021: Testnet and mainnet availability, and who pays for each

- **Status:** Accepted (2026-12-31): the five maintainers completed the [acceptance table](#acceptance).
- **Implementation:** Partial (checked 2026-12-31). The SDK uses testnet unless told otherwise, the CLI uses testnet, the MCP server takes the network from `PULS3_NETWORK` (#619, merged 2026-12-25), the app is built for one network, testnet by default (#690, merged 2026-12-31), and `puls3 run` runs a manifest locally. There is no mainnet server (#569), the CLI has no network choice, the testnet and mainnet apps do not link to each other, and the platform cost limits are not built (#679).
- **Date:** 2026-12-25
- **Issue:** #620
- **Amends on acceptance:** [ADR-0004](0004-agent-manifest-and-deployment.md), amendment #318 (free models on the platform account), which was made for the testing phase
- **Related:** [ADR-0003](0003-payment-rail-and-custody.md) (custody) · [ADR-0017](0017-sdk-public-network-and-network-guard.md) (network guard) · [ADR-0019](0019-mainnet-gate-and-accepted-risks.md) (fee and limits) · [run an agent locally](../cli/run-locally.md)

## Context

A builder should be able to try an agent with no real funds, correct it, and publish on mainnet when they choose to. Offering both networks means running two servers and two databases (#569), and paying for any model call that runs on the platform account. This ADR says how much of that puls3 pays on mainnet.

## Decision

### D1. Both networks, testnet by default

Every tool offers testnet and mainnet. Testnet is the default, mainnet is a choice the user makes, and the network in use is visible. Each network has its own server, session, drafts, agents and hires. Agent ids, hire ids and custodied agent keys exist on one network only; a client must not reuse them across networks. A builder or client may use the same Stellar account on both networks.

**Proposed:** each server states its network in `/health/check`, and a client compares it with its chosen network before it prepares or signs anything. A client pointed at the wrong API URL then fails at once. Today `/health/check` returns only the version, and the network guard of ADR-0017 compares passphrases only when it signs.

### D2. Who pays

| Where   | What it is for                         | Who pays                                                   |
| ------- | -------------------------------------- | ---------------------------------------------------------- |
| Local   | Trying a manifest with `puls3 run`     | The builder, with their own model credential               |
| Testnet | Trying the whole flow, including hires | puls3 for free models, within its limits; else the builder |
| Mainnet | Test runs                              | The builder, with their own model credential               |
| Mainnet | Paid hires, free model (`workers-ai`)  | puls3, on the platform account, within a daily total       |
| Mainnet | Paid hires, the builder's own model    | The builder, with their own key                            |

**Proposed:** an agent runs either way, on both networks:

- **A free model** on the platform account. puls3 pays for it within a limit.
- **The builder's own key**, on Anthropic or on any OpenAI-compatible endpoint, including a self-hosted model ([#678](https://github.com/Zer0-Knowledge-Hack/puls3/issues/678), [#680](https://github.com/Zer0-Knowledge-Hack/puls3/issues/680)). Today only Anthropic is supported.

**Proposed:** everything puls3 pays for has a daily total per server, stored in the database ([#679](https://github.com/Zer0-Knowledge-Hack/puls3/issues/679)). Hires on the platform account have their own total, so test runs cannot use up what paid hires need. Test runs have a global cap on top of the per-wallet limit, which alone does not bound the total as the number of wallets grows. Today the limits are 20 test runs per wallet and 10 hire runs per agent, each per UTC day, counted in memory, with no total.

### D3. Testing first is recommended, not required

No test run or testnet hire is a condition for publishing on mainnet. Publishing on mainnet asks for a confirmation that says real USDC is involved, suggests testnet and says that drafts are not copied between networks, so an agent tried on testnet is created again on mainnet. The SDK does not prompt: it takes the network as an option.

### D4. What is measured

**Proposed, not built yet:** each server counts test runs, deploys and hires per wallet, so the cost of testnet and the use of mainnet can be compared. puls3 does not block a wallet that goes straight to mainnet. Relating the two networks by public address is not part of this decision.

## Alternatives

- **Mainnet only once it is live:** one server to run, but builders would test with real funds.
- **Require a testnet test before mainnet:** more assurance, but it adds friction and mainnet would have to trust data from another network.
- **Unpaid test runs on mainnet on the platform account:** simpler for builders, with a cost that no hire pays for.

## Consequences

- puls3 keeps two environments running.
- On mainnet, a builder without a model credential cannot test run there. They use testnet or `puls3 run`.
- Today free-model test runs use the platform account and ignore a stored `workers-ai` credential. Test runs that use the builder's credential on mainnet need a code change.
- Moving to mainnet means creating the agent there. Copying drafts between networks is a separate piece of work.

## Measured cost

First measurement, taken on 2026-12-30 with [#677](https://github.com/Zer0-Knowledge-Hack/puls3/pull/677). Tokens are the ones Workers AI reported, costs use the rates listed on 2026-12-29, and the fee is the 0.003 USDC that puls3 receives from a minimum-price hire (3% of 0.10 USDC, ADR-0019).

| Run                                             | Model                 | Tokens (input, output) | Cost        | Share of the fee |
| ----------------------------------------------- | --------------------- | ---------------------- | ----------- | ---------------- |
| Contract pre-audit, one call                    | Llama 3.3 70B         | 248, 390               | 0.00095 USD | 32%              |
| Report with tools and a child hire, three calls | Mistral Small 3.1 24B | 1,649, 241             | 0.00071 USD | 24%              |
| Short summary, Studio test run                  | Llama 3.3 70B         | 129, 34                | 0.00011 USD | 4%               |

These runs cost less than the fee. With the pre-audit input on Llama 3.3 70B, the cost reaches 0.003 USD at about 1,300 output tokens. This is one run of each kind with short inputs, not an average of real use, and the fee also has to cover other costs.

The daily allocation is the tighter limit: the pre-audit run uses about 86 neurons, so the 10,000 free neurons per day cover about 115 runs like it, tests and hires together.

## Open points

1. The daily total for hires on the platform account, and whether platform-paid models need a higher minimum price for long answers.
2. The size of the testnet limits once mainnet is live.
3. The global daily cap on platform-paid test runs and its owner. Proposal: 50 runs per UTC day (about 4,300 neurons for runs like the pre-audit, which leaves more than half of the free allocation for hires), owned by the maintainer who administers the platform model account. Neither the value nor the person is decided.

The account of each agent wallet on mainnet follows [ADR-0020](0020-agent-wallets-are-smart-accounts-on-mainnet.md) D4: the builder pays when publishing.

## Acceptance

| Maintainer      | Accepts                            | Date       |
| --------------- | ---------------------------------- | ---------- |
| XxHugheadxX     | D1 to D4, with the condition below | 2026-12-31 |
| TOMOKI977       | D1 to D4, with the condition below | 2026-12-31 |
| Pericena        | D1 to D4, with the condition below | 2026-12-31 |
| fercodes        | D1 to D4, with the condition below | 2026-12-31 |
| moises-cisneros | D1 to D4, with the condition below | 2026-12-31 |

Condition of the acceptances: before paid hires run on the platform account on mainnet, the daily totals and their owner are decided and [#679](https://github.com/Zer0-Knowledge-Hack/puls3/issues/679) is done.
