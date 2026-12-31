# Deploying the contracts to mainnet

The steps to deploy the three contracts to the Stellar public network (#568). They were rehearsed on testnet on 2026-12-31: [record of the rehearsal](../verification/568-mainnet-deploy-rehearsal.md).

**No contract is on mainnet yet.** The deploy starts only when every row of [the gate](../adr/0019-mainnet-gate-and-accepted-risks.md#d1-the-gate) that blocks it is closed, and the maintainers agree on the date.

## How it works

The constructors of the three contracts receive their owner or admin. So each contract is **created with its shared account already in charge**, and no role is handed over later. The deployer pays for the deploy and never has a role.

| Compared with deploying first and handing over | Here                                                                                                     |
| ---------------------------------------------- | -------------------------------------------------------------------------------------------------------- |
| Transactions that need several signers         | 2, instead of 3 handovers plus the escrow setup                                                          |
| Time when one key controls a contract          | None                                                                                                     |
| A wrong address                                | Is not caught by an "accept" step, so step 2 proves every account can sign **before** the deploy uses it |

`scripts/deploy-testnet.sh` and `scripts/deploy-escrow-testnet.sh` refuse any network but testnet. The commands below do not use them.

## Before the day

- [ ] The signer amendment of [ADR-0019](../adr/0019-mainnet-gate-and-accepted-risks.md#amendment-three-of-five-signatures) is accepted.
- [ ] Each of the five maintainers has [a new key](admin-multisig.md#your-mainnet-key) with a tested backup, and has signed a contract call with it on testnet.
- [ ] The commit to deploy is agreed. Its contract sources are the reviewed ones.
- [ ] **Two maintainers build that commit on their own machines and get the same three hashes** (step 1).
- [ ] The deployer account has enough XLM. The rehearsal spent 81 XLM on testnet; simulate on mainnet to get the real figure.
- [ ] The four shared accounts have XLM for their reserve and fees. With five signers the reserve is 3.5 XLM, and 4 XLM for the treasury, which also has a trustline.

## Parameters

From [ADR-0019 D2 and D5](../adr/0019-mainnet-gate-and-accepted-risks.md#d5-escrow-parameters-at-the-mainnet-deploy):

| Parameter         | Value                                                                                                                                              |
| ----------------- | -------------------------------------------------------------------------------------------------------------------------------------------------- |
| `fee_bps`         | `300`                                                                                                                                              |
| `max_expiry`      | `2592000`                                                                                                                                          |
| `approval_window` | `86400`                                                                                                                                            |
| Maximum per job   | `1000000000` stroops, 100 USDC                                                                                                                     |
| USDC issuer       | `GA5ZSEJYB37JRC5AVCIA5MOP4RHTM335X2KGX3IHOJAPP5RE34K4KZVN`, as published in [Circle's `stellar.toml`](https://circle.com/.well-known/stellar.toml) |
| USDC contract     | `CCW67TSZV3SSS2HXMBQ5JFGCKJNXKZM7UQUWUZPUTHXSTZLEO7SJMI75`, from `stellar contract id asset --asset USDC:<issuer> --network mainnet`               |

## Steps

Set these once. Every value is public.

```bash
export STELLAR_NETWORK=mainnet STELLAR_RPC_URL=<rpc url>
export STELLAR_NETWORK_PASSPHRASE="Public Global Stellar Network ; September 2015"
FEE=10000   # inclusion fee, see "What went wrong in the rehearsal"
ISSUER=GA5ZSEJYB37JRC5AVCIA5MOP4RHTM335X2KGX3IHOJAPP5RE34K4KZVN
USDC=CCW67TSZV3SSS2HXMBQ5JFGCKJNXKZM7UQUWUZPUTHXSTZLEO7SJMI75
```

### 1. Build and compare

From a clean checkout of the agreed commit, on the same operating system, with Rust 1.98.1 and Stellar CLI 30.1.0:

```bash
COMMIT="$(git rev-parse HEAD)"
cd contracts
rustup run 1.98.1 stellar contract build \
  --meta source_repo=github:Zer0-Knowledge-Hack/puls3 --meta revision="$COMMIT"
sha256sum target/wasm32v1-none/release/*.wasm
```

Stop if the two maintainers do not get the same hashes.

### 2. Create the four shared accounts

Escrow admin, Reputation Registry owner, Identity Registry owner and treasury. Follow steps 1 and 3 to 8 of [Set up the account](admin-multisig.md) for each one, with these differences:

- Skip its step 2: the escrow is deployed later.
- Its commands say `--network testnet`: use `mainnet`. There is no `--fund` on mainnet, so create each account with `stellar tx new create-account` from an account that has XLM.
- The treasury adds its USDC trustline first: `stellar tx new change-trust --source-account <treasury> --line USDC:$ISSUER`.
- To prove the signers there is no escrow to call yet. Use a payment of 1 stroop from the account to itself. Two signers must be refused, and three must succeed.
- Three signers then set the master weight to 0.

Continue only when the four accounts show five signers of weight 1, the initial key at weight 0 and the thresholds 3, 3, 3.

### 3. Deploy

`deployer` is a new key, used only here.

```bash
cd target/wasm32v1-none/release
IR_HASH=$(stellar contract upload --source-account deployer --inclusion-fee $FEE --wasm identity_registry.wasm)
RR_HASH=$(stellar contract upload --source-account deployer --inclusion-fee $FEE --wasm reputation_registry.wasm)
ES_HASH=$(stellar contract upload --source-account deployer --inclusion-fee $FEE --wasm escrow.wasm)

IDENTITY=$(stellar contract deploy --source-account deployer --inclusion-fee $FEE --wasm-hash $IR_HASH \
  -- --owner <identity owner> --name "Puls3 Agent" --symbol P3AGENT)
REPUTATION=$(stellar contract deploy --source-account deployer --inclusion-fee $FEE --wasm-hash $RR_HASH \
  -- --owner <reputation owner> --identity_registry $IDENTITY)
ESCROW=$(stellar contract deploy --source-account deployer --inclusion-fee $FEE --wasm-hash $ES_HASH \
  -- --admin <escrow admin> --identity_registry $IDENTITY --treasury '"<treasury>"' \
  --fee_bps 300 --max_expiry 2592000 --approval_window 86400)
```

The treasury address needs the inner double quotes, because the argument is optional in the contract and the CLI reads it as JSON. After each command, check that the variable is not empty before the next one.

### 4. Set the limit and allow USDC

Until both calls land, no job can be funded. Each one needs three signers. Build it, let each signer decode it and sign it, and send it:

```bash
stellar contract invoke --id $ESCROW --source-account <escrow admin> --inclusion-fee $FEE --build-only \
  -- set_max_job_amount --caller <escrow admin> --token $USDC --amount 1000000000 \
  | stellar tx simulate --source-account <escrow admin> > tx.xdr

stellar tx decode < tx.xdr                           # each signer reads it first
stellar tx sign --sign-with-key <signer key> < tx.xdr > tx.1.xdr      # first signer
stellar tx sign --sign-with-key <signer key> < tx.1.xdr > tx.2.xdr    # second signer
stellar tx sign --sign-with-key <signer key> < tx.2.xdr > tx.3.xdr    # third signer
stellar tx send < tx.3.xdr
```

Then the same with `set_token_allowed --caller <escrow admin> --token $USDC --allowed true`. Build it after the first one lands, because both use the account's next sequence number.

### 5. Check

Read with any account. Nothing is signed (`--send=no`).

| Contract   | Function                                | Expected                                |
| ---------- | --------------------------------------- | --------------------------------------- |
| Escrow     | `version`, `admin`, `identity_registry` | `0.3.0`, the admin account, `$IDENTITY` |
| Escrow     | `treasury`, `fee_bps`                   | the treasury account, `300`             |
| Escrow     | `max_expiry`, `approval_window`         | `2592000`, `86400`                      |
| Escrow     | `max_job_amount`, `is_token_allowed`    | `1000000000`, `true` for `$USDC`        |
| Identity   | `version`, `get_owner`, `total_agents`  | `0.2.0`, the identity owner, `0`        |
| Reputation | `version`, `get_owner`                  | `0.1.0`, the reputation owner           |
| Reputation | `get_identity_registry`                 | `$IDENTITY`                             |

Download each WASM with `stellar contract fetch --id <id> --out-file <file>` and compare its SHA-256 with step 1.

### 6. Record and close

1. Write `contracts/deployments/mainnet.json` with the same fields as `testnet.json`, plus the four shared accounts and their thresholds. No secret goes in it.
2. Tag the commit once per contract, as in [Build provenance](../../contracts/README.md#build-provenance), with the `-mainnet` suffix.
3. Close the deployer: `stellar tx new account-merge --source-account deployer --account <treasury>`. It returns the XLM that is left.
4. Register the first agent. See the open points.

## If something fails

- **A transaction is refused before it reaches the ledger:** run the same command again.
- **A contract was created with a wrong value:** do not use it. Deploy that contract again, and every contract that points to it: the Reputation Registry and the escrow store the Identity Registry id. Until it is published in `mainnet.json` and the server, nobody uses it, so the only cost is the fee.
- **After jobs are funded**, the escrow cannot be replaced this way. Use [the rotation steps](../adr/0019-mainnet-gate-and-accepted-risks.md#replacing-the-escrow-on-mainnet).

## What went wrong in the rehearsal

- One upload was refused with `TxInsufficientFee`: the default inclusion fee was too low at that moment. Later commands used `--inclusion-fee 10000`, 0.001 XLM.
- The escrow deploy failed until the treasury address had JSON quotes.
- An envelope built with `--build-only` has **no expiry**. A signed one stays valid until the account uses that sequence number, so send it or replace it; do not leave it pending.

## Open points

1. **The first agent.** #568 asks for one registered agent, but [ADR-0020](../adr/0020-agent-wallets-are-smart-accounts-on-mainnet.md) blocks publishing agents until their wallets are smart accounts (#691). An agent cannot be deleted from the registry, so a test agent would stay there. Proposed: move that criterion to the first real agent.
2. **The hashes depend on the operating system.** Windows gives the same three hashes from two different folders. Linux gives three others: files of the same size, with functions of the same sizes in another order. So the two maintainers of step 1 must build on the same operating system, and the deployment record must say which one.
