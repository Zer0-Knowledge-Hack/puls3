# The escrow admin: a multisig account the dev team shares

From escrow 0.2.0 on (#421), the escrow admin is `puls3-admin`, a Stellar account that no one person controls. Each developer adds **their own key** as a signer. **Any two of them** can run an admin operation, and **three** are needed to change who the signers are. Two signatures are also enough to hand the escrow admin role to another address (`set_admin` is an admin operation), so the protection against a takeover is two keys, not three.

**On mainnet every operation needs three of the five signers** ([ADR-0019](../adr/0019-mainnet-gate-and-accepted-risks.md#amendment-three-of-five-signatures)). The numbers below are the ones of testnet, unless they say mainnet.

The goal is that no single person is a bottleneck or a single point of failure: if someone is away, two others can still act, and one leaked key is not enough to change the escrow.

## Why this works with the escrow as it is

Every admin function of the escrow (`set_token_allowed`, `set_max_job_amount`, `set_fee_bps`, `set_treasury`, `set_max_expiry`, `set_approval_window`, `propose_identity_registry`, `cancel_identity_registry`, `execute_identity_registry` and `set_admin`) goes through `require_admin`, which calls `caller.require_auth()` (`contracts/contracts/escrow/src/lib.rs`). For a `G…` account, Soroban checks the account's own signers against its **medium threshold** ([Stellar docs, authorization](https://developers.stellar.org/docs/learn/fundamentals/contract-development/authorization)). So no contract change is needed: the admin address is just a multisig account.

This was rehearsed on testnet on 2026-11-30, with a throwaway escrow 0.2.0 (`CBQGG3JEU6F7LM3NVVIJMRYRIJA3TWC4534YNHZ4AHZGQB2ZWGB7KY2U`) whose admin had two signers, a medium threshold of 2 and a master weight of 0. Each case called `set_approval_window`:

| Signatures                 | Result                                                                           | `approval_window` after |
| -------------------------- | -------------------------------------------------------------------------------- | ----------------------- |
| Master key only (weight 0) | `TxBadAuth`                                                                      | 86400 (unchanged)       |
| One signer                 | `TxFailed([OpBadAuth])`                                                          | 86400 (unchanged)       |
| Two signers                | `SUCCESS`, tx `bc1082ea86c7c2ba4c1216692f29087c07678815aadf6cec25dd09dc2f931059` | 90000                   |

The rehearsal proved the thresholds, not the setup order. The order in "Set up the account" (signers checked and proven before the master key is disabled) came out of the review of #448, and was not part of that run.

## The account settings

| Setting           | Value                           | Effect                                                                                                                                                       |
| ----------------- | ------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Signers           | One key per developer, weight 1 | Each developer signs with their own key and never shares it                                                                                                  |
| Master key weight | 0                               | The account's own secret can no longer sign. It is discarded after setup, and nobody keeps it                                                                |
| Low threshold     | 2                               | Low operations (for example bump sequence) also need two signatures                                                                                          |
| Medium threshold  | 2                               | Every escrow admin call, payments and contract calls. This includes `set_admin`: two signers can propose a new admin address and have it call `accept_admin` |
| High threshold    | 3                               | Adding or removing a signer, changing the thresholds, merging the account. It protects the account's signers, not the escrow admin role                      |

On mainnet the three thresholds are 3, so the escrow can still be administered while two of the five are away, and two leaked keys are not enough for anything.

With five developers and the testnet thresholds, the escrow can still be administered while three of them are away. A signer can only be added or removed while three are available.

**On mainnet, the five maintainers are signers.** Never go below four. The high threshold needs three signers who still hold their keys. With exactly three, one lost key means the signers can never be changed again, and with fewer working keys than the medium threshold no admin call can pass, `set_admin` included. The escrow has no upgrade function, so nothing on chain can recover from that. Five developers leave a margin of two.

The [testnet rehearsal](../verification/528-multisig-accounts.md) runs with three signers (#528), a risk accepted on testnet only.

## Your signer key

Each developer creates their key once, on their own machine:

```bash
stellar keys generate puls3-dev-<your-github-login> --network testnet
stellar keys address puls3-dev-<your-github-login>
```

Share **only the public `G…` address** (in #421, or the issue that asks for it). Never share the secret, never put it in the repository, a `.env` file, a server password or a chat. Back it up the way you back up your own wallet. Losing it costs the team one signer, not the account, and the others can replace it (see "Change the signers"), as long as at least three signers with working keys remain.

### Your mainnet key

Each signer creates a **new key, used only to sign for these accounts** and backed up. A testnet signer key, or an account that already has another use, is not accepted. The maintainers agree in private how the keys are stored.

## Set up the account (once)

One maintainer runs the setup. The account's address never changes, so the escrow can be deployed while the account still has a single signer, and the account becomes multisig afterwards. No `set_admin` is needed.

**Before you start:** on mainnet, the five maintainers have shared their public `G…` address. On testnet, three are enough to start. Each signer must be a key someone actually holds: a wrong or lost address set here can lock the admin for good (see "The account settings"). The master key is disabled only in the last step, after the signers have proved they can sign.

1. **Create and fund the account:**

   ```bash
   stellar keys generate puls3-admin --network testnet --fund
   stellar keys address puls3-admin
   ```

2. **Deploy the escrow with it as admin**, while it still signs alone. The deploy script builds the WASM from a clean `HEAD` with its [build provenance](../../contracts/README.md#build-provenance) meta. If the default toolchain is one the Stellar CLI refuses (it refuses Rust 1.91.0), build with 1.98.1 and pass the WASM in. It must carry the same SEP-55 meta, or the script stops:

   ```bash
   rustup toolchain install 1.98.1 --target wasm32v1-none   # once
   COMMIT="$(git rev-parse HEAD)"   # a clean, pushed commit
   (cd contracts && rustup run 1.98.1 stellar contract build --package escrow \
     --meta source_repo=github:Zer0-Knowledge-Hack/puls3 --meta revision="$COMMIT")
   ESCROW_WASM=contracts/target/wasm32v1-none/release/escrow.wasm \
     scripts/deploy-escrow-testnet.sh --redeploy puls3-admin
   ```

   The script also allow-lists USDC, which needs the admin's signature, so it must run before step 3. Then tag the commit as the script prints.

3. **Add every signer, one per transaction.** The CLI takes one signer per `set-options`. The thresholds are still 0, so the master key signs these alone:

   ```bash
   stellar tx new set-options --source-account puls3-admin --network testnet \
     --signer <G… of developer N> --signer-weight 1
   # repeat for each developer
   ```

4. **Check the signers before changing anything else.** Each developer confirms that their own address is in the list with weight 1:

   ```bash
   curl -s https://horizon-testnet.stellar.org/accounts/<puls3-admin G…> | jq '{thresholds, signers}'
   ```

   Continue only when every signer is confirmed by its owner: the five on mainnet, at least three on testnet.

5. **Set the thresholds, and keep the master key at weight 1.** Weight 1 is not enough alone for any threshold, so from here on every operation needs the developer signers. The master key is still there, though, if a signer turns out to be wrong:

   ```bash
   stellar tx new set-options --source-account puls3-admin --network testnet \
     --low-threshold 2 --med-threshold 2 --high-threshold 3 --master-weight 1   # mainnet: 3, 3, 3
   ```

   The new thresholds apply after this transaction, so the master key can still sign it.

6. **Prove two signers (three on mainnet) can run an admin call.** They sign a real admin operation, following "Run an admin operation" below. Use `set_approval_window` with its current value, so nothing changes:

   ```bash
   ADMIN=<puls3-admin G…>
   ESCROW=<escrow contract id>
   stellar contract invoke --id "$ESCROW" --network testnet --source-account "$ADMIN" --send=no -- approval_window
   ```

   The signatures must come from developer keys, not from the master key.

7. **Disable the master key with three developer signatures.** This is a high-threshold operation, so it also proves that three signers can change the account:

   ```bash
   stellar tx new set-options --source-account "$ADMIN" --network testnet --build-only \
     --master-weight 0 > master.xdr
   # three developers run `stellar tx sign` in turn, and anyone runs `stellar tx send`
   ```

8. **Check the account, then remove the master secret:**

   ```bash
   curl -s https://horizon-testnet.stellar.org/accounts/<puls3-admin G…> | jq '{thresholds, signers}'
   stellar keys rm puls3-admin
   ```

   Every developer signer must have weight 1, the `puls3-admin` key itself weight 0, and the thresholds must be 2, 2, 3 (3, 3, 3 on mainnet). Then `puls3-admin` is no longer a key anyone holds. It is only an address: `contracts/deployments/testnet.json` records it as the escrow admin.

## Run an admin operation

The admin account is the **source** of the transaction, so its signers sign the transaction envelope. Anyone can build it. Each signer adds a signature in turn.

```bash
ADMIN=<puls3-admin G…>
ESCROW=<escrow contract id>

# 1. Build and simulate (anyone; no key needed)
stellar contract invoke --id "$ESCROW" --network testnet --source-account "$ADMIN" --build-only \
  -- set_approval_window --caller "$ADMIN" --approval_window 90000 \
  | stellar tx simulate --network testnet --source-account "$ADMIN" > tx.xdr

# 2. First signer
stellar tx sign --sign-with-key puls3-dev-<login-1> --network testnet < tx.xdr > tx.1.xdr

# 3. Second signer (after receiving tx.1.xdr)
stellar tx sign --sign-with-key puls3-dev-<login-2> --network testnet < tx.1.xdr > tx.2.xdr

# 4. Send (anyone)
stellar tx send --network testnet < tx.2.xdr
```

- Before signing, decode the envelope and read what you are signing: `stellar tx decode < tx.xdr`. Check the contract id, the function and its arguments.
- The envelope XDR holds no secret, so it can be passed through an issue comment or a chat.
- An envelope expires (its time bounds) and is bound to a sequence number. If another transaction from the admin account lands first, build it again. A Soroban envelope also goes stale when its simulated footprint or fees no longer match the ledger; building and simulating it again covers that too.

## Change the signers

Adding or removing a signer is a high-threshold operation: three signatures.

```bash
# remove a signer: weight 0; add one: weight 1
stellar tx new set-options --source-account "$ADMIN" --network testnet --build-only \
  --signer <G…> --signer-weight 0 > signers.xdr
# then three signers run `stellar tx sign` in turn, and anyone runs `stellar tx send`
```

Do it when someone joins or leaves the team, or when a signer key is lost or may have leaked. The escrow is not touched: its admin address stays the same.

## If a signer key leaks

1. Tell the team in the issue tracker at once.
2. Three other signers remove that key (see "Change the signers"). One leaked key cannot run an admin operation alone, but on testnet two leaked keys could (three on mainnet), including `set_admin`, which hands the escrow to another address. Do not wait.
3. The developer creates a new key and the team adds it.
