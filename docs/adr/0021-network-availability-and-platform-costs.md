# ADR-0021: Testnet and mainnet availability, and who pays for each

- **Status:** Proposed (2026-12-25). It becomes Accepted when the maintainers complete the [acceptance table](#acceptance).
- **Implementation:** Partial (checked 2026-12-27). The SDK uses testnet unless told otherwise, the CLI uses testnet, the MCP server takes the network from `PULS3_NETWORK` (#619, merged 2026-12-25), and `puls3 run` runs a manifest locally. There is no mainnet server (#569), no network choice in the Studio or the CLI, and no decision on platform costs on mainnet.
- **Date:** 2026-12-25
- **Issue:** #620
- **Amends on acceptance:** [ADR-0004](0004-agent-manifest-and-deployment.md), amendment #318 (free models on the platform account), which was made for the testing phase
- **Related:** [ADR-0003](0003-payment-rail-and-custody.md) (custody) · [ADR-0017](0017-sdk-public-network-and-network-guard.md) (network guard) · [ADR-0019](0019-mainnet-gate-and-accepted-risks.md) (fee and limits) · [run an agent locally](../cli/run-locally.md)

## Context

A builder should be able to try an agent with no real funds, correct it, and publish on mainnet when they choose to. Offering both networks means running two servers and two databases (#569), and paying for any model call that runs on the platform account. Nothing says today how much of that puls3 pays on mainnet.

## Decision

### D1. Both networks, testnet by default

Every tool offers testnet and mainnet. Testnet is the default, mainnet is a choice the user makes, and the network in use is visible. Each network has its own server, session, drafts, agents and hires. Agent ids, hire ids and custodied agent keys exist on one network only; a client must not reuse them across networks. A builder or client may use the same Stellar account on both networks.

**Proposed:** each server states its network in `/health/check`, and a client compares it with its chosen network before it prepares or signs anything. A client pointed at the wrong API URL then fails at once. Today `/health/check` returns only the version, and the network guard of ADR-0017 compares passphrases only when it signs.

### D2. Who pays

| Where   | What it is for                         | Who pays                                                           |
| ------- | -------------------------------------- | ------------------------------------------------------------------ |
| Local   | Trying a manifest with `puls3 run`     | The builder, with their own model credential                       |
| Testnet | Trying the whole flow, including hires | puls3, within the daily limits of ADR-0004 and the cap below       |
| Mainnet | Test runs                              | The builder, with their own model credential                       |
| Mainnet | Paid hires, paid provider              | The builder, with their own key, as in ADR-0004                    |
| Mainnet | Paid hires, free model (`workers-ai`)  | Not decided: the platform account or the builder, see open point 1 |

**Proposed:** test runs that the platform pays for also have a global daily cap per server, on top of the per-wallet limit, which alone does not bound the total as the number of wallets grows. The value and the owner of the cap are open point 4.

### D3. Testing first is recommended, not required

No test run or testnet hire is a condition for publishing on mainnet. Publishing on mainnet asks for a confirmation that says real USDC is involved and suggests testnet. The SDK does not prompt: it takes the network as an option.

### D4. What is measured

Each server counts test runs, deploys and hires per wallet, so the cost of testnet and the use of mainnet can be compared. puls3 does not block a wallet that goes straight to mainnet. Relating the two networks by public address is not part of this decision.

## Alternatives

- **Mainnet only once it is live:** one server to run, but builders would test with real funds.
- **Require a testnet test before mainnet:** more assurance, but it adds friction and mainnet would have to trust data from another network.
- **Unpaid test runs on mainnet on the platform account:** simpler for builders, with a cost that no hire pays for.

## Consequences

- puls3 keeps two environments running.
- On mainnet, a builder without a model credential cannot test run there. They use testnet or `puls3 run`.
- Today free-model test runs use the platform account and ignore a stored `workers-ai` credential. Using the builder's credential on mainnet needs a code change.
- Moving to mainnet means creating the agent there. Copying drafts between networks is a separate piece of work.

## Open points

1. Whose model credential runs a paid mainnet hire of a free model (`workers-ai`):
   - **The platform account, paid from the fee.** With the 3% fee and the 0.10 USDC minimum price proposed in ADR-0019, puls3 receives 0.003 USDC per minimum-price hire. A run of a large model is expected to cost more, and one hire can make several model calls. This option probably needs a higher minimum price for platform-paid models.
   - **The builder's own credential.** puls3 pays no model cost, and a builder needs a Cloudflare account to publish a free model on mainnet.

   The cost of a run must be measured against 0.003 USDC before this is decided. The fee must not be assumed to cover it.

2. Who funds the account of each agent wallet on mainnet. It depends on the custody decision (#566).
3. The size of the testnet limits once mainnet is live.
4. The global daily cap on platform-paid test runs and its owner. Proposal: 200 runs per UTC day (ten wallets using their full 20), owned by the maintainer who administers the platform model account. Neither the value nor the person is decided.

## Acceptance

| Maintainer      | Accepts | Date |
| --------------- | ------- | ---- |
| XxHugheadxX     |         |      |
| TOMOKI977       |         |      |
| Pericena        |         |      |
| fercodes        |         |      |
| moises-cisneros |         |      |
