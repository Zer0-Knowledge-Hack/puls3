# Verifying the CLI quickstart on testnet

[Issue #445](https://github.com/Zer0-Knowledge-Hack/puls3/issues/445) asks for one run of the [CLI quickstart](../cli/quickstart.md), from a fresh clone to an `active` agent on testnet, with only the commands in the guide. This page records that run and how to re-check it without a secret. It holds no token and no secret key.

## Run summary

| | |
|---|---|
| Date | {{DATE}} |
| Commit | {{COMMIT}} |
| Network | Stellar testnet |
| Server | `https://puls3-hub-on-stellar.api.serverpod.space` |
| Builder wallet | {{BUILDER_WALLET}} |
| Manifest | [`puls3_cli_ts/example/quickstart_summarizer.json`](../../puls3_cli_ts/example/quickstart_summarizer.json) |
| Draft | {{DRAFT_ID}} |
| Agent | {{AGENT_NAME}} (`{{CATALOG_ID}}`, registry id {{REGISTRY_ID}}) |
| Agent wallet | {{AGENT_WALLET}} |

## Transactions signed by the builder's key

`studio deploy` printed these hashes. Each was signed by the builder's key after the SDK checked the envelope.

| Step | Transaction |
|---|---|
{{TRANSACTIONS}}

## Re-check it without a secret

```bash
export PULS3_API_URL=https://puls3-hub-on-stellar.api.serverpod.space/
puls3 catalog get {{CATALOG_ID}}
```

It prints the agent with registry id {{REGISTRY_ID}} and wallet {{AGENT_WALLET}}. Each transaction above opens on stellar.expert, with the builder wallet as its source.
