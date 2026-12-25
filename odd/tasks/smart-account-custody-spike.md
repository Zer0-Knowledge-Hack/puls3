# Smart account custody spike (#566)

Objective: give #566 the evidence to decide agent wallet custody for mainnet (minimal smart account). Branch `spike/566-smart-account-custody`, delivery `ask-on-risk`, runner `cargo test` in `spikes/smart-account-custody/`.

## Specs

- S1: Signer type chosen (delegated G-address vs external Ed25519), with the reason.
- S2: Policy scope proven with real `__check_auth`: the server key can do what an agent does (`submit`, `create_child_job`, `complete`, `reject`, pay a hire) and is refused for anything else.
- S3: Negative checks shown: USDC `transfer` to a non-allowed address and non-allowed escrow functions are refused.
- S4: Cost of deploying one account, and who should pay it.
- S5: What the server signing path (Dart) needs to change.
- S6: Report in `docs/spikes/`, stating what was not verified.
- Assumption: testnet runs need explicit authorization of the destination, operation and key; until then results are local sandbox only.

- S7: Child jobs are metered by `budget + reserve`; the sweep has its own rule without a limit; the builder can change the limits.
- S8: A `Delegated` builder signer works offline for `set_agent_wallet` and `remove_context_rule`; a real wallet run stays unproven.
- S9: The ADR states what the client verifies before binding an account, and the related ADRs carry dated notes.

## Tasks

- [x] T1 (S1-S3) inline: spike contracts and sandbox tests. `cargo test`: 13 passed, 1 ignored (cost). Mutation: without the signature check the no-signature test fails.
- [x] T2 (S4) inline: wasm size and sandbox fee estimate. Real fees wait for T4.
- [x] T3 (S5, S6) inline: `docs/spikes/smart-account-custody.md`.
- [x] T4 (S1-S4) inline: `testnet/run.mjs`, hashes in `testnet/results.json`.
- [x] T5 (S7, S8) inline: rules, policies and tests. Docker `rust:1.98`: 24 passed, 1 ignored (cost, run separately: passed). fmt and clippy clean.
- [x] T6 (S9) inline: ADR-0020 revision, notes and spike report.

## Log

- `stellar-accounts` 0.8.0 (latest audited) requires `soroban-sdk` 28; `contracts/` on `main` is on 30.1.0 (#544). Tests use the contracts at 4f287b48.
- OZ policies are thresholds and a spending limit only; no function or payee allow-list, so a custom policy is needed.
- `#304` defined an earlier, builder-owned version of this spike (closed as not planned).
- Risk: item 2 (authorization), in spike code only; not deployed, no security review, no independent verifier.
- Testnet: all allow-listed calls succeeded; 8 negatives failed, `withdraw` in the escrow rather than in authorization. Own registry, escrow (4f287b48) and test asset.
- Review of the proposal: child limit, separate sweep rule, `withdraw`, `revoke`, storage TTL and read-back added. `testnet/run.mjs` adapted and not run.
- The host refuses two builder entries for `set_agent_wallet`; `__check_auth` goes as a sub-invocation of the owner entry.
