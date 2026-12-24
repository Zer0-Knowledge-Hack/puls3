# ADR-0018: Upgrade policy of the contracts

- **Status:** Proposed (2026-12-22). It becomes Accepted when the maintainers accept [ADR-0019](0019-mainnet-gate-and-accepted-risks.md) ([#523](https://github.com/Zer0-Knowledge-Hack/puls3/issues/523)), whose D4 states the same policy.
- **Implementation:** Partial. The code of the three contracts follows this policy. Pending: the testnet rehearsal ([below](#testnet-rehearsal)) and the multisig owners.
- **Date:** 2026-12-22
- **Issue:** #527
- **Amends:** [ADR-0002](0002-agent-registry-on-soroban.md) decision 3, which left upgrades of the Identity Registry out of the MVP
- **Related:** [ADR-0005](0005-align-agent-commerce-with-erc-8183-and-erc-8004.md) (asks for an upgrade policy before mainnet; D5, drop-in registries) · [ADR-0011](0011-budget-bearing-escrow-and-agent-subcontracting.md) (escrow replacement) · [ADR-0015](0015-branching-and-artifact-versioning.md) (contract versions and provenance) · [mainnet readiness](../security/mainnet-readiness.md) (who holds the keys)

## Context

A Soroban contract can replace its own code and keep its address and data, but only if it was deployed with a function that does it. The choice is made at deploy time and cannot be added later.

The Identity Registry had no such function. Fixing a bug meant a new contract, and every agent would get a new id. Agent ids are referenced by escrow jobs, by feedback in the Reputation Registry and by third parties, so on mainnet that is not acceptable.

## Decision

| Contract            | Can its code change?                           | Who                              | Delay                                                             |
| ------------------- | ---------------------------------------------- | -------------------------------- | ----------------------------------------------------------------- |
| Escrow              | No. A new version is a new contract            | Nobody                           | Not applicable                                                    |
| Reputation Registry | Yes: `propose_upgrade`, then `execute_upgrade` | The owner                        | 51,840 ledgers (about 3 days), then a window of 120,960 (about 7) |
| Identity Registry   | Yes: same functions, from version 0.2.0        | The owner, a multisig on mainnet | Same as the Reputation Registry                                   |

- **Why the escrow is different.** It holds user funds. Nobody can change the rules of a job that is already funded, including us. The cost is that a bug affecting funded jobs cannot be fixed in place.
- **Why the registries can change.** They hold no funds, and their value is that the ids and the history stay. The risk is that the Identity Registry stores each agent's payment wallet: whoever controls the owner key could install code that redirects future payments. The timelock makes a proposal public about 3 days before it can run, and the multisig keeps one leaked key from being enough.
- **What the timelock does not do.** It gives time to notice and react. It does not stop an owner who controls the key: only the owner can cancel. Someone has to watch for `upgrade_proposed` events.
- **Transferring ownership** keeps a pending proposal, and the new owner can execute it. Check `pending_upgrade()` before accepting a registry, and cancel anything unexpected.
- **Renouncing ownership** makes a registry immutable for good. A proposal that was pending can never run, although `pending_upgrade()` still returns it.

### Differences from Stellar 8004

Function names, arguments and error codes 9, 10 and 11 are those of Stellar 8004 ([ADR-0005](0005-align-agent-commerce-with-erc-8183-and-erc-8004.md) D5). puls3 adds three things, as in the Reputation Registry: the events `upgrade_proposed`, `upgrade_cancelled` and `upgrade_executed`; an execution window, after which a proposal expires; and the error `UpgradeProposalExpired` (101).

The two registries do **not** share error numbers, because each one follows its Stellar 8004 counterpart:

| Error                    | Identity Registry | Reputation Registry |
| ------------------------ | ----------------- | ------------------- |
| `NoUpgradeProposed`      | 9                 | 10                  |
| `TimelockNotExpired`     | 10                | 11                  |
| `UpgradeAlreadyProposed` | 11                | 12                  |
| `UpgradeProposalExpired` | 101               | 101                 |

### Data-format rule

**A new version must read the storage that the old one wrote.** `__constructor` does not run on an upgrade, and there is no migration step.

1. Never rename, remove or change the type of a `DataKey` variant or of a field in a stored struct. The variant and field names are part of the stored key or value.
2. New data goes under a new `DataKey` variant, and the code handles its absence, because agents registered earlier do not have it.
3. Existing functions, events and error codes keep their signatures and numbers.
4. The new version keeps the upgrade functions. A version without them can never be upgraded again.

The test `storage_format_is_pinned` in the Identity Registry reads every stored key in its raw form and fails when rule 1 is broken.

## Upgrade procedure

1. Bump `version` in `Cargo.toml` and `CONTRACT_VERSION`, and merge.
2. Build that commit with its provenance ([contracts/README.md](../../contracts/README.md#build-provenance)) and upload the WASM with `stellar contract upload`. Check that the returned hash is the `sha256sum` of the file.
3. Extend the TTL of the uploaded code past the end of the execution window (`stellar contract extend --wasm-hash`). On testnet, new code lives at least 120,960 ledgers ([measured in ADR-0013](0013-keep-rated-jobs-alive-on-chain.md#the-network)), but a proposal can run up to 172,800 ledgers after it was made.
4. `propose_upgrade(new_wasm_hash)` from the owner. Publish the hash and the commit, so others can rebuild it during the timelock.
5. After `executable_at`, `execute_upgrade()` from the owner. To stop it before that, `cancel_upgrade()`.
6. Check `version()`, and that a known agent has the same id, owner and wallet. Record the new hash and commit in `contracts/deployments/<network>.json`.

## Testnet rehearsal

In progress. The Identity Registry deployed on testnet is 0.1.0 and has no upgrade function, so the rehearsal uses a new, separate contract. The upgrade was proposed on 2026-12-22 and can be executed from about 2026-12-25 05:14 UTC. Transactions, the agent before and after, and the last step: [verification note](../verification/527-identity-registry-upgrade.md).

## Consequences

- Agent ids survive a fix in the Identity Registry on mainnet.
- The Identity Registry owner becomes a powerful role. Before 0.2.0 it could only transfer or renounce ownership. It must be a multisig before mainnet ([mainnet readiness](../security/mainnet-readiness.md)).
- The testnet registry in `contracts/deployments/testnet.json` cannot be upgraded. Moving testnet to 0.2.0 means a new contract and a re-seed.
- Changing a stored type is no longer free: it needs a new key and code that reads both.
