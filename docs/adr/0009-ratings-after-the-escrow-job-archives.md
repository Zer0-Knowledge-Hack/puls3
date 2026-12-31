# ADR-0009: A rating keeps counting after its escrow job archives

- **Status:** Accepted (2026-12-13), on the approval of #507. It was implemented while marked Proposed.
- **Implementation:** Complete (checked 2026-12-30). `terminal_job_fact` is read only for archived entries (`puls3_server/lib/src/ledger/soroban_reputation_registry.dart`), covered by unit and integration tests.
- **Date:** 2026-11-17
- **Issue:** #273 (follow-up of #201 and #239)
- **Related:** [ADR-0008](0008-reputation-formula-off-chain.md) · [ADR-0002](0002-agent-registry-on-soroban.md) (Reputation Registry, #201 amendment) · [ADR-0005 D5](0005-align-agent-commerce-with-erc-8183-and-erc-8004.md)

## Context

Since #239 a rating counts only when the configured escrow's `get_job` says its job is `Completed` for the same client and agent. A `Job` is a persistent entry that archives after `TTL_BUMP` (about 60 days) unless someone calls `extend_ttl(job_id)`. Once it archives, `get_job` through a simulation answers `restorePreamble` (see the dated notes below), the reader marks the rating `jobUnreadable`, and the agent's score decays back to the prior. #239 keeps final job states in memory, so a completed job keeps counting while the process runs and stops counting after a restart.

> **Note (2026-12-10):** when checked again, a simulation of `get_job` on an archived job did not answer `restorePreamble`. On the testnet escrow `CBRD7A7M…TPE2`, `getLedgerEntries` showed jobs 1 and 4 to 11 as archived (ledger 6 176 863), and the server's `ContractEscrowJobReader` read all nine through `https://soroban-testnet.stellar.org`. The raw simulation of job 1 returned its result and listed the entry for [automatic restoration](https://developers.stellar.org/docs/learn/fundamentals/contract-development/storage/state-archival#contract-data-automatic-restoration). Nothing was signed or submitted, and the jobs stayed archived. In this case the reader does not reach the `terminal_job_fact` fallback, and anyone can still read the job by simulation. Not covered: none of those jobs is `Completed` (the only final one, job 6, is `Expired`), only one RPC provider was used, and an archived escrow instance or code was not tested.

> **Note (2026-12-22, #518, [#522](https://github.com/Zer0-Knowledge-Hack/puls3/issues/522)):** the team reviewed the 2026-12-10 finding and kept option (a), the `terminal_job_fact` table, as the fallback (C1(a)). Reading an archived job by simulation is provider behavior that no contract or protocol guarantees, so the table stays as the safety net. The finding was also reproduced on a second RPC provider (`soroban-rpc.testnet.stellar.gateway.fm`) on 2026-12-11; no archived job tested was `Completed` (job 6 is `Expired`). The decision text below is unchanged.

> **Note (2026-12-24, [#336](https://github.com/Zer0-Knowledge-Hack/puls3/issues/336)):** the server table stays, with the audit limit stated under the trade-offs below, and no on-chain path is adopted. The restore cost was measured by simulation only, on testnet on 2026-12-24: `simulateTransaction` of `get_job` for the archived jobs 1 and 4 of escrow `CBRD7A7MXINM7LREKCL3RMKRQ5UMLGKNHAEYY4JT7MVBBB7R5QV4TPE2` marked the entry to restore, with a resource fee of 87,270 and 79,891 stroops (about 0.008 XLM, invocation included). No transaction was sent. A restored entry starts at the network's minimum persistent TTL, 120,960 ledgers on testnet that day (about 7 days), and archives again unless it is extended. The duration on mainnet differs: the [state archival documentation](https://developers.stellar.org/docs/learn/fundamentals/contract-development/storage/state-archival) gives a minimum persistent TTL of 2,073,600 ledgers (about 120 days) there on 2026-11-02, and states that neither the restore nor the invocation extends it.

Facts checked for this decision:

- Archived is not deleted. Since Protocol 23 an archived entry in a transaction's restore list is restored by the same signed `InvokeHostFunction` transaction ([state archival](https://developers.stellar.org/docs/learn/fundamentals/contract-development/storage/state-archival#contract-data-automatic-restoration)). A simulation never restores anything, and puls3's server never signs.
- `extend_ttl(job_id)` already exists on the escrow and is permissionless (`contracts/contracts/escrow/src/lib.rs`). Keeping a job alive does not need a contract change, so it does not need a new audit; it needs someone to call it before the TTL runs out, for as long as ratings should count.
- On the testnet escrow there is no archived job yet (29 jobs, all readable on 2026-11-17), so the cost of a restore is not measured. This ADR does not assume one.

## Decision

**Option (a), as a fallback that is subordinate to the chain.** The server keeps the facts of every job it reads in a final state (`Completed`, `Rejected`, `Expired`) in `terminal_job_fact`: escrow, job id, client, agent id, final state and when it was read.

1. `get_job` is always read first. A readable job is the chain's answer, and a stored fact never overrules it.
2. A stored fact is used only when `get_job` reports the entry archived. A job with no stored fact stays `jobUnreadable`, as before: archived entries still drop only their own record, never an agent's whole reputation.
3. A final state never changes, so the first fact stored for a job is kept (unique on escrow and job id).
4. If the store cannot be read for an archived job, the whole read fails. It is never reported as "no rating". If it cannot be written, the job that the chain just answered still counts, and the write is tried again on the next read.
5. No contract change, no signing server, no restore.

## What this costs, honestly

ADR-0008 says a rating is trustworthy because anyone can recompute it from the chain. For an archived job, a third party who does not restore the entry sees `jobUnreadable`, while puls3 serves the rating from its own table. The two can differ until the job is restored. The table holds only facts the server itself read from the escrow, so an auditor can check each row against the chain by restoring the entry, but a table that is lost or edited changes the served score without a trace on chain.

## Not decided here

- **Restoring archived jobs from the server** (a funded server account paying a restore) and **a keeper that calls `extend_ttl`** would keep the whole rating on chain. Both need a decision on who signs and pays, and a measured cost. They are tracked apart from #273.
- Archived escrow instance or code, and escrow rotation, are the other items of #273 and have their own changes.

## Escrow rotation (#273, item 3)

A rating names its job as `puls3:job:v1:<escrow>:<job id>`, so a job is its escrow and its id: the same id on two escrows is two jobs.

1. **The reader trusts a list.** `PULS3_STELLAR_ESCROW` is the escrow new hires use. `PULS3_STELLAR_PREVIOUS_ESCROWS` (comma-separated) lists the ones it replaced. A reference to any escrow outside the two is still `otherEscrow`, and each job is read from the escrow its reference names. `FeedbackProvenance` holds `escrows` and keys its jobs by reference; the verification script reads the same list as the server.
2. **The hire stores its escrow.** `hire.escrow` is set when the `create_job` is confirmed, to the escrow the tracker reads the event from, and `give_feedback` names that escrow in the reference and the commitment. The column is nullable and added without a backfill.
3. **A hire without an escrow means the configured one.** That covers hires created before the column and hires without a job.
4. **Old hires are not backfilled: the rotation resets the database (#307, decided 2026-11-30).** The only environment with hires that predate the column is production on testnet, and the 0.2.0 rotation resets its database (#421): everything on it was team testing, with no real user and no real money. After the reset no hire predates the column, so item 3 never points an old hire at the wrong escrow, and no backfill is needed. The alternative, a chain-checked backfill tool (#384), was closed unmerged. Mainnet starts fresh, with its own database, so it has no such hires either.

   **The reset and the rotation go together.** Rotating the escrow in an environment that keeps hires from before the column would build their rating references against the new escrow, which has no such jobs. Such an environment needs this decision reopened before it rotates.

Not covered: hires that are still in flight when the escrow is rotated (prepared, funded or settled through the new escrow). The relay and the deadline runner use the configured escrow for every call, so this change keeps their ratings checkable, not their settlement.
