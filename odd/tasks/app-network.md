# App on testnet or mainnet (#571)

The Flutter app reads the network it works on from one place. Branch `feat/571-app-mainnet`, stacked on #681. Test runner: `flutter test` in `puls3_flutter/`.

## Specs

Quoted from issue #571.

- **S1** "The app reads balances and jobs from the selected network."
- **S2** "Mainnet is visibly different from testnet."

Assumptions, not in the issue:

- **S3** The network is chosen when the app is built (`PULS3_NETWORK`), testnet by default. The switch inside the app, separate storage per network and the publish confirmation belong to #620.
- **S4** A mainnet build with a missing or testnet value does not start. The mainnet contracts do not exist yet (#568), so no mainnet build starts today.

## Tasks

- [x] T1 One network object, used by the wallet, the transaction guard, the chain reads, the balances and the explorer links (S1, S3, S4). Inline.
- [x] T2 Mainnet strip above every route and sheet, and network texts in every language (S2). Inline.
- [x] T3 Build script and docs (S3, S4). Inline.

## Log

- L1 (2026-12-30) Work on #571 starts.
- L2 (2026-12-30) An independent check of the signing change found no mainnet path that signs for testnet. It found testnet URLs that the start check accepted when written another way, testnet texts in the static page, and `/brand` without the strip. All fixed, with tests.
- L3 (2026-12-30) Checks: `flutter test` 792 passed, `dart analyze` clean, `cloudflare-pages-build.test.sh` 34 passed. In Chrome, a mainnet build without contracts does not start. Balances read from both live networks and job 2 from the testnet escrow.
- L4 A real mainnet hire is not tested: the contracts (#568) and the server (#569) do not exist yet.
- L5 (2026-12-30) Review follow-up: the build script also refuses the testnet escrow and sign-in domains, the message of a payment that cannot be prepared names testnet USDC on testnet, and `.env.example` says that the RPC URL is public.
