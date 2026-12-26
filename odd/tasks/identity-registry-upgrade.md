# Timelocked upgrade for the Identity Registry (#527)

Objective: let the Identity Registry replace its code and keep its address and data. Branch `feat/527-identity-registry-upgrade` (worktree `puls3-worktrees/527-identity-upgrade`). Delivery: `ask-on-risk`; no push, PR or testnet transaction without the user's approval. ADR-0018 follows ADR-0019 D4 (#523). Runner: `cargo test` in `contracts/`.

## Specs

- **S1** "An upgrade path for the Identity Registry: propose, cancel and execute, gated by the owner and a timelock, modelled on the Reputation Registry's. The error codes 9, 10 and 11, reserved in `contracts/contracts/identity-registry/src/lib.rs`, are the place for its errors." Acceptance: "`execute_upgrade` fails before the timelock has passed and succeeds after it, only for the owner." and "A proposed upgrade can be cancelled by the owner before it is executed."
- **S2** "The existing Identity Registry functions and events keep their signatures (drop-in compatible with Stellar 8004, ADR-0005 D5)."
- **S3** "An ADR section, or a short ADR, with the upgrade policy per contract: the escrow immutable, the Reputation Registry timelocked, the Identity Registry timelocked with the owner as a multisig account."
- **S4** "The data-format rule for a future upgrade: a new version reads the old storage format."
- **S5** "A rehearsal on testnet: deploy, register an agent, upgrade, and read the agent back with the same id." Acceptance: "After an upgrade on testnet, a registered agent keeps its id, owner and wallet." and "The new WASM is built with the SEP-55 provenance of #432."
- **S6** Tests: "upgrade before and after the timelock, by the owner and by someone else, cancel, and data preserved across an upgrade. The existing registry tests keep passing. `cargo test` and `cargo audit` pass."

Out of scope: "Any upgrade function in the escrow", "Changes to the Reputation Registry's upgrade", "Moving the owner to a multisig account".

## Tasks

- [x] **T1** (S1, S2, S4, S6) Contract functions, events, errors and tests. Route: inline. Risk: items 2 and 3 (owner guard over the contract's code; public ABI). RED: 51 compile errors for the missing API. GREEN: 33/33 identity, 246/246 workspace; clippy and `cargo audit` 0.23.0 clean.
- [x] **T2** (S3, S4) ADR-0018 and the docs that say the registry has no upgrade. Route: inline. Risk: none.
- [ ] **T3** (S5) Testnet rehearsal: deploy and propose, wait 51,840 ledgers, execute, read back. Route: inline. Status: proposed on testnet at ledger 6,378,552; execute from ledger 6,430,392 (about 2026-12-25 05:14 UTC). Record: `docs/verification/527-identity-registry-upgrade.md`.

## Log

- L1 (2026-12-22, user): "Dale", accepting "¿Te asigno #527 y #523 y arranco por el código de #527?".
- L2 (2026-12-22): In Stellar 8004 at `d92c2f4` the identity codes are 9 `NoUpgradeProposed`, 10 `TimelockNotExpired`, 11 `UpgradeAlreadyProposed`. The reputation registry uses 10, 11 and 12, so its enum cannot be copied. `UpgradeProposalExpired` is a puls3 addition and takes 101.
- L3 (2026-12-22): The identity registry deployed on testnet has no upgrade function, so the rehearsal needs a new deploy.
- L4 (2026-12-22): `stellar contract info interface` of `4f287b4` against this branch (Rust 1.98.1) shows additions only: 4 functions, 4 errors, 3 events, 1 type. WASM grows from 14,560 to 17,614 bytes. stellar-cli refuses Rust 1.91.0 for contract builds; use 1.98.1, as in `contracts/README.md`.
- L5 (2026-12-22): The independent verifier found no contract defect and one test gap: without the owner guard in `execute_upgrade`, every test still passed, because the test proposed code that was never uploaded. Fixed with `execute_upgrade_refuses_without_owner_auth`; also pinned the last ledger of the window and both delays. Each new test fails on its mutant.
- L6 (2026-12-22, user): "Dale, haz eso ultimo", approving the push of the branch and the testnet rehearsal with a new throwaway key: separate deploy, register an agent, propose the upgrade.
- L7 (2026-12-23, user): "Dale, hagamos eso", accepting the plan to renumber the ADR to 0018 (#538 keeps 0017) and regenerate the snapshots on `soroban-sdk` 30 after #544.
- L8 (2026-12-23): Merged `main` at `d70aa16` (#544). 246/246 workspace tests, fmt and clippy pass with Rust 1.98.1. The branch's 8 snapshots move to protocol 30; three of them also record the data segments of the uploaded WASM. `cargo audit` was not run locally (not installed); `Cargo.lock` differs from `main` only in this crate's version. The testnet rehearsal in T3 runs WASM built with SDK 28, before this merge.
- L9 (2026-12-24): Merged `main` at `7f5b0cd`, no conflicts. 249/249 workspace tests, fmt and clippy pass with Rust 1.98.1, and `stellar contract build` passes with Stellar CLI 30.1.0. The test run rewrites 4 escrow snapshots from protocol 28 to 30: they are stale on `main` since #552 and #559 updates them, so they are not part of this branch. ADR-0018 now points to ADR-0019 D4.
- L10 (2026-12-24, user): "Hagamos eso entonces", accepting the two changes of the review of #603: ADR-0018 links to ADR-0019 D4 instead of repeating its table, and the test agent gets a wallet different from its owner before the upgrade (ledger 6,424,669).
