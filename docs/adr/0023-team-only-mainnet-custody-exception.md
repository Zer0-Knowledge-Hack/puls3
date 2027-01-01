# ADR-0023: A team-only custody exception for the first mainnet agents

- **Status:** Proposed (2026-12-31)
- **Implementation:** None. Tracked in [#717](https://github.com/Zer0-Knowledge-Hack/puls3/issues/717), [#718](https://github.com/Zer0-Knowledge-Hack/puls3/issues/718) and [#719](https://github.com/Zer0-Knowledge-Hack/puls3/issues/719).
- **Amends:** [ADR-0020](0020-agent-wallets-are-smart-accounts-on-mainnet.md) D5 and its conditions before mainnet, and [ADR-0003](0003-payment-rail-and-custody.md) decision 4
- **Related:** [ADR-0019](0019-mainnet-gate-and-accepted-risks.md) · [mainnet readiness](../security/mainnet-readiness.md)
- **Issue:** [#716](https://github.com/Zer0-Knowledge-Hack/puls3/issues/716)

## Context

ADR-0020 allows no server-custodied agent wallet on mainnet, and its smart
accounts are not built ([#691](https://github.com/Zer0-Knowledge-Hack/puls3/issues/691)). The three Instaward 2 deliverables ship on
mainnet, including one paid hire started from the MCP server.

## Decision

Mainnet opens in three stages.

| Stage          | Who publishes | Who hires                                |
| -------------- | ------------- | ---------------------------------------- |
| 1. During SOW2 | The team      | The team                                 |
| 2. After SOW2  | The team      | Any client, up to a low maximum per hire |
| 3. With #691   | Any builder   | Any client                               |

Until stage 3, team agents use wallets the server custodies (ADR-0003
decision 4). The MCP server, the SDK and the CLI keep their tools and commands.

### Limits

- The team may publish several agents, and they may subcontract each other.
- No paid tools (ADR-0006).
- Team wallets are a server list. With the list empty or malformed, nobody
  publishes or hires on mainnet.
- Each agent wallet is a new key, used for nothing else.
- **Proposed cap:** 5 USDC and 5 XLM in each agent wallet.
- The launch catalog rule ([#564](https://github.com/Zer0-Knowledge-Hack/puls3/issues/564)) is on.
- The database backup is restored in a rehearsal before publishing ([#660](https://github.com/Zer0-Knowledge-Hack/puls3/issues/660)).

### Owner, withdrawal and stop

- **Owners:** `@Pericena` and `@fercodes`.
- An owner withdraws a balance after each hire and whenever it nears the cap
  ([#718](https://github.com/Zer0-Knowledge-Hack/puls3/issues/718)).
- To stop an agent: hide it with `PULS3_HIDDEN_AGENT_IDS` and withdraw its
  balance. Emptying the team list stops every publish and hire. The runbook of [#718](https://github.com/Zer0-Knowledge-Hack/puls3/issues/718)
  has the steps.

### End of the exception

It ends when [#691](https://github.com/Zer0-Knowledge-Hack/puls3/issues/691) is complete: each team agent closes its open jobs and
moves to a smart account with `set_agent_wallet`. **Proposed end date:**
2027-03-31. Passing it without [#691](https://github.com/Zer0-Knowledge-Hack/puls3/issues/691) needs a new decision.

## Consequences

- The three deliverables can ship on mainnet before the smart accounts.
- Users cannot publish, and clients outside the team cannot hire, during SOW2.
- The risk accepted is limited to team funds under the cap. Its analysis is
  recorded privately.
- Team agents have to be migrated.

## Acceptance

Each maintainer accepts this ADR in writing in its review, by 2027-01-01.

| Maintainer         | Accepted | Evidence |
| ------------------ | -------- | -------- |
| `@TOMOKI977`       |          |          |
| `@moises-cisneros` |          |          |
| `@Pericena`        |          |          |
| `@fercodes`        |          |          |
| `@XxHugheadxX`     |          |          |
