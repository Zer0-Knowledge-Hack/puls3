# Identity Registry upgrade: testnet rehearsal (#527)

Rehearsal of the timelocked upgrade of [ADR-0018](../adr/0018-contract-upgrade-policy.md) on **testnet**, with a separate registry and a throwaway owner key. The registry in `contracts/deployments/testnet.json` was not touched.

**Status (2026-12-25): done.** The upgrade ran in ledger 6,430,397 (2026-12-25 05:14 UTC), 5 ledgers after the timelock ended at 6,430,392. The agent kept its id, owner, wallet and URI.

## Setup

- **Registry:** [`CD6U5GRGS2GE5WKCTFJ3RIRPWNUE2TE2S7PAJB4HJAWGNCP5JUALPAP3`](https://stellar.expert/explorer/testnet/contract/CD6U5GRGS2GE5WKCTFJ3RIRPWNUE2TE2S7PAJB4HJAWGNCP5JUALPAP3)
- **Owner, and owner of the test agent:** `GCJZRVPVLGQQMCZVSQTIDK6PVHBSMSLZACUTZSANM2GE5NTTX7BJSTA5` (Stellar CLI identity `puls3-527-rehearsal`, on a maintainer's machine)
- **Commit of both builds:** `a444a70b786413bf55dcd83f312989dac44a3e6f`, Rust 1.98.1, Stellar CLI 28.1.0, with the SEP-55 `source_repo` and `revision` meta
- **WASM before:** `a67e7b7aa7032db7150a073df698fcbef549965be5b4cc41a250490b736f96bd`
- **WASM after:** `89a931fe6e8dc1424c38ee96a935b3d4e8a791316a6ad37cd5b1299be8fed7d9`. Same source, built with the extra `--meta rehearsal=upgrade-target`, so only the hash and that meta entry show the change.

## Transactions

| Step                                | Ledger    | Transaction                                                                                                                | Result    |
| ----------------------------------- | --------- | -------------------------------------------------------------------------------------------------------------------------- | --------- |
| Upload the first WASM               | 6,378,546 | [`1f000d40…`](https://stellar.expert/explorer/testnet/tx/1f000d4093a74d5be721d1d8848dfece79afc3fe811f97ab2a1d778af489e783) | `SUCCESS` |
| Deploy                              | 6,378,548 | [`2aaa0f5d…`](https://stellar.expert/explorer/testnet/tx/2aaa0f5d62edc20f7bdc0b604b0eb8e349c832facc3721dc3489f7b1d01c33a6) | `SUCCESS` |
| `register_with_uri`, agent id 0     | 6,378,549 | [`a0f448d3…`](https://stellar.expert/explorer/testnet/tx/a0f448d3869468984a41ad84bdac27c605282d308f4987f6562bef15e639cde1) | `SUCCESS` |
| Upload the second WASM              | 6,378,550 | [`c59772d9…`](https://stellar.expert/explorer/testnet/tx/c59772d9a08c96e40147fb2401307a25e3fffa81530adc21dd754c21a1475e76) | `SUCCESS` |
| Extend its code to ledger 6,914,230 | 6,378,551 | [`9e538b83…`](https://stellar.expert/explorer/testnet/tx/9e538b8332a373ac9b81ab3c6033a38d3d59ba0affbc7a92818bdb51b5e5c62a) | `SUCCESS` |
| `propose_upgrade`                   | 6,378,552 | [`d9e7e0ee…`](https://stellar.expert/explorer/testnet/tx/d9e7e0eec72010b093ac54689f4493042ae447d5a353d3ca460335d7de2358fe) | `SUCCESS` |
| `set_agent_wallet`, a second key    | 6,424,669 | [`3dececbe…`](https://stellar.expert/explorer/testnet/tx/3dececbea8d94d962dd72f4b955b703e99f2f4a98e6a617df0b9073cea2facf4) | `SUCCESS` |
| `execute_upgrade`                   | 6,430,397 | [`070b03c0…`](https://stellar.expert/explorer/testnet/tx/070b03c0cb0c760d8ef7b934a82e23327e4a346934b74cf148a30a9ea1fb5480) | `SUCCESS` |

Right after the proposal, a simulated `execute_upgrade` failed with `Error(Contract, #10)`, `TimelockNotExpired`.

## The agent before and after

| Read                  | Before                                 | After                                  |
| --------------------- | -------------------------------------- | -------------------------------------- |
| `find_owner(0)`       | `GCJZRVPV…BJSTA5`                      | `GCJZRVPV…BJSTA5`                      |
| `get_agent_wallet(0)` | `GDV6E7K5…HBQYJ5`                      | `GDV6E7K5…HBQYJ5`                      |
| `agent_uri(0)`        | `https://puls3.org/rehearsal/527.json` | `https://puls3.org/rehearsal/527.json` |
| `total_agents()`      | 1                                      | 1                                      |
| `get_owner()`         | `GCJZRVPV…BJSTA5`                      | `GCJZRVPV…BJSTA5`                      |

The agent's wallet started as its owner, the default. On 2026-12-24, before the upgrade, it was set to a second throwaway account (public address `GDV6E7K55Q6HNSTCYCU6EGRHIZMOT6PXCEJBNG3KVARSC6NVM5HBQYJ5`), so the read after the upgrade tells the wallet and the owner apart.

The contract itself changed: its WASM hash went from `a67e7b7a…` to `89a931fe…`, the proposed one, its meta now shows `rehearsal: upgrade-target` with the same `source_repo` and `revision`, and `pending_upgrade()` went from the proposal to `null`.

## Commands

The upgrade and the reads after it, run from the machine that holds the identity. The reads can be repeated by anyone, with their own source account:

```bash
ID=CD6U5GRGS2GE5WKCTFJ3RIRPWNUE2TE2S7PAJB4HJAWGNCP5JUALPAP3
FLAGS="--id $ID --network testnet --source-account puls3-527-rehearsal"
stellar contract invoke $FLAGS -- execute_upgrade
stellar contract invoke $FLAGS --send=no -- find_owner --agent_id 0
stellar contract invoke $FLAGS --send=no -- get_agent_wallet --agent_id 0
stellar contract invoke $FLAGS --send=no -- agent_uri --agent_id 0
stellar contract invoke $FLAGS --send=no -- total_agents
stellar contract invoke $FLAGS --send=no -- get_owner
stellar contract invoke $FLAGS --send=no -- pending_upgrade   # null
stellar contract info meta --id $ID --network testnet         # shows rehearsal: upgrade-target
```
