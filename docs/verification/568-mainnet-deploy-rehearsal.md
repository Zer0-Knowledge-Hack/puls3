# Mainnet deploy: testnet rehearsal (#568)

Rehearsal on **testnet**, on 2026-12-31, of [the mainnet deploy steps](../operations/mainnet-deploy.md). It used throwaway accounts and keys. The app, the server and `contracts/deployments/testnet.json` do not use these contracts.

**Result:** the three contracts were created with the shared accounts already in charge, with no handover. Two signatures were enough to finish the setup.

## Build

- **Commit:** `96cede61e9739be8ab183439ed13bc01a61d1fe5`, Rust 1.98.1, Stellar CLI 30.1.0
- **Same code on the network:** each WASM was downloaded with `stellar contract fetch`, and its SHA-256 is the one of the local build

| Contract            | Version | Id                                                         | WASM SHA-256                                                       |
| ------------------- | ------- | ---------------------------------------------------------- | ------------------------------------------------------------------ |
| Identity Registry   | 0.2.0   | `CARYLTDHFGUBSBWH3FVKCERSH54DGKSS3PCGCKF5MELMUVU36RUHBT4K` | `99d1f67679547e33e95b84d7ac3fb43fa115114d6646eea0c17d457805441c95` |
| Reputation Registry | 0.1.0   | `CBMHOFML3DUFG3BPFP6XPGP542D2FZTPN5TQV7BO3QIPYDOMYSOSHWBB` | `2973d9f6d67dc80f80ed53800c65f87308403263f7533e0df66a11f40b02deff` |
| Escrow              | 0.3.0   | `CAVTTTSOBA3HDKFY75XGLR5LLLFAXATSGWEWE3VM3FVANQCFY4535H5V` | `a79669f525cde5a3c096033cfed89a08e0c9000b6c89b4919fd88bb0d343035e` |

## Shared accounts

Each account has five signers of weight 1, its initial key at weight 0, and the thresholds 2, 2, 3. One person held the five test keys, so this proves the settings, not the coordination between five people.

| Role                      | Account                                                    |
| ------------------------- | ---------------------------------------------------------- |
| Escrow admin              | `GDLRTAVYOU5YN5NCDR4LI7WFZEZELA72WYG3XCSBC264DRJD7K5CFWYJ` |
| Reputation Registry owner | `GDCM3QROQBAAO72IBPWTH7BXUTBPV7WN5RT6QV2HB74ZQTKLAMKTE6ZG` |
| Identity Registry owner   | `GDTMHGKW2UHZH4IONYS4C5LD5PZQYLPDJP3X7O5MQYWU4OXCLBLRAR7A` |
| Treasury, trusts USDC     | `GDWTXWS37CUS2ASNFEXZQF2EONWDE23I5ZGS5RHUCYXXB2SPBHKR32XM` |

The same five cases ran on each account:

| Case                                   | Signatures        | Result               |
| -------------------------------------- | ----------------- | -------------------- |
| Payment of 1 stroop to itself          | One signer        | Refused, `TxBadAuth` |
| Payment of 1 stroop to itself          | Two signers       | `SUCCESS`            |
| Set the initial key to weight 0        | Two signers       | Refused, `OpBadAuth` |
| Set the initial key to weight 0        | Three signers     | `SUCCESS`            |
| Payment, after the initial key is at 0 | Initial key + one | Refused, `TxBadAuth` |

| Account             | Two signers, ledger 6,535,779                                                                                              | Initial key at 0, ledger 6,535,780                                                                                         |
| ------------------- | -------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| Escrow admin        | [`37e980ce…`](https://stellar.expert/explorer/testnet/tx/37e980ce9f6be833e93895be4679323f6c4128832657abd0ca5bc37675651a2e) | [`fe183802…`](https://stellar.expert/explorer/testnet/tx/fe183802eff1543364a0ee5870b3d275d4be4d56d2a2ebfb646dab6115abe4ff) |
| Reputation Registry | [`f430dba4…`](https://stellar.expert/explorer/testnet/tx/f430dba4b66df6de79ad21f6a696418d1b4ef9f137c885dea19ca41e2a348fe1) | [`19c54457…`](https://stellar.expert/explorer/testnet/tx/19c54457fe1387f84ce61d9a996587e46747601dfe387fc2a9dec5bfbb9748ea) |
| Identity Registry   | [`850ff6f0…`](https://stellar.expert/explorer/testnet/tx/850ff6f033297fff82e4fc16c9707e450772fffbe7fb363074fb81d98e324803) | [`3b73a45a…`](https://stellar.expert/explorer/testnet/tx/3b73a45a88a109b387ac39f1f7ff7c2c121f1d3794dda260a8c590499149c729) |
| Treasury            | [`6e2ae7e7…`](https://stellar.expert/explorer/testnet/tx/6e2ae7e7bf3b27bd404e835f8b85c12be2d2c811333542927554216b1b521d3c) | [`902c5bd0…`](https://stellar.expert/explorer/testnet/tx/902c5bd0250a0f6c57c4506b5f9ccd2a0352d8cd269d910051ce6c11372c0459) |

The deploy below used these thresholds. The proposed mainnet ones, 3, 3, 3, were tried afterwards: see [Three of five](#three-of-five).

## Deploy

| Step                                   | Ledger    | Transaction                                                                                                                | Signed by   | Fee, XLM |
| -------------------------------------- | --------- | -------------------------------------------------------------------------------------------------------------------------- | ----------- | -------- |
| Upload the Reputation Registry         | 6,535,781 | [`437cc3ab…`](https://stellar.expert/explorer/testnet/tx/437cc3abfd4ebd8158b59558699dee413a18019ab21ea4437877223eeb59e95f) | Deployer    | 2.86     |
| Upload the escrow                      | 6,535,783 | [`41343f29…`](https://stellar.expert/explorer/testnet/tx/41343f29c2a5673aa7329c632afa8b438a0339492b68439d70b9db6cd14789eb) | Deployer    | 4.24     |
| Upload the Identity Registry           | 6,535,787 | [`4b03a746…`](https://stellar.expert/explorer/testnet/tx/4b03a7463a02ca53bb84cbb007aac0d56725bba7552f6e71635c3cb2e2bc880f) | Deployer    | 2.37     |
| Create the Identity Registry           | 6,535,792 | [`5a183f2b…`](https://stellar.expert/explorer/testnet/tx/5a183f2b731f4085d9368df31b5c2236b01675fbf9f744434645fdddbaf5b0f2) | Deployer    | 17.94    |
| Create the Reputation Registry         | 6,535,793 | [`51ca8d6d…`](https://stellar.expert/explorer/testnet/tx/51ca8d6d8c52da3d88edc1a40ab78100aed6e62070c317f832fac6c256f0c239) | Deployer    | 21.62    |
| Create the escrow                      | 6,535,796 | [`88689c8c…`](https://stellar.expert/explorer/testnet/tx/88689c8c7c97cb0625a33aac204744660576b921c3e2ae4967481a0a0a203b36) | Deployer    | 32.07    |
| `set_max_job_amount`, 100 USDC         | 6,535,798 | [`cd9fc6b0…`](https://stellar.expert/explorer/testnet/tx/cd9fc6b0783f5dd1bda51c8b60186840466f1702f1bc0e450b27f14be2fe6d26) | Two signers | 0.03     |
| `set_token_allowed`, USDC              | 6,535,799 | [`0c45de98…`](https://stellar.expert/explorer/testnet/tx/0c45de9880c276c1fd585f80f0bdcacc5a38f96a458389447ad71ec257c1795a) | Two signers | 0.02     |
| `register`, agent 0, by a test account | 6,535,800 | [`d0d0e0d4…`](https://stellar.expert/explorer/testnet/tx/d0d0e0d470bf37efcfb7c8a047192c42612c0bd1ceeb780adf8de8edf5819093) | Test agent  | 0.12     |
| Merge the deployer into the treasury   | 6,535,810 | [`c5b44c06…`](https://stellar.expert/explorer/testnet/tx/c5b44c0637d0a224a312ee848ce994145ca497d4cfd95ce4bd2e13e27d6ee771) | Deployer    | —        |

The deployer spent 81.08 XLM. Mainnet can charge a different amount.

## Three of five

On the escrow admin account, after the deploy. It rehearses the [signer amendment](../adr/0019-mainnet-gate-and-accepted-risks.md#amendment-three-of-five-signatures).

| Step                                          | Signatures                    | Result                                                                                                                                                  |
| --------------------------------------------- | ----------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Set the thresholds to 3, 3, 3                 | Four, the high threshold then | `SUCCESS`, ledger 6,535,958, [`0bb90d28…`](https://stellar.expert/explorer/testnet/tx/0bb90d28733a841093a76d23116c7999dcf8859284a116f6a285e05dd92e5db1) |
| Remove the key of a signer, as if it was lost | Two                           | Refused, bad authorization                                                                                                                              |
| Remove the key of a signer, as if it was lost | Three                         | `SUCCESS`, ledger 6,535,960, [`2274db77…`](https://stellar.expert/explorer/testnet/tx/2274db776f0a04f61e506a2929c8dbcec3fcd0ed0dc532ef61aab5a2a1c6427a) |
| Add the new key of that signer                | Three                         | `SUCCESS`, ledger 6,535,961, [`988c4eda…`](https://stellar.expert/explorer/testnet/tx/988c4eda1adbfa551525d4f2dc154509a25d75d283f72812563077d3eba07e5d) |
| `set_approval_window`, same value             | Two                           | Refused, `TxBadAuth`                                                                                                                                    |
| `set_approval_window`, same value             | Three, one with the new key   | `SUCCESS`, ledger 6,535,963, [`e3b7205f…`](https://stellar.expert/explorer/testnet/tx/e3b7205f44f19ba2339c025cf30bba523b605c774570ef85fe40222d5a1ccdaa) |

## Final reads

- **Escrow:** `version` `0.3.0`, `admin` and `treasury` the accounts above, `identity_registry` the new one, `fee_bps` 300, `max_expiry` 2592000, `approval_window` 86400, `max_job_amount` 1000000000 and `is_token_allowed` true for USDC.
- **Identity Registry:** `version` `0.2.0`, `get_owner` the account above, no pending upgrade, one agent.
- **Reputation Registry:** `version` `0.1.0`, `get_owner` the account above, `get_identity_registry` the new one, no pending upgrade.
- **The deployer has no role:** its `set_fee_bps` was refused with contract error 100, and its account no longer exists. One signer alone was refused for `set_max_job_amount` with `TxBadAuth`.

## Not covered

- Signatures from five different people.
- A paid hire on these contracts. The 3% fee was already checked in [#528](528-multisig-accounts.md#treasury-and-3-fee).
- Anything on mainnet.
