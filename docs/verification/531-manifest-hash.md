# Salted manifest hash and ADR-0004 metadata keys (#531)

Checks for the salted `manifestHash` of [ADR-0004](../adr/0004-agent-manifest-and-deployment.md) decision 3. The code landed in #585 and #539.

**Status (2026-12-26): the acceptance criteria are covered and a live testnet agent (#53) carries the new keys.** The hash of #53 has not been recomputed (its inputs are only in the hosted server database), see [Pending](#pending).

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

The `catalog_list` tool of `puls3-mcp` returned the same 24 agents, including every `studio-*` one. Both clients use `@puls3_org/sdk`. The app reads the same server catalog; it was not opened for this check.

## Pending

The "How to verify" step of #531 is **not done**: the hash of agent #53 has not been recomputed, so no match is claimed. #53 was deployed through the SDK, not from the Studio UI.

Attempted on 2026-12-27 with public read paths only:

- `get_metadata` for `puls3.manifestHash` of agent 53 returns `6b7702949cf3945f8361077eaa371cdf5ebee9281d61bac046218a21c96e6cb9`, the value above.
- `GET https://puls3-hub-on-stellar.serverpod.space/registry/<that hash>` returns HTTP 200 with the public registration file. It has no system prompt and no salt, by design (ADR-0004), so it is not enough to recompute the hash.

Both inputs, `manifestSalt` and `manifestJson`, exist only in the hosted server database: the `studio_deploy` row with `draftId = 21`, or the latest `studio_agent_version` row for `registryAgentId = 53` if there is one. Someone with read access to that database has to run the repository code on them and compare the result with the on-chain value:

```dart
final manifest = AgentManifestDraft.fromJson(jsonDecode(manifestJson))
    .validate(studioServerModelPolicy, ManifestVersion.first); // or the row's version
final hash = saltedManifestHash(manifest, decodeManifestSalt(manifestSalt));
```

Only the resulting hash should be published, never the salt or the prompt.

Opening the app UI directly against the hosted catalog was not performed either.
