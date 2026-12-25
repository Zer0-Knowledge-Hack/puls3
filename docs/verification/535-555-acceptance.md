# Acceptance check for #535 and #555

Both issues were merged with `Refs`, so they stayed open. This note records the evidence for each acceptance criterion, checked on 2026-12-24 on `main` at `c2ea77f5`.

## #535: rejects from `submitted` count against the client

Merged in #582.

| Criterion                                                                      | Evidence                                                                                                             |
| ------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------- |
| A reject from `submitted` counts, and a reject from `open` or `funded` doesn't | `puls3_domain/test/client_reputation_test.dart`                                                                      |
| A completed job does not count against the client                              | Same file                                                                                                            |
| Domain tests, and the server result matches them on the stored facts           | Same file, and `puls3_server/test/integration/client_reputation_test.dart`, which passed in the `server` job of #582 |

The server computes the value from the hire tables. No endpoint or screen shows it: showing it is left out until a provider has a place where it decides to accept a job.

## #555: adjustable maximum amount per job

Merged in #559. The tests are in `contracts/contracts/escrow/src/test.rs` and `test/subcontract.rs`.

| Criterion                                              | Evidence                                                                                              |
| ------------------------------------------------------ | ----------------------------------------------------------------------------------------------------- |
| The maximum is funded and one unit more is refused     | `fund_accepts_the_maximum_and_refuses_one_unit_more`, `the_maximum_counts_budget_plus_reserve`        |
| An allowed token without a maximum cannot be funded    | `an_allowed_token_without_a_maximum_cannot_be_funded`                                                 |
| Only the admin sets it, and each change emits an event | `a_token_has_no_maximum_until_the_admin_sets_one` and the admin authorization tests                   |
| A change does not affect funded jobs or their children | `lowering_the_maximum_does_not_affect_funded_jobs`, `lowering_the_maximum_does_not_block_a_child_job` |
| "No limit" funds a job above 1,000 USDC                | `no_limit_allows_a_job_above_the_first_maximum`                                                       |
| Reviewed by someone who did not write it               | Approval on #559                                                                                      |

Commands run from `contracts/`:

```text
cargo test --locked -p escrow                              193 passed, 0 failed
cargo clippy --locked -p escrow --all-targets -- -D warnings   ok
stellar contract build --package escrow                    ok
```
