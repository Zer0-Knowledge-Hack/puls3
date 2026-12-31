# puls3_flutter

A new Flutter project with Serverpod.

## Getting Started

This project is a starting point for a Flutter application that is using
Serverpod.

A great starting point for learning Serverpod is our documentation site at:
[https://docs.serverpod.dev](https://docs.serverpod.dev).

To run the project, first make sure that the server is running, then do:

    flutter run

## Wallet (#25): Freighter and the mock wallet

```text
UI (WalletPanel, WalletChip, deploy/hire flows)
  -> WalletController   one WalletStatus: disconnected, connecting, connected,
                        signing, signed, rejected, wrongNetwork, error
  -> WalletPort         connect, disconnect, address, network, signTransaction,
                        signAuthEntry
     |- FreighterWallet  real extension, via web/freighter_bridge.js
     |- MockWallet       tests and demo console
     '- (another wallet: implement WalletPort)
```

- The app only handles the public address, the network, the unsigned XDR
  and the signed XDR. It never sees or stores a secret key.
- `signTransaction` sends the server-prepared XDR to the wallet unchanged and
  returns the signed XDR; the server submits it. Before the prompt it refuses
  a wallet not on Stellar Testnet, fee-bump envelopes, trailing bytes and
  transactions for another account (#69). Mainnet is not supported.
- The screen that asks for a signature also says what it expects
  (`ExpectedCall`), from what the user saw. `TransactionGuard` refuses the
  transaction before the prompt unless it is that one call: our contract, the
  function, the agent, the exact price and reserve, a capped network and
  platform fee, and an expiration within 15 minutes. For `fund`, `complete`
  and `reject` it reads the job from the Stellar Testnet RPC to check that it
  is the user's, with that agent and price.
- A deploy also reads the agent from the Identity Registry: its `id` must be
  the one of the draft, and an agent that already has its own payment wallet
  never gets another one.
- `signAuthEntry` signs only the builder's `set_agent_wallet` authorization:
  address credentials of the connected account, on the Identity Registry, for
  the agent and the agent wallet of this deploy, without further calls. It
  must expire within 360 ledgers (about 30 minutes) of the latest one, which
  the app reads from the Stellar Testnet RPC, not from the puls3 server.
- A wallet prompt that never answers times out (connect: 2 minutes), so a
  blocked or ignored popup never traps the user.

Freighter is the default on the web. To use the mock wallet instead:

    flutter run -d chrome --dart-define=WALLET=mock

### Testing with Freighter

1. Install the [Freighter](https://www.freighter.app/) extension in Chrome,
   create or import a **test** account and choose **Testnet** in its settings.
2. Run `flutter run -d chrome` (or build into the server, below).
3. Tap **Connect wallet** -> **Connect Freighter** and approve in Freighter.
   The sheet shows the short address and a Testnet badge.
4. Deploy an agent from Studio: Freighter shows the signing prompt. Until the
   relay (#96) and deploy endpoint (#18) exist the transaction is a harmless
   demo envelope that is never submitted, and the flow is labelled as a demo.
5. Also check: reject the connection, reject the signature, switch Freighter
   to another network (Wrong network), Disconnect, and a browser without
   Freighter (Freighter not found, with an install link).

Build into the Serverpod web folder (served at `localhost:8082/app`):

    flutter build web --base-href /app/ --wasm -o <absolute path>/puls3_server/web/app

To deploy agents against a server other than puls3 testnet, also pass that
server's registration origin (its `PULS3_REGISTRATION_BASE_URL`, or its web
address). The app refuses to register an agent on any other origin:

    --dart-define=PULS3_REGISTRATION_ORIGIN=http://localhost:8082

The app works on one network, chosen when it is built and testnet by default:

    --dart-define=PULS3_NETWORK=mainnet

It signs, reads balances and jobs, and links to the explorer on that network
only (`lib/src/domain/puls3_network.dart`). A mainnet app shows a "Mainnet:
payments use real USDC" line on every screen. It does not start when a value is
missing or is the testnet one, so a mainnet build also needs `WALLET=freighter`,
`HIRE=server`, `STUDIO=server`, `PULS3_API_URL`, `PULS3_ESCROW_CONTRACT`,
`PULS3_REGISTRATION_ORIGIN`, `PULS3_RPC_URL` and the three `PULS3_AUTH_*` values
of its server. puls3 is not deployed on mainnet yet, so no mainnet build starts.

Tests:

    flutter analyze
    flutter test
