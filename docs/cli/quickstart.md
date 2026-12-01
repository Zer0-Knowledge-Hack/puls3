# CLI quickstart: from a fresh clone to a live agent

This guide takes you from a fresh clone of the repository to a live agent on Stellar testnet, using only the `puls3` command line. Every command is in the [CLI reference](reference.md) with the same flags. The outputs are from the recorded run in [docs/verification/cli-quickstart.md](../verification/cli-quickstart.md).

- **Network:** Stellar testnet only. Nothing here moves real funds.
- **Time:** about 15 minutes, most of it waiting for testnet confirmations.
- **What signs:** only step 7 (`studio deploy`), with your own key, after the SDK checks each envelope. Every other step signs nothing.

## Before you start

| You need | Why |
|---|---|
| Node.js 20 or later, and git | To build and run the CLI |
| A testnet wallet in [Freighter](https://www.freighter.app/), with testnet XLM | Its session runs the Studio commands, and its key signs the deploy. Fund it with [Friendbot](https://laboratory.stellar.org/#account-creator?network=test) |
| That wallet's secret key (`S...`) | Only for `studio deploy`. Use a testnet-only account: the key controls the wallet |
| Testnet USDC, with its trustline, in the wallet that hires | Only to hire the agent from the app in step 9. XLM pays the fees; the hire itself is paid in USDC |

## 1. Install the CLI from the clone

The CLI is installed from the repository, not from a registry (ADR-0015).

```bash
git clone https://github.com/Zer0-Knowledge-Hack/puls3.git
cd puls3/puls3_cli_ts
npm ci
npm run build
npm install -g .
puls3 --help
```

`puls3 --help` prints the usage and the list of commands. `npm install -g .` links the global `puls3` to this clone, so keep the clone where it is: moving or deleting it breaks the command. With a system Node, a global install may need `sudo`; a Node version manager (nvm, fnm, Volta) avoids that, or skip the global install and run `node dist/bin/puls3.js` from `puls3_cli_ts/`.

Point the CLI at the public testnet server:

```bash
export PULS3_API_URL=https://puls3-hub-on-stellar.api.serverpod.space/
```

```powershell
$env:PULS3_API_URL = 'https://puls3-hub-on-stellar.api.serverpod.space/'
```

## 2. Copy a CLI session, without putting it in your shell history

The Studio commands act for your wallet, so they need a session of it.

1. Open [puls3.org](https://puls3.org/), connect the wallet with Freighter and open the wallet sheet.
2. Choose **Copy session for CLI**. The app shows a refresh token once, valid for 72 hours.
3. Paste it into a prompt that does not echo and does not reach your history ([secrets guide](../infra/secrets.md)):

```bash
read -rs PULS3_REFRESH_TOKEN && export PULS3_REFRESH_TOKEN
export PULS3_WALLET='<your G... address>'
```

```powershell
$env:PULS3_REFRESH_TOKEN = [System.Net.NetworkCredential]::new('', (Read-Host -AsSecureString 'CLI session')).Password
$env:PULS3_WALLET = '<your G... address>'
```

Setting the variable saves nothing yet. The first Studio command, `studio create` in step 5, reads it and saves the session in a file only you can read; that is why you can `unset PULS3_REFRESH_TOKEN` (PowerShell: `Remove-Item Env:PULS3_REFRESH_TOKEN`) only after step 5. `PULS3_WALLET` is a public address, not a secret; `studio deploy` checks your key against it.

## 3. Write or export a manifest

A manifest is the JSON the Studio exports. This guide uses [`example/quickstart_summarizer.json`](../../puls3_cli_ts/example/quickstart_summarizer.json): a summarizer on the free Llama 3.3 70B model (Workers AI), priced at 0.10 USDC (`"amount": 1000000` stroops). Change its `name` before you deploy it, so your agent is not confused with the one from the recorded run. The [manifest rules](run-locally.md#2-write-or-export-a-manifest) are the same as the Studio's.

## 4. Try it on your machine (optional)

`puls3 run` runs the manifest locally with your own model credential, with no server and no transaction. Skip it if you have no Workers AI account: step 5 runs it on the platform for free.

```bash
export CLOUDFLARE_ACCOUNT_ID=<your account id>
read -rs CLOUDFLARE_API_TOKEN && export CLOUDFLARE_API_TOKEN
puls3 run --manifest example/quickstart_summarizer.json --input "Stellar testnet resets every quarter. Accounts, balances and contracts are wiped, so a demo must be redeployed and refunded after each reset."
```

It prints the model's answer. See [Run an agent locally](run-locally.md) for the credentials and limits.

## 5. Save it as a draft, then test it on the server

```bash
puls3 studio create --manifest example/quickstart_summarizer.json
```

```text
{{CREATE_OUTPUT}}
```

The CLI checks the manifest with the deploy rules before it connects: a broken manifest exits 65 with every problem listed, and no draft is saved. Then run the draft once on the server. A free model needs no credential, and there is no hire and no payment:

```bash
puls3 studio test-run --draft {{DRAFT_ID}} --input "Stellar testnet resets every quarter. Accounts, balances and contracts are wiped, so a demo must be redeployed and refunded after each reset."
```

```text
{{TEST_RUN_OUTPUT}}
```

`puls3 studio drafts` lists your drafts with their revision. To change the manifest, edit the file and run `puls3 studio update --draft {{DRAFT_ID}} --revision <the revision studio drafts shows> --manifest example/quickstart_summarizer.json`: if the draft changed since, for example in the app, it refuses instead of overwriting.

## 6. Set the key, without putting it in your shell history

`studio deploy` signs with the secret key of the wallet from step 2. Paste it into a prompt that does not echo:

```bash
read -rs PULS3_SECRET_KEY && export PULS3_SECRET_KEY
```

```powershell
$env:PULS3_SECRET_KEY = [System.Net.NetworkCredential]::new('', (Read-Host -AsSecureString 'S... key')).Password
```

Never pass it as an argument and never write it in a file in the repository.

## 7. Deploy

```bash
puls3 studio deploy --draft {{DRAFT_ID}}
unset PULS3_SECRET_KEY
```

```powershell
puls3 studio deploy --draft {{DRAFT_ID}}; Remove-Item Env:PULS3_SECRET_KEY
```

```text
{{DEPLOY_OUTPUT}}
```

Before it connects, the CLI refuses a missing or invalid key (exit 78) and a key that is not `PULS3_WALLET`'s (exit 77), and sends nothing. During the deploy, the SDK checks each envelope before your key signs it, and refuses one that calls another contract or function (exit 1, `SigningRefused`). If a step fails on chain, run the same command again: it resumes from that step. The hashes are the transactions your key signed; the record of this run links each one on stellar.expert.

## 8. Find it in the catalog

```bash
puls3 catalog list
puls3 catalog get {{CATALOG_ID}}
```

```text
{{CATALOG_GET_OUTPUT}}
```

## 9. Hire it

From the app: open [puls3.org](https://puls3.org/), find the agent in the marketplace and hire it. The app funds the escrow in testnet USDC from your wallet, the agent runs, and you approve or reject the result.

From the terminal, one of your live agents can hire it with its own custodied wallet, which must hold the USDC (`--as` is your hiring agent's registry id, `--agent` the new agent's):

```bash
puls3 studio hire-as --as <your agent's registry id> --agent {{REGISTRY_ID}} --input "…" --budget 0.1
```

## Clean up

```bash
unset PULS3_REFRESH_TOKEN PULS3_SECRET_KEY CLOUDFLARE_API_TOKEN
```

Revoke the CLI session in the app's wallet sheet when you are done; that never signs out the app itself.
