import 'dart:convert';

import 'package:stellar_flutter_sdk/stellar_flutter_sdk.dart';

import 'wallet_port.dart';

/// What the wallet adapter reads from the network, and never from the puls3
/// server, to check what the server prepared.
///
/// Every method throws [WalletLedgerUnavailable] when the network does not
/// answer.
abstract interface class StellarChain {
  /// The sequence of the latest closed ledger.
  Future<int> latestLedger();

  /// The job [jobId] of the [escrow] contract, or null when it has none.
  Future<EscrowJob?> escrowJob(String escrow, BigInt jobId);

  /// What the Identity [registry] holds for [agentId].
  Future<RegisteredAgent> registeredAgent(String registry, int agentId);
}

/// The parts of a registered agent that say which draft it is and who is paid.
class RegisteredAgent {
  const RegisteredAgent({
    this.catalogId,
    this.paymentWallet,
    this.manifestVersion,
  });

  /// Its `id` metadata, `studio-<draftId>` for a Studio agent.
  final String? catalogId;

  /// The account its hires pay: its owner until the deploy binds the agent
  /// wallet.
  final String? paymentWallet;

  /// The number of its live version, or null when it is not a version number.
  final int? manifestVersion;
}

/// The parts of an escrow job that say whose it is and what it pays.
class EscrowJob {
  const EscrowJob({
    required this.client,
    required this.evaluator,
    required this.agentId,
    required this.token,
    required this.budgetUsdcStroops,
    this.deliverable,
  });

  /// The account that created the job and pays it.
  final String client;

  /// The account that approves or rejects the result.
  final String evaluator;
  final int agentId;

  /// The contract of the token it pays in.
  final String token;

  /// The price, in USDC once [token] is known to be USDC.
  final BigInt budgetUsdcStroops;

  /// The SHA-256 the agent recorded for its result, in lowercase hex; null
  /// before the delivery.
  final String? deliverable;
}

/// `EscrowError::JobNotFound` of the escrow contract. Anchored, because the
/// event log after the error may quote others.
final _jobNotFound = RegExp(r'^HostError: Error\(Contract, #1\)');

/// The public Stellar Testnet RPC, the same one the TypeScript SDK uses.
const testnetRpcUrl = 'https://soroban-testnet.stellar.org';

/// [StellarChain] over a Stellar RPC.
final class RpcStellarChain implements StellarChain {
  RpcStellarChain({
    String rpcUrl = testnetRpcUrl,
    this.timeout = const Duration(seconds: 15),
  }) : _server = SorobanServer(rpcUrl);

  final SorobanServer _server;

  /// Upper bound for one read.
  final Duration timeout;

  @override
  Future<int> latestLedger() => _read(() async {
    final sequence = (await _server.getLatestLedger()).sequence;
    if (sequence == null || sequence <= 0) throw const FormatException();
    return sequence;
  });

  @override
  Future<EscrowJob?> escrowJob(String escrow, BigInt jobId) => _read(() async {
    final answer = await _simulate(escrow, 'get_job', [XdrSCVal.forU64(jobId)]);
    if (answer.resultError case final error?) {
      if (_jobNotFound.hasMatch(error)) return null;
      // Any other failure says nothing about the job.
      throw const FormatException('get_job failed');
    }
    final fields = {
      for (final entry in answer.results!.single.resultValue!.map!)
        entry.key.sym!: entry.val,
    };
    String account(String name) =>
        Address.fromXdr(fields[name]!.address!).accountId!;
    final budget = fields['budget']!.i128!;
    final deliverable = switch (fields['deliverable']!) {
      XdrSCVal(:final bytes?) => Util.bytesToHex(bytes.sCBytes).toLowerCase(),
      XdrSCVal(discriminant: XdrSCValType.SCV_VOID) => null,
      _ => throw const FormatException('get_job deliverable'),
    };
    return EscrowJob(
      client: account('client'),
      evaluator: account('evaluator'),
      agentId: fields['agent_id']!.u32!.uint32,
      token: StrKey.encodeContractId(
        fields['token']!.address!.contractId!.hash,
      ),
      deliverable: deliverable,
      budgetUsdcStroops:
          (budget.hi.int64 << 64) + budget.lo.uint64.toUnsigned(64),
    );
  });

  @override
  Future<RegisteredAgent> registeredAgent(String registry, int agentId) =>
      _read(() async {
        final id = XdrSCVal.forU32(agentId);
        final answers = await Future.wait([
          _simulate(registry, 'get_metadata', [id, XdrSCVal.forString('id')]),
          _simulate(registry, 'get_agent_wallet', [id]),
          _simulate(registry, 'get_metadata', [
            id,
            XdrSCVal.forString('puls3.manifestVersion'),
          ]),
        ]);
        final [catalogId, wallet, version] = [
          for (final answer in answers) answer.results!.single.resultValue!,
        ];
        return RegisteredAgent(
          catalogId: switch (catalogId.bytes) {
            final bytes? => utf8.decode(bytes.sCBytes),
            null => null,
          },
          paymentWallet: switch (wallet.address) {
            final address? => Address.fromXdr(address).accountId,
            null => null,
          },
          manifestVersion: switch (version.bytes) {
            final bytes? => int.tryParse(
              utf8.decode(bytes.sCBytes, allowMalformed: true),
            ),
            null => null,
          },
        );
      });

  /// A read is a simulation: nothing is signed or sent, so any source account
  /// will do.
  Future<SimulateTransactionResponse> _simulate(
    String contract,
    String function,
    List<XdrSCVal> arguments,
  ) => _server.simulateTransaction(
    SimulateTransactionRequest(
      TransactionBuilder(Account(KeyPair.random().accountId, BigInt.zero))
          .addOperation(
            InvokeHostFuncOpBuilder(
              InvokeContractHostFunction(
                contract,
                function,
                arguments: arguments,
              ),
            ).build(),
          )
          .build(),
    ),
  );

  Future<T> _read<T>(Future<T> Function() read) async {
    try {
      return await read().timeout(timeout);
    } on Object {
      // Unreachable, or an answer that is not what the contract returns.
      throw const WalletLedgerUnavailable();
    }
  }
}
