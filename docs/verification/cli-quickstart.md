# Verifying the CLI quickstart on testnet

[Issue #445](https://github.com/Zer0-Knowledge-Hack/puls3/issues/445) asks for one run of the [CLI quickstart](../cli/quickstart.md), from a manifest to an `active` agent on testnet, with only the commands in the guide. The same run is criterion 5 of [#444](https://github.com/Zer0-Knowledge-Hack/puls3/issues/444). This page records that run and how to re-check it without a secret. It holds no token and no secret key.

## Run summary

|                |                                                                                                                                                                                                                                       |
| -------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Date           | 2026-12-01, 06:36–06:39 UTC                                                                                                                                                                                                           |
| CLI            | `puls3_cli_ts` at `7320cb3`, on the branch of #470 (`keys` and `--key`). Its `puls3_cli_ts/src` and `puls3_sdk_ts/src` are identical to `main` at `6dfcbe3`, where #470 merged                                                        |
| Network        | Stellar testnet                                                                                                                                                                                                                       |
| Server         | `https://puls3-hub-on-stellar.api.serverpod.space`                                                                                                                                                                                    |
| Builder wallet | [`GD4HLPLSN23PYKI774FPJUFTFWBW65A55VY7K7ZM6CG7MZ2NEFYIE365`](https://stellar.expert/explorer/testnet/account/GD4HLPLSN23PYKI774FPJUFTFWBW65A55VY7K7ZM6CG7MZ2NEFYIE365), made by `puls3 keys create --testnet` and funded by Friendbot |
| Credentials    | One saved key (`--key quickstart`). No app session and no hand-copied key                                                                                                                                                             |
| Manifest       | [`puls3_cli_ts/example/quickstart_summarizer.json`](../../puls3_cli_ts/example/quickstart_summarizer.json)                                                                                                                            |
| Draft          | 13                                                                                                                                                                                                                                    |
| Agent          | CLI Quickstart Summarizer (`studio-13`, registry id 48)                                                                                                                                                                               |
| Agent wallet   | [`GAXYL5YNEHLUDIY7FUDRDMJ2IMNFMUPIGSANBAQUZ2IUGUMY3OVJBNU4`](https://stellar.expert/explorer/testnet/account/GAXYL5YNEHLUDIY7FUDRDMJ2IMNFMUPIGSANBAQUZ2IUGUMY3OVJBNU4) (custodied by the server)                                      |

## Transactions signed by the builder's key

`studio deploy` printed one hash: the `register_full` the builder's key signed after the SDK checked it. The wallet authorization is an authorization entry the key signs, and the server submits its transaction, so the CLI lists no hash for it.

| Step                                | Transaction                                                                                                                                                                       | Checked on Horizon                                                                               |
| ----------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| `register_full` (identity registry) | [`b650b8f4bcc791b5e422b55bc23e94a9f64b0b54267e456a2938e228e985c57e`](https://stellar.expert/explorer/testnet/tx/b650b8f4bcc791b5e422b55bc23e94a9f64b0b54267e456a2938e228e985c57e) | `successful: true`, ledger 6016689, 2026-12-01T06:38:11Z, source the builder wallet, 1 operation |

## The run

The commands and outputs are the ones in the [quickstart](../cli/quickstart.md), steps 2 to 7. Two details differ from a builder's own run:

- **The key file path.** The run kept its key in a temporary directory (`PULS3_KEYS_DIR`); a builder's key goes to `~/.config/puls3/keys/` (`%APPDATA%\puls3\keys\` on Windows).
- **The catalog's refresh.** The first `catalog list`, a few seconds after `active`, still showed 20 agents, and `catalog get studio-13` answered `NotFound`. A minute later it listed 21 agents, with `studio-13  #48  0.10 USDC  4.0  CLI Quickstart Summarizer`.

Earlier attempts the same day left drafts 10, 11 and 12 unused. They mixed the CLI session of one wallet with the key of another, which the CLI refused before signing (`WalletMismatch`); that is what #468 fixes. They are not part of this run.

## Re-check it without a secret

```bash
export PULS3_API_URL=https://puls3-hub-on-stellar.api.serverpod.space/
puls3 catalog get studio-13
```

It prints the agent with registry id 48 and wallet `GAXYL5YNEHLUDIY7FUDRDMJ2IMNFMUPIGSANBAQUZ2IUGUMY3OVJBNU4`. The `register_full` transaction above opens on stellar.expert with the builder wallet as its source:

```bash
curl -s https://horizon-testnet.stellar.org/transactions/b650b8f4bcc791b5e422b55bc23e94a9f64b0b54267e456a2938e228e985c57e
```
