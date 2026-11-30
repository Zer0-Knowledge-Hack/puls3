# The escrow admin: a multisig account the dev team shares

From escrow 0.2.0 on (#421), the escrow admin is `puls3-admin`, a Stellar account that no one person controls. Each developer adds **their own key** as a signer. **Any two of them** can run an admin operation, and **three** are needed to change who the signers are.

The goal is that no single person is a bottleneck or a single point of failure: if someone is away, two others can still act, and one leaked key is not enough to change the escrow.

## Why this works with the escrow as it is

Every admin function of the escrow (`set_token_allowed`, `set_fee_bps`, `set_treasury`, `set_max_expiry`, `set_approval_window`, `set_admin`) goes through `require_admin`, which calls `caller.require_auth()` (`contracts/contracts/escrow/src/lib.rs`). For a `G…` account, Soroban checks the account's own signers against its **medium threshold** ([Stellar docs, authorization](https://developers.stellar.org/docs/learn/fundamentals/contract-development/authorization)). So no contract change is needed: the admin address is just a multisig account.

This was rehearsed on testnet on 2026-11-30, with a throwaway escrow 0.2.0 (`CBQGG3JEU6F7LM3NVVIJMRYRIJA3TWC4534YNHZ4AHZGQB2ZWGB7KY2U`) whose admin had two signers, a medium threshold of 2 and a master weight of 0. Each case called `set_approval_window`:

| Signatures | Result | `approval_window` after |
|---|---|---|
| Master key only (weight 0) | `TxBadAuth` | 86400 (unchanged) |
| One signer | `TxFailed([OpBadAuth])` | 86400 (unchanged) |
| Two signers | `SUCCESS`, tx `bc1082ea86c7c2ba4c1216692f29087c07678815aadf6cec25dd09dc2f931059` | 90000 |

## The account settings

| Setting | Value | Effect |
|---|---|---|
| Signers | One key per developer, weight 1 | Each developer signs with their own key and never shares it |
| Master key weight | 0 | The account's own secret can no longer sign. It is discarded after setup, and nobody keeps it |
| Low threshold | 2 | Low operations (for example bump sequence) also need two signatures |
| Medium threshold | 2 | Every escrow admin call, payments and contract calls |
| High threshold | 3 | Adding or removing a signer, changing the thresholds, merging the account |

With five developers, the escrow can still be administered while three of them are away. A signer can only be added or removed while three are available.

## Your signer key

Each developer creates their key once, on their own machine:

```bash
stellar keys generate puls3-dev-<your-github-login> --network testnet
stellar keys address puls3-dev-<your-github-login>
```

Share **only the public `G…` address** (in #421, or the issue that asks for it). Never share the secret, never put it in the repository, a `.env` file, a server password or a chat. Back it up the way you back up your own wallet. Losing it costs the team one signer, not the account, and the others can replace it (see "Change the signers").

On mainnet, signer keys must be hardware keys or a wallet, never a key in the Stellar CLI config. That is out of scope until mainnet.

## Set up the account (once)

One maintainer runs the setup. The account's address never changes, so the escrow can be deployed while the account still has a single signer, and the account becomes multisig afterwards. No `set_admin` is needed.

1. **Create and fund the account:**

   ```bash
   stellar keys generate puls3-admin --network testnet --fund
   stellar keys address puls3-admin
   ```

2. **Deploy the escrow with it as admin**, while it still signs alone. Build with the toolchain the Stellar CLI accepts (it refuses Rust 1.91.0):

   ```bash
   (cd contracts && rustup run 1.98.1 stellar contract build --package escrow)
   ESCROW_WASM=contracts/target/wasm32v1-none/release/escrow.wasm \
     scripts/deploy-escrow-testnet.sh --redeploy puls3-admin
   ```

   `ESCROW_WASM` makes the script use that build instead of building again with the default toolchain.

   The script also allow-lists USDC, which needs the admin's signature, so it must run before step 3.

3. **Add the signers, one per transaction.** The CLI takes one signer per `set-options`:

   ```bash
   stellar tx new set-options --source-account puls3-admin --network testnet \
     --signer <G… of developer 1> --signer-weight 1
   # repeat for each developer except the last
   ```

4. **Add the last signer, set the thresholds, and disable the master key**, all in the last transaction:

   ```bash
   stellar tx new set-options --source-account puls3-admin --network testnet \
     --signer <G… of the last developer> --signer-weight 1 \
     --low-threshold 2 --med-threshold 2 --high-threshold 3 --master-weight 0
   ```

   The new thresholds apply after this transaction, so the master key can still sign it.

5. **Check the account, then remove the master secret:**

   ```bash
   curl -s https://horizon-testnet.stellar.org/accounts/<puls3-admin G…> | jq '{thresholds, signers}'
   stellar keys rm puls3-admin
   ```

   Every developer signer must have weight 1, the `puls3-admin` key itself weight 0, and the thresholds must be 2, 2, 3. Then `puls3-admin` is no longer a key anyone holds. It is only an address: `contracts/deployments/testnet.json` records it as the escrow admin.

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
- An envelope expires (its time bounds) and is bound to a sequence number. If another transaction from the admin account lands first, build it again.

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
2. Three other signers remove that key (see "Change the signers"). One leaked key cannot run an admin operation alone, but two leaked keys could, so do not wait.
3. The developer creates a new key and the team adds it.
