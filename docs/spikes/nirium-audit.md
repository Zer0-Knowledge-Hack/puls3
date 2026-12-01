# Spike: Nirium receipts for a settled escrow job (#246)

## Verdict: go, as an asynchronous step after `complete`

A puls3 receipt for a settled escrow job was anchored on Nirium's testnet
Audit Trail and verified from IPFS **without calling Nirium**. The receipt
says which puls3 agent was paid, for which job, and how much. puls3 signs it.
The verifier recomputes the CID from the bytes the gateway serves, and checks
the record against the `complete` transaction and against the escrow job,
which binds the agent id to the wallet it pays. Twenty more anchors stayed
inside Nirium's published limit, with no rejection.

This is what Stellar alone does not give us. The transaction proves that
money moved from the escrow to an address. The receipt adds, under puls3's
signature, that the address is agent #7 and that the payment settled job 3.
The chain check means a signed receipt cannot lie about the payee, the agent
or the amount.

Go here means a follow-up issue for the hire flow, not code in `main`. What
that issue needs is in [What a real integration needs](#what-a-real-integration-needs).
The spending policy, Reporting and the auditor agent were not tried.

The code is in [`spikes/nirium-audit-dart/`](../../spikes/nirium-audit-dart/).
It is a standalone package and does not touch `puls3_server`, the contracts or
the app.

## What was anchored

The settled job is job 3 on the testnet escrow, from
[`docs/submission/serverpod.md`](../submission/serverpod.md):

| Field | Value |
|---|---|
| `complete` transaction | [`ee6dfb52…8e50c4`](https://stellar.expert/explorer/testnet/tx/ee6dfb528145c0e8d8e2d4420d47598d94c3d6698f2a60125d032e909a8e50c4), ledger 5023908 |
| Escrow | `CBRD7A7MXINM7LREKCL3RMKRQ5UMLGKNHAEYY4JT7MVBBB7R5QV4TPE2` |
| Paid | 0.5 USDC to `GAFUYV5G…MIFKY`, the wallet of agent #7 (`agt-001`, Ledger Scout) |

The record is built from Horizon's answer for that transaction, not typed by
hand. It holds only data that is already public on the ledger: network,
escrow, job id, transaction, ledger, close time, asset, the escrow's transfers,
and the agent's registry id and wallet. It holds no prompt, result, secret or
data about the person who hired. A test pins the field list.

```json
{"agent":{"registry_id":"7","wallet":"GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY"},
 "asset":"USDC:GBBD47IF6LWK7P7MDEVSCWR7DPUWV3NY3DTQEVFL4NAT4AQH3ZLLFLA5",
 "closed_at":"2026-10-04T19:45:27Z",
 "escrow_contract":"CBRD7A7MXINM7LREKCL3RMKRQ5UMLGKNHAEYY4JT7MVBBB7R5QV4TPE2",
 "job_id":"3","ledger":"5023908","network":"stellar:testnet",
 "schema":"puls3.escrow.settlement.v1",
 "settle_tx":"ee6dfb528145c0e8d8e2d4420d47598d94c3d6698f2a60125d032e909a8e50c4",
 "transfers":[{"amount":"0.5000000","to":"GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY"}]}
```

The attesting key for the spike is
`GCOHAMUMAKDNXGVGIK2P7MUDBC4BHVINPJ7QXE2Z436BBMBV2RMIGWS4`. It is a throwaway
key generated for this run. Its secret was never committed.

## Evidence (Stellar Testnet, Nirium testnet node, 2026-11-07)

| Mode | CID | Anchor | Verified from IPFS |
|---|---|---|---|
| Full record | [`QmSSRjPw…a8TuB`](https://nirium.myfilebase.com/ipfs/QmSSRjPwEzpmr9xbEhgAc6xR1Y4rtjJyjckTELR1ra8TuB) | 1.9 s | yes |
| Hash only | [`QmUrMP68…JGkNWf`](https://nirium.myfilebase.com/ipfs/QmUrMP68deCRbwyt4EVgkjL2ENWMSgvRQzVFkjSTJGkNWf) | 3.3 s | yes, with the local record ([`evidence/job3-hash-anchor.json`](../../spikes/nirium-audit-dart/evidence/job3-hash-anchor.json)) |

Nirium computed the same `content_sha256` as puls3,
`16db1a9a…b9a7eaa`, and stored the record in the key order we sent. It echoed
the attesting key as `attestedBy`.

The verifier refused the same receipt when given another key as puls3's, and
refused the hash-only receipt when the record was missing.

### Twenty anchors inside the limit

Twenty hash-only anchors, one every 3.5 s, which is about 17 a minute against
Nirium's 20 a minute per IP. All the CIDs are in
[`evidence/measure-hash-20.json`](../../spikes/nirium-audit-dart/evidence/measure-hash-20.json).

| | p50 | p95 | max |
|---|---|---|---|
| Anchor (`POST /api/audit/log`) | 1.6 s | 1.8 s | 1.8 s |
| Verify (IPFS, signature, Horizon), 5 to 15 minutes after anchoring | 0.4 s | 0.8 s | 1.6 s |
| Verify again with the CID and the escrow job (Soroban RPC), 2026-11-08 | 2.5 s | 3.5 s | 4.0 s |

- **20 of 20 anchored**, with no 429 and no other error.
- **20 of 20 verified again** after findings 4 and 5 were closed, with the
  CID recomputed and the escrow job read. The two job 3 receipts also
  verified again. The extra time is the Soroban RPC read.
- **0 of 20 could be read from IPFS right after anchoring.** Nirium's Filebase
  gateway timed out after 20 s for each one. **5 to 15 minutes later, 20 of 20
  verified.** A CID is usable for verification only after it propagates. A real
  integration verifies later, never inside the hire request.
- `ipfs.io` and `dweb.link` failed with a TLS handshake error from the test
  machine. `curl` failed in the same way, so the cause is this Windows machine,
  not the gateways. Only Filebase was measured.

### What the limit means for puls3

One anchor per settled hire, from one server IP, allows 20 settled hires a
minute, about 28,800 a day. That is far above testnet traffic. A burst above
the limit should queue and retry on 429, which means anchoring runs outside
the `complete` request. Verification never calls Nirium, so it does not use
the limit.

## What the spike found

1. **Dart works without the npm SDK.** `POST /api/audit/log` is plain JSON.
   An ed25519 signature from `stellar_dart` verifies against Nirium's own
   fixtures, and Nirium accepts ours.
2. **Nirium's verifier accepts an unsigned document.** Its
   `verifyAuditDocument` returns `ok` when `agent` is missing (signature
   status `absent`). A puls3 receipt must be verified with the attestation
   required and the key pinned to puls3's. This verifier does both, and a test
   covers the unsigned case.
3. **A valid signature is not enough on its own.** Whoever holds the attesting
   key can sign a false record. The verifier therefore also compares the
   record with the `complete` transaction: escrow, job, ledger, close time,
   asset and transfers. It also refuses a receipt whose agent wallet was not
   paid (tested).
4. **The CID can be recomputed, so the gateway need not be trusted.**
   Nirium's verifier does not recompute it. Nirium adds each document as one
   dag-pb UnixFS block with a CIDv0 (`Qm…`), and the CID of the bytes the
   gateway serves is the sha-256 of that block. The verifier recomputes it
   and skips a gateway whose bytes do not match. Both live CIDs recompute
   exactly, and tests use the served bytes. This covers documents of one
   block (up to 256 KiB, a receipt is about 1 KiB). A `bafy…` CID or a larger
   document is refused, not trusted.
5. **The agent is checked against the escrow job, not the current registry.**
   `create_job` accepts a job only when its `provider` is the identity
   registry's wallet for its `agent_id` (`verify_provider`), and the job
   keeps both. The verifier reads the job with Soroban RPC
   (`getLedgerEntries`, no transaction, no signer) and requires the same
   agent id, the same wallet, and the `Completed` state. Reading the
   registry's `get_agent_wallet` today would be wrong for old receipts: a
   wallet rebound later (#209) would fail every earlier receipt of that
   agent. This is item 2 of the letter of intent, answered with data the
   chain already keeps. Limit: a job entry archived after its TTL cannot be
   read until it is restored, so verification of an old receipt can fail
   for that reason.
6. **Full record or hash only.** Every field of this record is already public
   on the chain, so anchoring the full record costs no privacy and lets anyone
   verify with only the CID. Hash only keeps the record off IPFS, but then
   puls3 must serve the record for anyone to verify it. Recommendation: full
   record, as long as the record holds public chain data only.
7. **Testnet resets.** After a testnet reset Horizon forgets the transaction,
   so a testnet receipt can no longer be matched to the chain. Mainnet does
   not have this problem.

## What a real integration needs

These items are for a follow-up issue, not this spike.

- An attesting key for puls3, kept like the other server secrets
  (`docs/infra/secrets.md`), with its public key published somewhere a
  verifier can find it, for example in an ADR.
- After `complete` is confirmed: build the record from the confirmed
  transaction, and anchor it from a queue that retries on 429 and never blocks
  the hire.
- Store the CID with the hire, and show it on hire detail once it verifies.
- Read the escrow job with the receipt, and decide how long job entries stay
  live (finding 5).
- Fees: free during the beta. After the beta, a per-request fee over x402 is
  to be agreed with Nirium beforehand (letter of intent).

## Sandbox run (#296, 2026-11-17)

This section lives on the branch `sandbox/nirium` only. It is the evidence for
the go / no-go on #274, and nothing here is in `puls3_server`.

**What was added to the spike**

- A receipt queue (`lib/src/queue.dart`). A hire only queues its `complete`
  transaction. A pass anchors it, and retries a 429, a 5xx and a network error
  with a pause that doubles from 30 seconds to one hour. A later pass verifies
  it from IPFS and the chain. The state is one file that survives a restart
  and never holds the attesting key.
- A local Nirium node (`lib/src/local_node.dart`) and `bin/sandbox.dart`,
  which runs the queue against it. No request goes to Nirium, so a run
  publishes nothing.

**What ran**

`dart run bin/sandbox.dart` with job 3's `complete`
(`ee6dfb52…50c4`), read from Horizon and Soroban RPC on testnet, and a key
made for the run:

| Scenario | Passes | Requests to the local node | Ended |
|---|---|---|---|
| `happy` | 2 | 2 | verified |
| `rateLimit` (429 twice) | 4 | 4 | verified |
| `outage` (503 once) | 3 | 3 | verified |
| `slowIpfs` (404 twice) | 4 | 4 | verified |
| `restart` | 2 | 2 | verified |
| `otherBytes` | 13 | 13 | failed |
| `otherKey` | 2 | 2 | failed |

All seven ended as expected. `dart test` has 87 tests and makes no call
outside `localhost`.

**What it showed**

1. The queue keeps the hire out of it: `enqueue` writes one row and calls
   nothing, and every Nirium or chain failure ends up in the receipt's own
   state, never in the hire.
2. A receipt is `verified` only after the document was read back, its CID
   recomputed, puls3's signature checked, and the record matched against the
   `complete` transaction and the escrow job. A wrong document never gets
   there.
3. From the reader's side, a document that has not reached the gateway and a
   gateway that serves other bytes look the same until the tries run out.
   With the default pauses that is about five hours before `otherBytes`
   fails. It is safe, since it is never shown as verified, but slow to
   report. A real integration should read from more than one gateway, as the
   spike's `IpfsReader` already can.
4. Job 3's escrow entry was still live on Soroban RPC on 2026-11-17, 44 days
   after its `complete`. Once it archives (about 60 days), this same run fails
   at the job read until the entry is restored. That is the open decision
   below, now with a date on it.
5. TIA anchors on the same Audit Trail and chose to anchor **only the hash**
   of each paid answer (`Edgadafi/remesa-liquidez`). Our record holds only
   public chain data, so the full record is still an option for us; `--mode
   hash` shows the other one working.

**Open for the decision**

- Full record or hash only.
- How long escrow job entries stay live, or who restores them (same question
  as #273).
- Fees after Nirium's beta.
- The attesting key: who creates it, where it is kept, and where its public
  key is published.
- If it is a go: the queue moves into `puls3_server` with a database table in
  place of the file, and a timer in place of the sandbox's clock.

## Escrow v0.2.0 (2026-12-01)

The run above used a `complete` on the escrow 0.1.0. The escrow moved to 0.2.0
for subcontracting (ADR-0011, #334). Its `Job` gained fields (`reserve`,
`reserve_funded`, `open_children`, `parent_job_id`, `depth`), and a `complete`
can now pay out more than the agent and the fee. The spike was not changed for
this. I ran the same seven scenarios, unchanged, on the two `complete`
transactions of the #334 testnet verification
([`docs/verification/334-agent-subcontracting.md`](../verification/334-agent-subcontracting.md),
escrow `CD4CKHGK…GLJM`):

| `complete` | What it paid | Scenarios |
|---|---|---|
| `f67a56f4…cfef2`, child job (agent A hired agent B) | 0.1 to B | 7 of 7 as expected |
| `e8418d79…0f92`, parent job 2 | 0.1 to agent A (registry id 40), **0.1 of unspent reserve back to the consumer** | 7 of 7 as expected |

- **The reader and the verifier work on 0.2.0 as they are.** `escrow_job.dart`
  reads `agent_id`, `provider` and `state` by name, so the new fields do not
  matter. `JobState::Completed` is still 3, and `complete(caller, job_id,
  reason)` has the same arguments.
- **A receipt for a child job works.** The record names agent B and the
  child's transfer, and the child job binds B the same way a consumer's job
  binds its agent.
- **The record lists a reserve refund as one more transfer, without saying what
  it is.** The parent's record has two transfers of 0.1, one to the agent and one
  to the consumer. Both are correct, and the verifier matches them against the
  chain. But a reader of the record cannot tell the agent's pay from the refund
  without reading the escrow job. The comment in `settlement.dart` ("the agent,
  then any fee") is no longer the whole story. If #274 is a go, the record
  should label each transfer (`agent`, `fee`, `reserve_refund`) from the job's
  `provider`, `client` and the treasury, and the schema should move to `v2`.
- **No secret** is in the queue files (`out/sandbox-v020-*`).

**The archive question has a proposal now.** ADR-0013 (Proposed, #336) keeps
rated jobs alive on chain with a TTL keeper. Until the keeper exists, the manual
`extend_ttl` it describes was run on 2026-11-30 for jobs 2 and 3 of the old
escrow (#453), so job 3, the one above, stays readable until ledger 7 044 894.
Whatever #336 decides for ratings also decides how long a Nirium receipt can be
verified.

## Not tried

- The spending policy: experimental in `nirium` 0.16.0, with an open gap where
  code next to the signer can sign around the hook.
- Reporting, the auditor agent, mainnet, and any payment to Nirium.
- Any key or custody given to Nirium. Nirium read only public data.

## Run it

See [`spikes/nirium-audit-dart/README.md`](../../spikes/nirium-audit-dart/README.md).
