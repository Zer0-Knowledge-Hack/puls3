# Salted manifest hash and ADR-0004 metadata keys (#531)

Checks for the salted `manifestHash` of [ADR-0004](../adr/0004-agent-manifest-and-deployment.md) decision 3. The code landed in #585 and #539.

**Status (2026-12-26): the acceptance criteria are covered; one manual check is pending.** No agent has been deployed to testnet with the new keys yet, see [Pending](#pending).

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
| 15, 16, 30, 47, 48, 49, 50, 51 | set            | not set              |
| 7, 8                           | not set        | not set              |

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

The manual check of #531: deploy a test agent from the Studio on testnet, read `puls3.manifestHash` from the Identity Registry, and recompute it from the stored salt and manifest. It needs a wallet signature and read access to the server database.
