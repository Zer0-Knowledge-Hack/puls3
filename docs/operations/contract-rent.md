# Contract rent: renewing the testnet contracts

A Soroban contract pays rent to stay on the ledger, for its instance and, separately, for its code. The puls3 contracts renew both when fewer than 518,400 ledgers (about 30 days) are left, inside a normal call. Whoever makes that call pays: a rating that costs 0.14 XLM cost 16.37 XLM on 2026-12-30, above the fee cap of the SDK and of the web app (#622).

[`contract-rent.yml`](../../.github/workflows/contract-rent.yml) runs [`renew-contract-ttl.sh`](../../scripts/renew-contract-ttl.sh) every day, so a team account pays instead. It covers the Identity Registry, the Reputation Registry and the escrow of [`testnet.json`](../../contracts/deployments/testnet.json). It does not renew jobs, agents or ratings.

| Rule              | Value                        | Reason                                                                                                           |
| ----------------- | ---------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| Renews below      | 691,200 ledgers (~40 days)   | 10 days before a user would pay, so a failure can be fixed in time                                               |
| Renews to         | 1,036,800 ledgers (~60 days) | The same as the contracts                                                                                        |
| Limit per renewal | 30 XLM                       | Checked on the simulated fee, before signing                                                                     |
| Minimum balance   | 100 XLM                      | The run fails below it                                                                                           |
| Network           | Testnet only                 | Mainnet needs its own measurements and account ([ADR-0017](../adr/0017-sdk-public-network-and-network-guard.md)) |

Expected cost: roughly 37 XLM a month for the three contracts, simulated on 2026-12-29.

## Set it up

A repository admin does this once. The account must be new, hold only testnet XLM and have **no role in any contract**: if its key leaks, only that balance is lost.

1. Create and fund the account:

   ```bash
   stellar keys generate puls3-contract-rent --fund --network testnet
   stellar keys address puls3-contract-rent
   ```

2. In the repository settings, create the environment `contract-rent` and allow deployments from `main` only. Do this before the workflow first runs, because GitHub creates a missing environment without protection.
3. In that environment, add the variable `CONTRACT_RENT_ACCOUNT` (the `G…` address) and the secret `CONTRACT_RENT_SECRET` (the key). Never paste the key anywhere else.
4. Run the workflow by hand from `main`. A run by hand always renews the instance of the Identity Registry, even when it is not due (about 0.004 XLM). Check that the run is green and that its log says `renewed` below `identity_registry instance`: that proves the key works. Do the same after changing the key.

Until step 3 is done the workflow only checks. It fails when a renewal is due.

## When it fails

GitHub notifies the last person who edited the schedule. The log says which contract failed and why.

| Message                         | What to do                                                                                                      |
| ------------------------------- | --------------------------------------------------------------------------------------------------------------- |
| `no --account was given`        | Finish the setup above                                                                                          |
| `low on XLM`                    | Fund the account again. The renewals of that run were still done                                                |
| `above the limit`               | Read the simulated fee. Raise `MAX_FEE` in the script, in a pull request, only if the price of rent really rose |
| `could not read`, `not renewed` | Run the workflow again. If it repeats, check the status of the testnet RPC                                      |

GitHub disables the schedule of a public repository after 60 days without activity. Enable it again in the Actions tab.

To check by hand, without a key:

```bash
./scripts/renew-contract-ttl.sh
```
