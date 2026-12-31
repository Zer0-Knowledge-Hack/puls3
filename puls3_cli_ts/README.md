# @puls3_org/cli

`puls3`, the command line for [puls3](https://puls3.org/): the agent catalog, your hires, your Studio drafts and the deploy of an agent on Stellar testnet. It is a client of [`@puls3_org/sdk`](https://www.npmjs.com/package/@puls3_org/sdk), so it uses the same calls and the same errors as the SDK.

Install it from npm:

```bash
npm install -g @puls3_org/cli
puls3 catalog list
```

It works on testnet by default. `--network mainnet` selects mainnet, where puls3 is not available yet; each network has its own sessions, keys and drafts. `--api <url>` or `PULS3_API_URL` points it at another server, for example a local server at `http://localhost:8080/`.

Node.js 20 or later.

## What it signs

**Transactions: only `studio deploy`**, with your own key, and only after the SDK checks each envelope it is asked to sign (the signer, the fee and time bounds, and the exact contract call). Every other command never submits a transaction. With `--key`, the other Studio commands sign in with that key instead of the app session; the key then signs only the sign-in challenge, which is never submitted. `hire prepare-complete` and `hire prepare-reject` print the unsigned envelope and stop.

The simplest key for testnet is one the CLI makes: `puls3 keys create --testnet` saves it in a file only you can read, funds it with Friendbot, and never prints the secret. Then pass `--key testnet`. A key you already have is read from `PULS3_SECRET_KEY`, never from an argument, and is never printed:

```bash
read -rs PULS3_SECRET_KEY && export PULS3_SECRET_KEY
puls3 studio deploy --draft 12
unset PULS3_SECRET_KEY
```

`puls3 whoami` shows which wallet the session and the key act for, and the key's XLM.

## From a manifest to a live agent

```bash
puls3 keys create --testnet                                             # a funded testnet key on this machine
puls3 run --manifest agent.json --input "a first try on your machine"   # your own model credential
puls3 studio create --manifest agent.json --key testnet                 # a new draft
puls3 studio test-run --draft 31 --input "a try on the server" --key testnet
puls3 studio deploy --draft 31 --key testnet                            # signs with the saved key
```

`studio create` and `studio update` check the manifest with the same rules as a deploy before they connect, so an invalid manifest exits 65 and nothing is sent. Without `--key`, the hire and Studio commands use a wallet session copied from the app (`PULS3_REFRESH_TOKEN`, or `PULS3_MAINNET_REFRESH_TOKEN` on mainnet), and `studio deploy` signs in with `PULS3_SECRET_KEY`.

The full reference, with every command, output, environment variable and exit code, is [docs/cli/reference.md](https://github.com/Zer0-Knowledge-Hack/puls3/blob/main/docs/cli/reference.md).

## Develop

```bash
npm ci
npm run check
npm test        # no network; reads the domain sources and docs from the repository
npm run build
node dist/bin/puls3.js --help
```

The manifest rules in `src/manifest.ts` are a copy of `puls3_domain` (ADR-0016, open decision 1). `test/manifest.test.ts` reads the Dart sources and the Studio model policy, so the copy fails its tests the day they change.

## License

Apache-2.0
