# Secrets and testnet configuration

The repo is public. **No secret is ever committed**: not in code, not in `.env.example`, not in `contracts/deployments/`. Every secret lives in exactly one of three places: a git-ignored local file, a GitHub Actions secret, or Serverpod Cloud. Everything else (RPC URL, passphrase, contract ids, public keys) is public configuration and lives in [`.env.example`](../../.env.example).

## Run against testnet from a fresh clone

This is the canonical setup path; CONTRIBUTING.md, the root README and `puls3_server/README.md` link here. Run every command from **Git Bash** on Windows. Prerequisites: Flutter, Serverpod CLI 4.1.2 and Docker ([CONTRIBUTING.md §1](../../CONTRIBUTING.md#1-set-up-your-machine)), and the Stellar CLI for step 4 ([contracts/README.md](../../contracts/README.md#prerequisites)).

Two env files, two jobs:

| File | Holds | Created by |
|---|---|---|
| `.env` (repo root) | Public config for the server, the app and the scripts, plus Stellar CLI identity **names**. No secrets | `cp .env.example .env` |
| `puls3_server/.env` | Local Docker passwords for Postgres and Redis (secrets, local only), read by `docker compose` | `scripts/setup-local-secrets.sh` |

1. **Install the workspace:** `flutter pub get` (repo root).
2. **Local secrets:** `./scripts/setup-local-secrets.sh`. It creates `puls3_server/.env` and `puls3_server/config/passwords.yaml` with random values. Both are git-ignored.
3. **Root config:** `cp .env.example .env`. The testnet values are already filled in.
4. **Your testnet identity** (only for the scripts; the server and app run without it):

   ```bash
   stellar keys generate <name> --fund --network testnet
   ./scripts/fund-testnet-accounts.sh <name>   # optional: more XLM and 100 test USDC (PUSDC)
   ```

   Then set `STELLAR_ACCOUNT=<name>` in `.env`. The same applies to the other identity names (`AGENT_WALLET_ACCOUNT`, `CLIENT_ACCOUNT`) when a script needs them. `.env` holds the name, never the key.
5. **Backend** (from `puls3_server/`):

   ```bash
   docker compose up --build --detach
   set -a; . ../.env; set +a
   dart bin/main.dart --apply-migrations
   ```

   The API listens on `http://localhost:8080`. Stop with `Ctrl+C`, then `docker compose stop`.
6. **App** (from `puls3_flutter/`, in a second terminal):

   ```bash
   flutter run -d chrome --dart-define-from-file=../.env
   ```

   The app loads the agent catalog from the server and falls back to the bundled demo catalog when the server is unreachable.

Switching from testnet to a local network changes only the `PULS3_STELLAR_*` values in `.env`. `PULS3_API_URL` points the app at another server. No code changes.

## Where configuration lives

| What | Single place | Read by |
|---|---|---|
| Server network config (public) | `.env` → `PULS3_STELLAR_*`, `PULS3_TRACKER_*` | `StellarConfig.fromEnvironment`, `TrackerLoopConfig.fromEnvironment` |
| Server secrets | `puls3_server/config/passwords.yaml` locally; `SERVERPOD_*` env vars in a deployment | Serverpod `PasswordManager` |
| App config (public, compile time) | `.env` → `PULS3_API_URL`, `PULS3_ESCROW_CONTRACT` via `--dart-define-from-file` | `resolveApiUrl`, `defaultEscrowContractAddress` |
| Script settings | `.env` → identity names and options | `scripts/*.sh` |
| Stellar keys | Stellar CLI config (`stellar keys`), outside the repo | `stellar` CLI only |

The app compiles its dart-defines into the build, which is one more reason `.env` must never hold a secret.

## Secrets

Access roles: **each developer** (own machine only), **maintainers** (GitHub repo admins), **deployer** (the maintainer who ran the testnet deploy scripts and holds those CLI identities).

| Secret | Purpose | Where it is stored | Who has access | How to rotate |
|---|---|---|---|---|
| Deployer / registry owner key (`STELLAR_ACCOUNT` identity, testnet `GBY33…TJ4R`) | Deploys contracts and owns the Identity Registry. It does **not** own the seeded demo agents | Stellar CLI config on the deployer's machine. `.env` holds only the identity **name** | Deployer | Generate a new identity and redeploy with `scripts/deploy-testnet.sh`, then re-seed. The registry has no owner transfer. Update `contracts/deployments/testnet.json` and `.env.example` |
| Escrow admin, escrow 0.2.0 and later (#421): the `puls3-admin` multisig account | Admin of the Agent Escrow. No one holds its key: each developer signs with their own key, any two sign an admin call (`set_admin` included, so two keys can hand the escrow to another address), and three change the signers | Each developer's own Stellar CLI config, one key per person. The account's master key is disabled and discarded | Every developer | Three signers remove the leaked key and add a new one. The escrow is not touched. See [the escrow admin runbook](../operations/admin-multisig.md) |
| Escrow admin key, escrow 0.1.0 (testnet `GAFUY…IFKY`) | Admin of the Agent Escrow (allow-list tokens, `set_admin`, `set_treasury`). Seed demo agents still pay here until the custodied rebind in `puls3_server/tool/rebind_demo_wallets.dart` (#209) | Stellar CLI config on the deployer's machine. **Never** a server password | Deployer | `set_admin` to a new identity's address, then `accept_admin` signed by that identity (two steps since #205), or `scripts/deploy-escrow-testnet.sh --redeploy` |
| Agent wallet key (`AGENT_WALLET_ACCOUNT` identity) | Fallback for a **missing** seed-agent wallet in `scripts/seed-demo-agents.sh` | Stellar CLI config. Defaults to the owner identity. A custodied G-address is left alone on re-seed | Deployer | Do not re-run seed to force this identity; use the rebind tool |
| Test client key (`CLIENT_ACCOUNT` identity) | Client and evaluator in `deploy-escrow-testnet.sh --test-job / --direct-payment` | Stellar CLI config | Whoever runs the evidence jobs | Generate a new identity and fund it. Nothing on chain points to it |
| Test USDC issuer key (`TEST_USDC_ISSUER_ACCOUNT` identity, default `puls3-test-usdc-issuer`) | Issues the scripted test asset `PUSDC` in `fund-testnet-accounts.sh` | Stellar CLI config. Created on first use | Whoever runs the funding script | Remove the identity (`stellar keys rm`). The next run creates a new issuer, so a new asset and SAC |
| Per-agent wallet keys, server-custodied ([ADR-0003](../adr/0003-payment-rail-and-custody.md) §4) | One G-account per agent: trustline, earnings sweep | Custody (keypair + encrypted storage) is in `puls3_server/lib/src/agent/`; funding and registration are the next part of #18. Secrets are encrypted at rest with `PULS3_AGENT_WALLET_SECRET_KEY` (base64 of 32 bytes) — `.env` locally, the platform secret on Serverpod Cloud. **Back this key up: losing it makes every custodied account unrecoverable** | Server process only | Add a new key version to the keyring and re-encrypt; a leaked wallet key is replaced by a new wallet and `set_agent_wallet` |
| Custodied agent `submit` (`PULS3_AGENT_WALLET_SECRET_KEY` + `agent_wallet`) | The runtime signs escrow `submit` with the provider's custodied key after a successful run (#208). Prove it with `puls3_server/tool/e2e_submit_testnet.dart` | Same custody cipher as the per-agent wallet row above. Seed demo agents that still pay `GAFUY…` cannot sign until #209 | Server process only | Rotate the custody cipher and re-encrypt; a leaked agent key is a new wallet + `set_agent_wallet` |
| Builder provider credentials (`builder_credential`, #235) | A paid-provider key a builder saves in the Studio. Paid Studio test runs and every paid hire of that builder's agents run on it. Free `workers-ai` models use the team token instead (#318) | Encrypted at rest in Postgres with the same `PULS3_AGENT_WALLET_SECRET_KEY` cipher, bound to the owner and provider. Without the key, saving a credential fails as `RuntimeUnavailable` and paid Studio runs fail as a missing credential; nothing falls back to memory. Free `workers-ai` runs do not read this store | Server process only. The secret never crosses an endpoint | Each row records its key version, and the store can read several key versions, but the server configures a single key from `PULS3_AGENT_WALLET_SECRET_KEY` (version 1). Changing that key makes every saved credential unreadable: paid Studio test runs fail as a missing credential and paid hires as `unsupported_provider` until each builder saves their key again. A builder replaces a leaked key by saving a new one |
| Server-signed `release` / `claim_refund` (`escrowRelaySigningKey`) | Permissionless deadline calls the tracker signs | Serverpod password `escrowRelaySigningKey`: `passwords.yaml` locally, `scloud password set` on Serverpod Cloud. Without it the tracker still runs and those calls stay off | Server process only | New `S…` key, fund it, update the password |
| SEP-10 server signing key (`walletAuthSigningKey`) | Signs the wallet sign-in challenges (#136): `walletAuth.createChallenge` signs each challenge with it, and `verifyChallenge` requires that signature. Its public `G…` key is published in the web app's `config.json` (`auth.serverSigningKey`) | Serverpod password `walletAuthSigningKey`: `passwords.yaml` locally, `scloud password set walletAuthSigningKey --from-file <file>` on Serverpod Cloud. Never in `.env`. A new key with no funds is enough: it only signs. **Production refuses to start without it** (or without `PULS3_AUTH_HOME_DOMAIN` and `PULS3_AUTH_WEB_AUTH_DOMAIN`) | Server process, maintainers | Generate a new key (`stellar keys generate`), update the password and redeploy. Open challenges then fail and wallets sign in again; issued sessions stay valid, because they are signed with the JWT key |
| Workers AI API token (`workersAiApiToken`) | Runs free-model agent tasks on Cloudflare Workers AI (`WorkersAiRuntime`, #20, #34 model policy): Studio test runs, paid hires and the seeded demos (#318). Used with the public `PULS3_WORKERS_AI_ACCOUNT_ID` | Serverpod password `workersAiApiToken`: `passwords.yaml` (`shared`) locally, `scloud password set workersAiApiToken --from-file <file>` on Serverpod Cloud. Never in `.env` | Server process, maintainers | Create a new token in the Cloudflare dashboard (Workers AI read/run), update Serverpod Cloud, revoke the old token |
| LLM provider API key (`anthropicApiKey`) | Runs agent tasks (`RuntimeConfig`, `AnthropicRuntime`, [ADR-0001](../adr/0001-system-architecture.md), #20) | Serverpod password `anthropicApiKey`: `passwords.yaml` (`shared`) locally, `scloud password set anthropicApiKey --from-file <file>` on Serverpod Cloud (`SERVERPOD_PASSWORD_anthropicApiKey`). Never in `.env`. Optional: it only serves manifests whose provider is `anthropic` (BYOK) | Server process, maintainers | Create a new key in the provider console, update Serverpod Cloud, revoke the old key |
| `database` (`SERVERPOD_DATABASE_PASSWORD`) | Postgres password | Locally `passwords.yaml` + `POSTGRES_PASSWORD` / `POSTGRES_TEST_PASSWORD` in `puls3_server/.env`. Deployed: Serverpod Cloud | Developer (local), maintainers (cloud) | Local: delete both files and re-run `setup-local-secrets.sh` (recreate the Docker volume). Cloud: change it in Serverpod Cloud |
| `redis` (`SERVERPOD_REDIS_PASSWORD`) | Redis password | Locally `passwords.yaml` + `REDIS_PASSWORD` / `REDIS_TEST_PASSWORD` in `puls3_server/.env`. Deployed: Serverpod Cloud (Redis is disabled in staging and production configs) | Developer, maintainers | Same as `database` |
| `serviceSecret` (`SERVERPOD_SERVICE_SECRET`) | Server-to-server calls and the Serverpod Insights service protocol | `passwords.yaml` / Serverpod Cloud | Developer, maintainers | Generate a new random value and redeploy. Insights clients need the new value |
| `emailSecretHashPepper`, `jwtHmacSha512PrivateKey`, `jwtRefreshTokenHashPepper`, `serverSideSessionKeyHashPepper` (`SERVERPOD_PASSWORD_<key>`) | Email sign-in hashing and JWT signing (`serverpod_auth_idp`) | `passwords.yaml` / Serverpod Cloud | Developer, maintainers | New random value. Rotating the JWT key logs every user out. Rotating a pepper invalidates pending codes and stored hashes |
| `mySharedPassword` | Unused Serverpod template entry | `passwords.yaml` (`shared`) | Developer | Not used by the code. Safe to remove |

CI needs no GitHub secret: `.github/workflows/ci.yml` writes throwaway test passwords, and the gitleaks scan needs none. The deploy workflow needs one:

| Secret | Purpose | Where it is stored | Who has access | How to rotate |
|---|---|---|---|---|
| `SERVERPOD_CLOUD_TOKEN` | `.github/workflows/deploy-server.yml` runs `scloud deploy` for `main` after CI passes | Secret of the GitHub Actions `production` environment, which only allows deployments from `main` (#465), so pull request and merge queue runs cannot read it. Created with `scloud auth create-token` by a maintainer | The `deploy` job of `deploy-server.yml`, maintainers | `scloud auth revoke-token`, create a new one and `gh secret set SERVERPOD_CLOUD_TOKEN --env production` |

### Not secrets

- **`PULS3_STELLAR_SIMULATION_SOURCE`** is a **public key** (`G…`). The server uses it only as the source account of unsigned `simulateTransaction` calls, which need an existing account. Nothing is signed with it, so knowing it gives no power over the account.
- Contract ids, the USDC SAC id, RPC URL and network passphrase are public chain data.
- `STELLAR_ACCOUNT`, `AGENT_WALLET_ACCOUNT`, `CLIENT_ACCOUNT`, `TEST_USDC_ISSUER_ACCOUNT` are identity **names**. The keys stay in the Stellar CLI config. The scripts never call `stellar keys show` or `keys secret`.

## Guard rails

| Guard | Where |
|---|---|
| `.env`, `.env.*` (except `.env.example`), `*.pem`, `*.key`, `*.p12`, `*.secret`, `secrets/`, `.stellar/`, `.soroban/`, `.config/stellar/` are ignored | [`.gitignore`](../../.gitignore) |
| `config/passwords.yaml` and the Firebase service account key are ignored | [`puls3_server/.gitignore`](../../puls3_server/.gitignore) |
| Gitleaks with a Stellar secret seed rule runs on every PR and push to `main` | [`.gitleaks.toml`](../../.gitleaks.toml), [`.github/workflows/secrets.yml`](../../.github/workflows/secrets.yml) |
| `.env.example` lists every variable read in code, matches `testnet.json`, and this table lists every secret | `bash scripts/tests/env-inventory.test.sh` |

Check locally:

```bash
git check-ignore -v .env puls3_server/.env puls3_server/config/passwords.yaml
gitleaks git --config=.gitleaks.toml .
```

## If a secret leaks

1. Rotate it first, using the table above. Removing it from git history does not un-leak it.
2. Testnet keys: move any funds you still need and stop using the identity. Testnet funds have no value, but a leaked admin key lets anyone change the escrow allow-list.
3. Open an issue (`area: infra`) that says what leaked and when. Never paste the secret in the issue.

Out of scope here: mainnet keys, HSM/KMS custody, automated rotation.

## Rebind demo agents (#209)

Seed demo agents (ids 7–14, `puls3://demo/agt-001` … `agt-008`) still pay the
escrow admin until this run. Their **agent owner** is that same identity
(`GAFUY…IFKY`), not the registry deployer (`GBY33…TJ4R`). `set_agent_wallet`
needs the agent owner; using the deployer secret fails.

The owner secret stays in the Stellar CLI on the deployer's machine; it is
never a server password. Custodied keys live in `agent_wallet`, encrypted with
`PULS3_AGENT_WALLET_SECRET_KEY`.

`scripts/seed-demo-agents.sh` leaves a non-target G-address alone, so a
re-seed does not undo the rebind. New missing wallets still bind to
`AGENT_WALLET_ACCOUNT`.

```bash
# Stop dart bin/main.dart first so ports 8080–8082 are free.
# The hire runtime that should sign `submit` must see these rows: for
# puls3.org that is Serverpod Cloud, not local Postgres.
docker start puls3_server-postgres-1 puls3_server-redis-1
cd puls3_server
set -a; . ../.env; set +a
PULS3_REBIND_OWNER_SECRET="$(stellar keys secret <gafuy-identity>)" \
PULS3_REBIND_OWNER_ADDRESS=GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY \
PULS3_ESCROW_PREPARATION_VALIDITY_SECONDS=600 \
PULS3_STELLAR_INCLUSION_FEE_STROOPS=100000 \
PULS3_E2E_SERVERPOD_MODE=development \
dart run tool/rebind_demo_wallets.dart
```

Paste each printed G-address and `set_agent_wallet` hash into this file and
`contracts/deployments/testnet.json` after a successful run. Do not commit
secrets.
