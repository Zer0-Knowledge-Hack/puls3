# Escrow invariants and permission matrix

What must always hold in [`contracts/contracts/escrow`](../../contracts/contracts/escrow/src/lib.rs),
and who may call each function. It describes the current code. Related decisions:
[ADR-0005](../adr/0005-align-agent-commerce-with-erc-8183-and-erc-8004.md) and
[ADR-0011](../adr/0011-budget-bearing-escrow-and-agent-subcontracting.md).

The ids are `E1`, `E2`, …; `I1`, `I2`, … belong to the
[domain model](../domain/model.md#invariants).

Every invariant below is checked by the example tests named next to it and by the
[property tests](#property-tests). There are no fuzz targets.

## Funds

| Id  | Invariant                                                                                                                                                                                                         | Example tests                                                                                                             |
| --- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------- |
| E1  | **Conservation.** Per token, the contract balance covers `budget + reserve` of every `Funded` and `Submitted` job plus every claimable balance. It is equal unless someone sends tokens to the contract directly. | `a_full_tree_conserves_funds_and_keeps_the_reserve_invariants`, `refund_paths_conserve_funds`                             |
| E2  | **The budget settles once.** A funded job's `budget` goes either to the provider and treasury (`Completed`) or back to where it came from (`Rejected`, `Expired`), never both.                                    | `reject_is_final_for_terminal_jobs`, `claim_refund_refuses_open_jobs_and_double_refunds`                                  |
| E3  | **The reserve is never lost or kept.** A terminal job holds no reserve. What was not spent on completed children returns up the tree or to the root client.                                                       | `parent_complete_pays_a_and_refunds_the_unspent_reserve`, `a_grandchild_return_skips_a_closed_intermediate_parent`        |
| E4  | **The client pays once.** The client never pays more than `budget + reserve_funded`, pulled in one transfer at funding.                                                                                           | `fund_with_reserve_pulls_budget_plus_reserve_in_one_call`                                                                 |
| E5  | **Exact fee.** `fee = floor(budget * fee_bps / 10_000)` and `payout + fee == budget`. No fee on refunds or on the reserve. `fee_bps <= 1_000`.                                                                    | `fee_equals_floor_of_budget_times_bps_over_10_000`, `payout_plus_fee_always_equals_the_budget`                            |
| E6  | **A payout never blocks settlement.** A failed transfer to the provider or treasury becomes a claimable balance; `withdraw` pays it once, to its owner only.                                                      | `provider_and_treasury_payouts_are_independent`, `withdraw_twice_is_refused`, `nobody_can_withdraw_for_another_recipient` |

E6 does not cover root refunds: `reject` and `claim_refund` on a root job
transfer directly, so they revert while the client cannot receive the token.

## States

| Id  | Invariant                                                                                                                                                                | Example tests                                                                                             |
| --- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------- |
| E7  | **Terminal is final.** No function changes the state of a `Completed`, `Rejected` or `Expired` job. A closed parent's `open_children` still decreases as children close. | `rejected_is_final_for_every_function`, `reject_is_final_for_terminal_jobs`                               |
| E8  | **Approval precedes expiry.** A `Submitted` job has `approval_deadline < expired_at` and is never refundable through `claim_refund`.                                     | `submit_must_leave_room_for_the_approval_window`, `the_client_cannot_reclaim_a_submitted_job_past_expiry` |

## Subcontracting

| Id  | Invariant                                                                                                                                             | Example tests                                               |
| --- | ----------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------- |
| E9  | **Children spend the reserve.** `budget + reserve` of a new child never exceeds its parent's remaining `reserve`. The parent's `budget` is not spent. | `a_child_cannot_exceed_the_remaining_reserve`               |
| E10 | **Children expire first.** At creation, `child.expired_at + parent window + CHILD_EXPIRY_MARGIN <= parent.expired_at`.                                | `a_child_must_expire_before_its_parent_with_room_to_resume` |
| E11 | **Bounded tree.** Depth is at most 2, and a depth-2 job has no reserve.                                                                               | `depth_is_limited_to_two`                                   |
| E12 | **No cycles.** Neither a provider nor an `agent_id` repeats along an ancestor chain.                                                                  | `no_agent_appears_twice_in_an_ancestor_chain`               |
| E13 | **No delivery with open children.** A job cannot be submitted while `open_children > 0`, so a `Completed` job has none.                               | `the_parent_cannot_submit_while_a_child_is_open`            |
| E14 | **The accepted fee binds the tree.** A child's `fee_bps` is at most its parent's.                                                                     | `a_child_fee_cannot_exceed_the_parent_snapshot`             |

## Administration

| Id  | Invariant                                                                                                                                                                                            | Example tests                                                                                                                                                                                                                                                |
| --- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| E15 | **The admin cannot move job funds.** No admin function transfers tokens, and the escrow has no upgrade function.                                                                                     | `contract_exports_exactly_the_specified_functions`, `every_setter_rejects_a_non_admin`                                                                                                                                                                       |
| E16 | **Terms are fixed at funding.** `fee_bps`, the treasury and the `approval_window` are snapshotted at `fund`. A child takes the values in force when it is created, its fee within E14.               | `a_later_fee_change_keeps_earlier_snapshots`, `set_treasury_does_not_redirect_a_funded_job`, `a_window_change_keeps_each_job_on_the_window_it_was_funded_with`                                                                                               |
| E17 | **A window change never moves a job's terms.** It changes neither an existing `approval_deadline` or `expired_at`, nor the window a funded job will submit with.                                     | `a_window_raised_after_funding_does_not_block_submit`, `a_window_lowered_after_funding_does_not_shorten_the_approval`, `lowering_max_expiry_affects_only_new_jobs`                                                                                           |
| E18 | **Settlement does not depend on mutable config.** Removing a token from the allow-list or changing the identity registry does not block existing jobs.                                               | `funded_jobs_settle_after_the_token_is_removed_from_the_allow_list`, `in_flight_jobs_settle_with_no_registry_call`                                                                                                                                           |
| E19 | **Bounded job.** At funding, `budget + reserve` is at most the token's `max_job_amount`; without a maximum the token cannot be funded. A later change does not affect funded jobs or their children. | `fund_accepts_the_maximum_and_refuses_one_unit_more`, `the_maximum_counts_budget_plus_reserve`, `an_allowed_token_without_a_maximum_cannot_be_funded`, `lowering_the_maximum_does_not_affect_funded_jobs`, `lowering_the_maximum_does_not_block_a_child_job` |

## Permission matrix

The caller must sign every call below unless it says "anyone".

| Function                                                                 | Who                            | Required state                                      |
| ------------------------------------------------------------------------ | ------------------------------ | --------------------------------------------------- |
| `create_job`                                                             | The future client              | -                                                   |
| `fund`, `fund_with_reserve`                                              | Client                         | `Open`, not expired                                 |
| `create_child_job`                                                       | Parent's provider              | Parent `Funded`, not expired                        |
| `submit`                                                                 | Provider                       | `Funded`, not expired, no open children             |
| `complete`                                                               | Evaluator                      | `Submitted`                                         |
| `release`                                                                | Anyone                         | `Submitted`, at or after `approval_deadline`        |
| `reject`                                                                 | Client                         | `Open`                                              |
| `reject`                                                                 | Evaluator                      | `Funded`, or `Submitted` before `approval_deadline` |
| `claim_refund`                                                           | Anyone                         | `Funded`, at or after `expired_at`                  |
| `withdraw`                                                               | Owner of the claimable balance | Balance above zero                                  |
| `extend_ttl`, `extend_claimable_ttl`                                     | Anyone                         | -                                                   |
| `set_token_allowed`, `set_max_job_amount`, `set_fee_bps`, `set_treasury` | Admin                          | -                                                   |
| `set_max_expiry`, `set_approval_window`                                  | Admin                          | -                                                   |
| `propose_identity_registry`                                              | Admin                          | No live proposal                                    |
| `cancel_identity_registry`                                               | Admin                          | A pending proposal                                  |
| `execute_identity_registry`                                              | Admin                          | Timelock passed, proposal not expired               |
| `set_admin`                                                              | Admin                          | -                                                   |
| `accept_admin`                                                           | Pending admin                  | A pending admin                                     |

The evaluator may be the client; it can never be the provider. Read-only getters
need no authorization.

## Maximum per job

The admin sets a maximum per token with `set_max_job_amount`, from escrow `0.3.0`.
`i128::MAX` means no limit. It bounds one job, not the total the escrow holds, and
it does not protect against a compromised admin, who can raise it.

## Approval window

`fund`, `fund_with_reserve` and `create_child_job` snapshot the `approval_window`
in force, and `submit` uses that snapshot. `set_approval_window` applies to jobs
funded afterwards. This starts with escrow `0.3.0`; the deployed testnet escrow
(`0.1.0`) reads the window at `submit`.

One limit remains:

- The client cannot set a minimum window when funding, as `max_fee_bps` does for
  the fee. A change made between `create_job` and `fund` applies to that job.
  The server reads the window before it prepares each client payment and refuses
  one below its minimum (#669). That does not cover a change that lands after the
  check, or a `fund` built without the server.

The server bounds a child's expiry by the window its parent was funded with,
read from the `JobApprovalWindow` entry because the contract has no getter for
it. The child's own window is the global one, which `create_child_job`
snapshots. An escrow that stores no snapshot (`0.1.0`) uses the global window for
both (#553).

## Property tests

[`properties.rs`](../../contracts/contracts/escrow/src/test/properties.rs) runs
random sequences of calls against the escrow and against a small model written from
this page (#565). After each call it checks that:

- the call succeeded exactly when the permission matrix allows it, signed by the
  caller only;
- every job, balance and claimable balance equals the model's;
- E1, E3, E5, E8 to E14, E16 and E17 hold on what the contract stores.

The model's rule for `fund` covers E19, and every run must reach a job funded at the
exact maximum and one refused for a single unit more.

Each case ends with every token removed from the allow-list, a new fee and treasury,
an identity registry that does not answer and some payout recipients still blocked.
Every job must still settle, and after the withdrawals the escrow must hold nothing
(E6, E15 and E18).

They run with `cargo test`, 256 cases each time. For a longer search:

```bash
PROPTEST_CASES=5000 cargo test -p escrow properties
```

A failure prints the shortest sequence it found and saves its seed under
`proptest-regressions/`. Commit that file with the fix.

They do not cover:

- the error code of a refused call: they check that it was refused and that nothing
  changed;
- storage archival and TTL, which have example tests;
- the identity registry timelock and the change of admin, which have example tests;
- a real Stellar asset: payouts run against a test token that can refuse a
  recipient. An issuer that freezes or claws back the escrow's own balance is
  outside the contract's control.
