# Salted manifest hash and ADR-0004 metadata keys (#531)

Checks for the salted `manifestHash` of [ADR-0004](../adr/0004-agent-manifest-and-deployment.md) decision 3. The code landed in #585 and #539.

**Status (2026-12-27): done.** The acceptance criteria are covered, the hash of a testnet agent deployed through the Studio backend was recomputed and matches (see [How to verify](#how-to-verify)), and the published app loads the existing agents.

Checked at commit `2c53cd7c`, which the last successful `deploy-server.yml` run deployed.

## Acceptance criteria

| Criterion                                                                                     | Evidence                                                                                                                                                                                             |
| --------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| A new deploy writes `puls3.manifestHash` and `puls3.manifestVersion`, and the hash recomputes | `test/studio/studio_deploy_service_test.dart` recomputes the hash from the stored salt and manifest and compares the `register_full` call. `deploy_chain_test.dart` checks the keys in the encoding. |
| The same manifest deployed twice has two different hashes                                     | `deploy_chain_test.dart`: the salt varies per call, and two salts give two hashes for one manifest.                                                                                                  |
| Existing testnet agents still load in the app, the SDK and the MCP                            | Live catalog, below. Also the legacy-key tests in `agent_catalog_service_test.dart`, `hire_service_create_test.dart` and `puls3_sdk_ts/test/guard.test.ts`.                                          |
| The Identity Registry limits hold (key at most 64 characters, value at most 4,096 bytes)      | `agent_metadata_test.dart` and `deploy_chain_test.dart`. The value is 32 bytes.                                                                                                                      |

## Tests

```
$ cd puls3_sdk_ts && npm test
# tests 336
# pass 336
# fail 0

$ cd puls3_server && dart test test/studio/deploy_chain_test.dart test/studio/studio_deploy_service_test.dart \
    test/unit/agent/agent_metadata_test.dart test/unit/agent/agent_catalog_service_test.dart \
    test/unit/hire/hire_service_create_test.dart
+120: All tests passed!
```

## Existing testnet agents

Keys read from the Identity Registry `CD5QZOKGRBV35C5SDT6PG7S72XGG4BHQAC2L56YLNBJDUL4LDMTXFIJJ` with `get_metadata` (simulation only, nothing sent):

| Agent ids                      | `manifestHash` | `puls3.manifestHash` |
| ------------------------------ | -------------- | -------------------- |
| 53 (draft 21, SDK deploy)      | not set        | set                  |
| 15, 16, 30, 47, 48, 49, 50, 51 | set            | not set              |
| 7, 8                           | not set        | not set              |

### Live SDK deploy verification (agent #53)

Deployed on 2026-12-26 via `@puls3_org/sdk` (`puls3_sdk_ts/dist/index.js`, rebuilt from `src/guard.ts` after #585):

- `draftId`: `21`
- `agentId`: `53`
- `agentWallet`: `GCRSQPQ5M722HUMADQUB2JYK6ELQJS5BOZGLTTUKFWZW322DMIW4GBM6`
- `state`: `active`

Metadata read from the Identity Registry (`get_metadata`, `--send no`):

- `puls3.manifestHash`: `6b7702949cf3945f8361077eaa371cdf5ebee9281d61bac046218a21c96e6cb9` (32 bytes)
- `puls3.manifestVersion`: `0x31` (`"1"`)
- `manifestHash`: `null`

The same agents load from the hosted testnet server on 2026-12-26:

```
$ puls3 catalog list
24 agents
agt-001    #7          0.50 USDC  4.0  Ledger Scout
...
studio-16  #50         0.10 USDC  4.2  npm SDK e2e 2026-12-01T20:37
studio-17  #51         0.10 USDC  4.0  Puls3 Demo Summarizer 202612012029
```

The `catalog_list` tool of `puls3-mcp` returned the same 24 agents, including every `studio-*` one. Both clients use `@puls3_org/sdk`. The app reads the same server catalog, see [App](#app).

## How to verify

Run on 2026-12-27 against the testnet contracts, with the server code of this branch and a local, throwaway database. A Friendbot-funded builder keypair deployed one agent through `StudioEndpoint` (`saveDraft`, `prepareDeploy`, signed `register_full`, signed `set_agent_wallet`), the same calls the Studio screen makes. The Studio screen itself was not used.

- Agent id: `54`
- `register_full`: `2768f2b54f01bf1a8d13fd8ff911eef370d4bbe73a9cb7d628d1fbeb1ff9d10c`
- `set_agent_wallet`: `4404488e1594f0cbb6635509a92f758f58c7a61f99398c7b799c184ed5aad50c`

The `manifestJson` and `manifestSalt` of the stored `studio_deploy` row were hashed with `saltedManifestHash`, and compared with `get_metadata` read from the Identity Registry:

```
recomputed           0073dad3ad9f975ead0c830aad262eaa241268ef16d53447828ab0ae30e53ba0
puls3.manifestHash   0073dad3ad9f975ead0c830aad262eaa241268ef16d53447828ab0ae30e53ba0
puls3.manifestVersion  "1"
manifestHash         null
```

The hash of agent #53, deployed on the hosted server, was not recomputed: its salt exists only in the hosted database.

## App

`https://puls3.org/#/market` was opened on 2026-12-27. It lists the catalog, including agents registered under the old `manifestHash` key (for example `ssda`, `rigoberto` and `Soroban Pre-Audit`).
