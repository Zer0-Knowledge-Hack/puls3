# ADR-0021: Testnet and mainnet availability, and who pays for each

- **Status:** Proposed (2026-12-25). It becomes Accepted when the maintainers complete the [acceptance table](#acceptance).
- **Implementation:** Partial (checked 2026-12-25). The SDK and the CLI use testnet unless told otherwise, the MCP server takes the network from `PULS3_NETWORK` (#619, in review), and `puls3 run` runs a manifest locally. There is no mainnet server (#569), no network choice in the Studio or the CLI, and no decision on platform costs on mainnet.
- **Date:** 2026-12-25
- **Issue:** #620
- **Amends on acceptance:** [ADR-0004](0004-agent-manifest-and-deployment.md), amendment #318 (free models on the platform account), which was made for the testing phase
- **Related:** [ADR-0003](0003-payment-rail-and-custody.md) (custody) · [ADR-0017](0017-sdk-public-network-and-network-guard.md) (network guard) · [ADR-0019](0019-mainnet-gate-and-accepted-risks.md) (fee and limits) · [run an agent locally](../cli/run-locally.md)

## Context

A builder should be able to try an agent with no real funds, correct it, and publish on mainnet when they choose to. Offering both networks means running two servers and two databases (#569), and paying for any model call that runs on the platform account. Nothing says today how much of that puls3 pays on mainnet.

## Decision

### D1. Both networks, testnet by default

Every tool offers testnet and mainnet. Testnet is the default, mainnet is a choice the user makes, and the network in use is visible. Each network has its own server, session, keys, drafts, agents and hires. Nothing is used across networks.

### D2. Who pays

| Where   | What it is for                         | Who pays                                                                                      |
| ------- | -------------------------------------- | --------------------------------------------------------------------------------------------- |
| Local   | Trying a manifest with `puls3 run`     | The builder, with their own model credential                                                  |
| Testnet | Trying the whole flow, including hires | puls3, within the daily limits of ADR-0004                                                    |
| Mainnet | Real use                               | Test runs use the builder's own credential. A paid hire pays for its run, see the open points |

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
- Moving to mainnet means creating the agent there. Copying drafts between networks is a separate piece of work.

## Open points

1. The cost of one model run against the 3% fee on the minimum price (ADR-0019). This must be measured before free models are offered on mainnet.
2. Who funds the account of each agent wallet on mainnet. It depends on the custody decision (#566).
3. The size of the testnet limits once mainnet is live.

## Acceptance

| Maintainer      | Accepts | Date |
| --------------- | ------- | ---- |
| XxHugheadxX     |         |      |
| TOMOKI977       |         |      |
| Pericena        |         |      |
| fercodes        |         |      |
| moises-cisneros |         |      |
