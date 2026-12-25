# Rotating the escrow: from 0.1.0 to 0.3.0

Escrow 0.2.0 (#358) adds fields to `Job`, so a job stored by 0.1.0 does not
decode under 0.2.0 or later (#376). 0.3.0 (#551) also fixes the approval
window at funding. This page is how the testnet deployment moves to
0.3.0 without stranding any job, and what is on the current escrow today.

## The path: a fresh contract id, and the old escrow drains in place

**The escrow has no upgrade function.** Its WASM cannot be replaced, so 0.3.0
is always a new contract with a new id. Teaching 0.3.0 to decode a 0.1.0 job
would not help either: the two contracts never share storage.

So the path is:

1. Deploy 0.3.0 as a new contract.
2. Point the server at it.
3. Leave the old escrow running its own code for its own jobs.

Nothing on the old contract changes. Each of its jobs keeps the transitions
it has today:

| State                                      | Funds held          | How it ends on the old escrow                                           |
| ------------------------------------------ | ------------------- | ----------------------------------------------------------------------- |
| `open`                                     | none (never funded) | nothing to do. The client can still cancel it (`reject` from `open`)    |
| `funded`, past `expired_at`                | the budget          | `claim_refund(job_id)`. Anyone can call it, and it pays only the client |
| `submitted`, past `approval_deadline`      | the budget          | `release(job_id)`. Anyone can call it, and it pays the provider         |
| final (`completed`, `rejected`, `expired`) | none                | nothing. Keep it readable for ratings (ADR-0009)                        |

Ratings keep counting: the server lists the old escrow in
`PULS3_STELLAR_PREVIOUS_ESCROWS`, and each rating reference names its own
escrow (ADR-0009, "Escrow rotation").

## What is on the testnet escrow (read on 2026-12-25)

`CBRD7A7MXINM7LREKCL3RMKRQ5UMLGKNHAEYY4JT7MVBBB7R5QV4TPE2` has
`job_count` 51. All of them were read with `get_job`, and every one is
readable. **14 are not final, and all but job 51 are past `expired_at`**:

| Job                       | State       | Budget (USDC)          | Ends with                                           |
| ------------------------- | ----------- | ---------------------- | --------------------------------------------------- |
| 1                         | `submitted` | 0.50                   | `release` (pays the provider)                       |
| 4, 5, 7, 8, 9, 10, 12, 21 | `funded`    | 0.10 each, 0.80 in all | `claim_refund` (pays each client)                   |
| 51                        | `submitted` | 0.10                   | its client, or `release` after 2026-12-26 04:07 UTC |
| 11, 13, 24, 39            | `open`      | never funded           | nothing                                             |

**Held by the old escrow: 1.40 testnet USDC** (0.50 + 0.80 + 0.10). The other
37 jobs are final. Do not switch while a hire like job 51 is open.

To read it again, for each id from 1 to `job_count` (with
`$ESCROW` and `$SRC` from [on-chain verification](../verification/onchain.md)):

```bash
stellar contract invoke --id $ESCROW --network testnet --source-account $SRC --send=no -- job_count
stellar contract invoke --id $ESCROW --network testnet --source-account $SRC --send=no -- get_job --job_id <id>
```

## The rotation, step by step

Run it on testnet first. Each step is done by a maintainer: the deploy and
the drain calls need a funded Stellar identity to pay fees. No step needs the
escrow admin to touch a job.

1. **Reset the production database with the rotation** (#421). Old hires are
   not backfilled with their escrow ([ADR-0009](../adr/0009-ratings-after-the-escrow-job-archives.md),
   escrow rotation item 4, #307): a hire with no escrow means the configured
   one, so an old hire left in the database would point to the new escrow
   after step 4. The reset removes them. Do not rotate an environment that
   keeps its old hires: reopen #307 first.
2. **Deploy 0.3.0.** Done on testnet on 2026-12-24:
   `CCFZ6NLPBVZ3NVJLN2S5UFCU6Z5WUR6DUAUGGKEFUL6VUNQ5QGA553ZO`
   ([record](../verification/528-multisig-accounts.md#escrow-030)). To deploy
   again, run `scripts/deploy-escrow-testnet.sh --redeploy` from the
   identity that will be the admin. It builds, deploys, sets the maximum per
   job (100 USDC), allow-lists USDC and records the new contract in `contracts/deployments/testnet.json`. Then
   check:
   - `version()` returns `0.3.0` (`CONTRACT_VERSION` in
     `contracts/contracts/escrow/src/lib.rs`), so the two contracts can be told
     apart on chain: the old escrow returns `0.1.0`;
   - `identity_registry()` returns the registry in `testnet.json`;
   - `max_job_amount(<USDC SAC>)` returns `1000000000`: without a maximum, no
     job can be funded;
   - the new `escrow` entry in `testnet.json` has `crate_version` `0.3.0` and a
     `git_commit`. Tag that commit and push the tag, as the script prints
     ([build provenance](../../contracts/README.md#build-provenance)):

     ```bash
     git tag -a contracts/escrow-v0.3.0-testnet <git_commit> \
       -m "escrow 0.3.0 on testnet: contract <contract_id>, wasm sha256 <wasm_hash_sha256>"
     git push origin contracts/escrow-v0.3.0-testnet
     ```
3. **Hand over the admin** if the deploy identity is not the long-term admin:
   `set_admin`, then `accept_admin` (the D-1 hand-over in #382).
4. **Point the server at it.** Set `PULS3_STELLAR_ESCROW=<new escrow>` and
   `PULS3_STELLAR_PREVIOUS_ESCROWS=<old escrow>`, then deploy the server.
   Set `PULS3_PLATFORM_FEE_BPS` to at least the `fee_bps` of the new escrow
   (300 on testnet): with a lower value every `fund` fails with
   `FeeExceedsMax`. The web app takes the escrow from
   `testnetEscrowContractAddress` in its code, so it moves with the merge to
   `main` that changes it, not with a variable. Do both at the same time. New
   hires use the new escrow, and ratings of old jobs still count while their
   jobs are live on the old escrow (step 6).
5. **Drain the old escrow.** Do this before or after step 4, in any order:
   - `claim_refund(job_id)` for each `funded` job past `expired_at`;
   - `release(job_id)` for each `submitted` job past `approval_deadline`.

   Each call is permissionless and pays only the job's client (refund) or
   provider (release). Read the list again just before, because a client may
   have done it already.

6. **Keep rated jobs readable.** A `completed` job on the old escrow that backs
   a rating needs `extend_ttl(job_id)` before it archives. ADR-0009 lets the
   server fall back to its stored fact, but the reset in step 1 removes that
   fact, so after the rotation `extend_ttl` is the only way to keep the rating
   checkable. Check the archive dates first. Jobs 2 and 3 were extended on
   2026-11-30 and stay live until about 2027-01-29 (#336).
7. **Update the evidence.** Update the README's on-chain evidence, and the
   SOW evidence page once it lands (#383), to name both escrows: the old one
   for the recorded hires, the new one for hires after the rotation.

## Not covered

- **Hires in flight during the switch.** The server's relay and deadline
  runner call only the configured escrow (ADR-0009, "Not covered"). So switch
  when no hire is between `create_job` and its settlement on the old escrow.
  A job left funded there still ends through step 5, outside the app.
- **Mainnet**, which has no deployment yet.
