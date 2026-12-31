# Multisig accounts: testnet rehearsal (#528)

Rehearsal on **testnet** of one account per role, each shared by three signers, following [`admin-multisig.md`](../operations/admin-multisig.md). The app still uses the escrow in `contracts/deployments/testnet.json`; it moves to the new one in [#421](https://github.com/Zer0-Knowledge-Hack/puls3/issues/421).

**Status (2026-12-31): done.** The accounts hold their roles, the initial key of each one is disabled, and the reads at the end return the multisig addresses.

## Accounts

| Role                      | Account                                                                                                                                                                |
| ------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Escrow admin              | [`GCAHEFKZTCMO35T7PM63VUAG2LC3DSPTEBUD2MONSPMP4TH3HKTY6IWU`](https://stellar.expert/explorer/testnet/account/GCAHEFKZTCMO35T7PM63VUAG2LC3DSPTEBUD2MONSPMP4TH3HKTY6IWU) |
| Reputation Registry owner | [`GBEUMBZLCSS2QDORC4V6FZVSSYOAHGEZ7NO3CIEHJZHRUXE4LZKC4ISK`](https://stellar.expert/explorer/testnet/account/GBEUMBZLCSS2QDORC4V6FZVSSYOAHGEZ7NO3CIEHJZHRUXE4LZKC4ISK) |
| Identity Registry owner   | [`GCMNO5UW7G35IO4P6YYFRJXRTRPKAKGEIRQGU6JIFVFM3YQN4J4DKQIX`](https://stellar.expert/explorer/testnet/account/GCMNO5UW7G35IO4P6YYFRJXRTRPKAKGEIRQGU6JIFVFM3YQN4J4DKQIX) |
| Treasury                  | [`GC3Q464D4ZJZRRAMWKCAJ457KOZJYPASMURNTAGOXOSBPM3L6Z7OUPEW`](https://stellar.expert/explorer/testnet/account/GC3Q464D4ZJZRRAMWKCAJ457KOZJYPASMURNTAGOXOSBPM3L6Z7OUPEW) |

The four accounts have the same signers, each with weight 1:

| Signer          | Address                                                    |
| --------------- | ---------------------------------------------------------- |
| Pericena        | `GBO5TA557DBHBNCXHQAWLV2BBLHRULWKQVCY2KQYAG2G6N4K4HKFP2KK` |
| TOMOKI977       | `GCXMXKKODBLJDRUEZLYTGMFSPT5O4CWVVZYTAA3GHYQZ7QOADBLJJOPU` |
| moises-cisneros | `GABKNX5HWXUYTWF6ORIKYO2NHTAPJ67OIF46TPP2IEMVGWXGBQXIHF5H` |

- **Thresholds:** low 2, medium 2, high 3.
- **Initial key of each account:** weight 0 since 2026-12-31: see [Initial keys disabled](#initial-keys-disabled).
- moises-cisneros's address is also the test client of the demo hires. That is accepted on testnet only; on mainnet each signer needs a key used for nothing else.

## Escrow 0.3.0

- **Contract:** [`CCFZ6NLPBVZ3NVJLN2S5UFCU6Z5WUR6DUAUGGKEFUL6VUNQ5QGA553ZO`](https://stellar.expert/explorer/testnet/contract/CCFZ6NLPBVZ3NVJLN2S5UFCU6Z5WUR6DUAUGGKEFUL6VUNQ5QGA553ZO)
- **Commit of the build:** `8bbbaf7c33e5df3f775472399952865c2b425b32`, Rust 1.98.1, Stellar CLI 30.1.0
- **WASM SHA-256:** `d212ce3c696bc98ba4ce94e51a1744129f9fdbcf8b17bbae8c003c442d6da11d`, the same as the code fetched from the network

The admin account deployed it while it still signed alone, so no `set_admin` was needed.

| Step                           | Ledger    | Transaction                                                                                                                | Signatures | Result    |
| ------------------------------ | --------- | -------------------------------------------------------------------------------------------------------------------------- | ---------- | --------- |
| Upload the WASM                | 6,426,064 | [`5754fb87…`](https://stellar.expert/explorer/testnet/tx/5754fb8703c6c68e8d3f13fc6ce2ba06ad44e48d7b631efcff2210b7c6cabfc7) | 1          | `SUCCESS` |
| Create the contract            | 6,426,065 | [`991f0e8f…`](https://stellar.expert/explorer/testnet/tx/991f0e8f7e67fe26c2af724c9adb796c3270d01d80c9da58bfdf351cc5362a85) | 1          | `SUCCESS` |
| `set_max_job_amount`, 100 USDC | 6,426,067 | [`9ddae117…`](https://stellar.expert/explorer/testnet/tx/9ddae11702b6c2259a95f1c7450b823a90355473a34687af259066a45d384597) | 1          | `SUCCESS` |
| `set_token_allowed`, USDC      | 6,426,069 | [`284fb245…`](https://stellar.expert/explorer/testnet/tx/284fb245800f59e4cf7b4310c0897e8c1062a7987a731055fb5f1d5e45574608) | 1          | `SUCCESS` |

Reads right after the deploy: `version` `0.3.0`, `admin` the account above, `fee_bps` 0, `treasury` null, `approval_window` 86400, `max_job_amount` 1000000000, `is_token_allowed` true.

The treasury and the fee were set later: see [Treasury and 3% fee](#treasury-and-3-fee).

## Signers and thresholds

### Escrow admin

| Step                   | Ledger    | Transaction                                                                                                                | Signatures | Result    |
| ---------------------- | --------- | -------------------------------------------------------------------------------------------------------------------------- | ---------- | --------- |
| Add Pericena           | 6,426,072 | [`4c50224a…`](https://stellar.expert/explorer/testnet/tx/4c50224aad9f1bbbbf43e7bea00217a9a1c2dac94d261a9dc67db0b147be0a28) | 1          | `SUCCESS` |
| Add TOMOKI977          | 6,426,073 | [`21ed9f29…`](https://stellar.expert/explorer/testnet/tx/21ed9f29fd5a8ee1e9b3006ba3397413d3f1b4fa71fc65a5ba79d3c7cb66eff2) | 1          | `SUCCESS` |
| Add moises-cisneros    | 6,426,074 | [`1543a2e4…`](https://stellar.expert/explorer/testnet/tx/1543a2e48454eadc0d8a90a3b03205c09a6a115fa6721c478925166fc55324f7) | 1          | `SUCCESS` |
| Set thresholds 2, 2, 3 | 6,426,075 | [`d0e2dc71…`](https://stellar.expert/explorer/testnet/tx/d0e2dc71bd9c69206301eadd3fc48e290a5a5b3a6432335a25b4cad55fd5a8fb) | 1          | `SUCCESS` |

### Reputation Registry owner

| Step                   | Ledger    | Transaction                                                                                                                | Signatures | Result    |
| ---------------------- | --------- | -------------------------------------------------------------------------------------------------------------------------- | ---------- | --------- |
| Add Pericena           | 6,426,072 | [`328b4187…`](https://stellar.expert/explorer/testnet/tx/328b418736ee0ebcb00551470076fc4d1d1c30720cac8543533be24f3a49eebe) | 1          | `SUCCESS` |
| Add TOMOKI977          | 6,426,073 | [`a1d3fa5e…`](https://stellar.expert/explorer/testnet/tx/a1d3fa5e80022fb93f03f0128a8205f2ae5578357c8c3d196aebb08534c1d1dc) | 1          | `SUCCESS` |
| Add moises-cisneros    | 6,426,074 | [`2c3966f0…`](https://stellar.expert/explorer/testnet/tx/2c3966f03d852a85c141965e7c6914f78b7a1b730991b8e720652db699760386) | 1          | `SUCCESS` |
| Set thresholds 2, 2, 3 | 6,426,075 | [`2c019008…`](https://stellar.expert/explorer/testnet/tx/2c019008d4de5523c21d5e9917b5221ab4a324c8be910aff5ed6c6c5f7a737ac) | 1          | `SUCCESS` |

### Identity Registry owner

| Step                   | Ledger    | Transaction                                                                                                                | Signatures | Result    |
| ---------------------- | --------- | -------------------------------------------------------------------------------------------------------------------------- | ---------- | --------- |
| Add Pericena           | 6,426,072 | [`b613cc8b…`](https://stellar.expert/explorer/testnet/tx/b613cc8bdfdb58644a8f01a9010a5ffc6cbc3f5e8b2d649da7a2d96c5e89fa1b) | 1          | `SUCCESS` |
| Add TOMOKI977          | 6,426,073 | [`5d237b8f…`](https://stellar.expert/explorer/testnet/tx/5d237b8ff99cd5d8796176aad158ee2485e0f93d4c39d7740ce58c408e75fa27) | 1          | `SUCCESS` |
| Add moises-cisneros    | 6,426,074 | [`ec856125…`](https://stellar.expert/explorer/testnet/tx/ec8561259ef55a81c10495c61837d2df360eef70a2b9b0b921854834818f23d2) | 1          | `SUCCESS` |
| Set thresholds 2, 2, 3 | 6,426,075 | [`2c5d5e16…`](https://stellar.expert/explorer/testnet/tx/2c5d5e16f9ffa31a7e33be143a103aa243fdc5ae7b9cf53820e618987180971f) | 1          | `SUCCESS` |

### Treasury

It receives the platform fee, so it also trusts the USDC that the escrow accepts.

| Step                   | Ledger    | Transaction                                                                                                                | Signatures | Result    |
| ---------------------- | --------- | -------------------------------------------------------------------------------------------------------------------------- | ---------- | --------- |
| Trust USDC             | 6,426,751 | [`c2f37401…`](https://stellar.expert/explorer/testnet/tx/c2f3740179ab06dafa01b461446f6bdc60f4c23b00e10ca9a3ea027571a59774) | 1          | `SUCCESS` |
| Add Pericena           | 6,426,752 | [`2bc8dd9b…`](https://stellar.expert/explorer/testnet/tx/2bc8dd9b0ea4fa0b9ee9675625f7fabcffd468abe6b6a31a38a3ae95497963e8) | 1          | `SUCCESS` |
| Add TOMOKI977          | 6,426,753 | [`e7fa6195…`](https://stellar.expert/explorer/testnet/tx/e7fa6195abccc87aab9357b0b2664ba47f110385a92a4a07d10fe10e45f90ab6) | 1          | `SUCCESS` |
| Add moises-cisneros    | 6,426,754 | [`4d824851…`](https://stellar.expert/explorer/testnet/tx/4d82485164616d02dcf950eecd22108fa482ae09d0290fc641b4a9e48c24425d) | 1          | `SUCCESS` |
| Set thresholds 2, 2, 3 | 6,426,755 | [`a4abd46c…`](https://stellar.expert/explorer/testnet/tx/a4abd46c9fc7d557322364a034a3ce2e5ff52249dd2d887223dd4a25cc3bd9c9) | 1          | `SUCCESS` |

## One signature is refused, two are accepted

Both cases call `set_approval_window` with its current value, 86400, so nothing changes.

| Signatures                    | Result                                                                                                                                                  |
| ----------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- |
| TOMOKI977                     | Refused by the network with `TxBadAuth`, so there is no transaction to link                                                                             |
| TOMOKI977 and moises-cisneros | `SUCCESS`, ledger 6,426,174, [`72f26baa…`](https://stellar.expert/explorer/testnet/tx/72f26baa81f32b1d888a543f687af890878bab0bbe58f1f24c66590bec12f60b) |

## Reputation Registry handover

The registry is [`CBJZYEJ5DS7TDLA2ECRAW3ICQIYAOMTCQ5QSY7PYJ5PJ2W5EAHPBP5Q4`](https://stellar.expert/explorer/testnet/contract/CBJZYEJ5DS7TDLA2ECRAW3ICQIYAOMTCQ5QSY7PYJ5PJ2W5EAHPBP5Q4), the one the app uses. Only its owner changed.

| Step                                              | Ledger    | Transaction                                                                                                                | Signed by                     | Result    |
| ------------------------------------------------- | --------- | -------------------------------------------------------------------------------------------------------------------------- | ----------------------------- | --------- |
| `transfer_ownership`, open until ledger 6,480,000 | 6,426,435 | [`2ab804ff…`](https://stellar.expert/explorer/testnet/tx/2ab804ff63429c339568cd3855d714a5c87322bcc740f77d82c76ea3317c334f) | The previous owner, `GAFUY…`  | `SUCCESS` |
| `accept_ownership`                                | 6,426,478 | [`6dccdb12…`](https://stellar.expert/explorer/testnet/tx/6dccdb12082978b563054ea22160bdf0b017e1c37910773734f73ffc92ce8ab9) | TOMOKI977 and moises-cisneros | `SUCCESS` |

`get_owner` returned `GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY` before, and returns `GBEUMBZLCSS2QDORC4V6FZVSSYOAHGEZ7NO3CIEHJZHRUXE4LZKC4ISK` now.

## Treasury and 3% fee

[ADR-0019](../adr/0019-mainnet-gate-and-accepted-risks.md) asks to rehearse the 3% fee with a treasury account.

| Step                                 | Ledger    | Transaction                                                                                                                | Signed by                     | Result    |
| ------------------------------------ | --------- | -------------------------------------------------------------------------------------------------------------------------- | ----------------------------- | --------- |
| `set_treasury`, the treasury account | 6,427,143 | [`1863c95b…`](https://stellar.expert/explorer/testnet/tx/1863c95b9abd7cb43afea9b2c1d962513a3a9ca560a72dad297395c4591e043c) | TOMOKI977 and moises-cisneros | `SUCCESS` |
| `set_fee_bps`, 300                   | 6,427,274 | [`faf67d4f…`](https://stellar.expert/explorer/testnet/tx/faf67d4ff22475a559585e8d3f374df23402c9fe60c8672461a2977f29d9e36c) | TOMOKI977 and moises-cisneros | `SUCCESS` |

`treasury` now returns the treasury account and `fee_bps` returns 300.

### A hire that pays the fee

One hire of 1 USDC, called directly on the escrow with two test accounts: the client `GCJOMHOLKJJUMFCBC56ZIZTINBAFARFQIWNM4MA4GJ6RJZQI4KH3RIB3` and the agent `GA2KYM75B7AFKDBXXDJCP4PIY6CEE2VLDB6YUB3HF7D62XCMLK4IS632`. The agent has no metadata, so the app's catalog skips it.

| Step                                 | Ledger    | Transaction                                                                                                                | Signed by | Result    |
| ------------------------------------ | --------- | -------------------------------------------------------------------------------------------------------------------------- | --------- | --------- |
| `register`, agent id 52              | 6,427,563 | [`dc63b9de…`](https://stellar.expert/explorer/testnet/tx/dc63b9def18f491bc16f42ba2e0fbd5503a856ac9f4ce0dc4ebfde7dddb6b974) | Agent     | `SUCCESS` |
| `create_job`, 1 USDC, job 1          | 6,427,565 | [`8b8f3aa0…`](https://stellar.expert/explorer/testnet/tx/8b8f3aa0ffe23c31462ce1c7678b09a5a8e6172dacf132c1c884edccd1dea367) | Client    | `SUCCESS` |
| `fund`, accepting a fee of up to 300 | 6,427,566 | [`88544066…`](https://stellar.expert/explorer/testnet/tx/885440669dec8eca2f817ac23ab691499774a9c25278c27c43b73ff6babeb718) | Client    | `SUCCESS` |
| `submit`                             | 6,427,568 | [`9c366b92…`](https://stellar.expert/explorer/testnet/tx/9c366b92a026c3f2523a98ec29cfb55a27eac4597c7ec8f4a895f70dc5460d21) | Agent     | `SUCCESS` |
| `complete`                           | 6,427,569 | [`9a90a187…`](https://stellar.expert/explorer/testnet/tx/9a90a187c2b47d484969d902a0c7608ca4fa46527112f91e9e0eeaca5da74584) | Client    | `SUCCESS` |

| USDC balance | Before | Funded | After `complete` |
| ------------ | ------ | ------ | ---------------- |
| Client       | 19.10  | 18.10  | 18.10            |
| Agent        | 0.00   | 0.00   | 0.97             |
| Treasury     | 0.00   | 0.00   | 0.03             |

## Identity Registry handover

The Identity Registry that the app uses cannot take part: its deployed build has no function to read or change its owner. The handover ran on the [#527 test registry](527-identity-registry-upgrade.md), [`CD6U5GRGS2GE5WKCTFJ3RIRPWNUE2TE2S7PAJB4HJAWGNCP5JUALPAP3`](https://stellar.expert/explorer/testnet/contract/CD6U5GRGS2GE5WKCTFJ3RIRPWNUE2TE2S7PAJB4HJAWGNCP5JUALPAP3), after its upgrade.

| Step                                              | Ledger    | Transaction                                                                                                                | Signed by                     | Result    |
| ------------------------------------------------- | --------- | -------------------------------------------------------------------------------------------------------------------------- | ----------------------------- | --------- |
| `transfer_ownership`, open until ledger 6,550,000 | 6,430,903 | [`7631899c…`](https://stellar.expert/explorer/testnet/tx/7631899cbc3156a2959e2eac75dd01fedcc7b6b1a98de7e6f5945044030423ea) | The previous owner, `GCJZR…`  | `SUCCESS` |
| `accept_ownership`                                | 6,475,335 | [`91f54a1c…`](https://stellar.expert/explorer/testnet/tx/91f54a1c119ab3d2f7f9fae5f6f3bebf6c87566a3f96a801fd9680ba59efe9b0) | TOMOKI977 and moises-cisneros | `SUCCESS` |

## Escrow admin handover

A throwaway escrow 0.3.0, [`CAQEXLHFQSZ72O5XQJZEZZHC3GBCOQMLFTKERQHI6I6E5U7F37BAGVYW`](https://stellar.expert/explorer/testnet/contract/CAQEXLHFQSZ72O5XQJZEZZHC3GBCOQMLFTKERQHI6I6E5U7F37BAGVYW), was deployed from a throwaway identity, `GDLRBAN7…`, from the same WASM as the one above. The app does not use it.

| Step           | Ledger    | Transaction                                                                                                                | Signed by                     | Result    |
| -------------- | --------- | -------------------------------------------------------------------------------------------------------------------------- | ----------------------------- | --------- |
| Deploy         | 6,540,401 | [`447821b7…`](https://stellar.expert/explorer/testnet/tx/447821b76ce4a1283b11ed17c3ab90b442cc49836876bd3b5bbbce6ed3732050) | The throwaway identity        | `SUCCESS` |
| `set_admin`    | 6,540,403 | [`50237043…`](https://stellar.expert/explorer/testnet/tx/50237043dbb17097e9ee2ac075980fde2dcc58fb249ba747244fcbae9fa2105f) | The throwaway identity        | `SUCCESS` |
| `accept_admin` | 6,542,303 | [`514501bb…`](https://stellar.expert/explorer/testnet/tx/514501bb97af0601c4cf5aee5ddf64bc3da1afb4922f17610fc2051b7459be72) | TOMOKI977 and moises-cisneros | `SUCCESS` |

`admin` returns the escrow admin account and `pending_admin` returns null, so the deployer has no role.

## Initial keys disabled

One transaction sets the master weight of the four accounts to 0. It changes signers, so it needs the high threshold.

| Step                      | Ledger    | Transaction                                                                                                                | Signed by                               | Result    |
| ------------------------- | --------- | -------------------------------------------------------------------------------------------------------------------------- | --------------------------------------- | --------- |
| `set_options`, four times | 6,540,064 | [`9826d7ce…`](https://stellar.expert/explorer/testnet/tx/9826d7ce9579cf7d4a4e076a8705056a497831d53660638d3dbdbf7d78e5c5fc) | Pericena, TOMOKI977 and moises-cisneros | `SUCCESS` |

Each account now has three signers of weight 1. Changing them needs all three, so losing one key means they can never be changed. Add signers before anyone replaces a key.

## Checks at the end

Read on 2026-12-31, after the last transaction:

| Read                                   | Result                                |
| -------------------------------------- | ------------------------------------- |
| `admin` of escrow 0.3.0                | The escrow admin account              |
| `get_owner` of the Reputation Registry | The Reputation Registry owner account |
| `get_owner` of the #527 test registry  | The Identity Registry owner account   |
| Signers of the four accounts           | Initial key at 0, three signers at 1  |
| Thresholds of the four accounts        | Low 2, medium 2, high 3               |

- **Deployers:** the escrow was deployed by the initial key of its admin account, now at weight 0. The deployers of the Reputation Registry and the #527 test registry are not signers of any account.
- **Payees:** none of the four accounts is the wallet of any agent: `get_agent_wallet` was read for the 60 agents (ids 0 to 59) of the registry that the app uses, and for the agent of the #527 test registry.
- **`set_admin`:** the accounts above did not need it, because the escrow was deployed with its admin account. The handover is rehearsed on a throwaway escrow: see [Escrow admin handover](#escrow-admin-handover).

## Check it again

These reads need no key. `<any-identity>` is a Stellar CLI identity or a `G…` address:

```bash
ESCROW=CCFZ6NLPBVZ3NVJLN2S5UFCU6Z5WUR6DUAUGGKEFUL6VUNQ5QGA553ZO
stellar contract invoke --id $ESCROW --network testnet --source-account <any-identity> --send=no -- version
stellar contract invoke --id $ESCROW --network testnet --source-account <any-identity> --send=no -- admin
stellar contract fetch --id $ESCROW --network testnet | sha256sum
stellar contract invoke --id CBJZYEJ5DS7TDLA2ECRAW3ICQIYAOMTCQ5QSY7PYJ5PJ2W5EAHPBP5Q4 --network testnet --source-account <any-identity> --send=no -- get_owner
stellar contract invoke --id CD6U5GRGS2GE5WKCTFJ3RIRPWNUE2TE2S7PAJB4HJAWGNCP5JUALPAP3 --network testnet --source-account <any-identity> --send=no -- get_owner
curl -s https://horizon-testnet.stellar.org/accounts/GCAHEFKZTCMO35T7PM63VUAG2LC3DSPTEBUD2MONSPMP4TH3HKTY6IWU | jq '{thresholds, signers}'
```

## Deployment record for #421

The deploy script's `escrow` entry, kept here because `puls3_sdk_ts` tests pin the contracts of `testnet.json`. #421 copies it there when the app and the SDK move, instead of deploying again. It shows the constructor values: the treasury and the fee were set afterwards, so #421 also records those two calls:

```json
{
  "contract_id": "CCFZ6NLPBVZ3NVJLN2S5UFCU6Z5WUR6DUAUGGKEFUL6VUNQ5QGA553ZO",
  "wasm_hash_sha256": "d212ce3c696bc98ba4ce94e51a1744129f9fdbcf8b17bbae8c003c442d6da11d",
  "crate_version": "0.3.0",
  "git_commit": "8bbbaf7c33e5df3f775472399952865c2b425b32",
  "deploy_tx": "5754fb8703c6c68e8d3f13fc6ce2ba06ad44e48d7b631efcff2210b7c6cabfc7",
  "deployed_at_utc": "2026-12-24T23:13:07Z",
  "constructor": {
    "admin": "GCAHEFKZTCMO35T7PM63VUAG2LC3DSPTEBUD2MONSPMP4TH3HKTY6IWU",
    "identity_registry": "CD5QZOKGRBV35C5SDT6PG7S72XGG4BHQAC2L56YLNBJDUL4LDMTXFIJJ",
    "treasury": null,
    "fee_bps": 0,
    "max_expiry": 2592000,
    "approval_window": 86400
  },
  "allowed_tokens": [
    {
      "asset": "USDC:GBBD47IF6LWK7P7MDEVSCWR7DPUWV3NY3DTQEVFL4NAT4AQH3ZLLFLA5",
      "sac_id": "CBIELTK6YBZJU5UP2WWQEUCYKLPU6AUNZ2BQ4WWFEIE3USCIHMXQDAMA",
      "tx": "284fb245800f59e4cf7b4310c0897e8c1062a7987a731055fb5f1d5e45574608",
      "max_job_amount": "1000000000",
      "max_job_amount_tx": "9ddae11702b6c2259a95f1c7450b823a90355473a34687af259066a45d384597"
    }
  ]
}
```
