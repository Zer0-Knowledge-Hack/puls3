import 'dart:convert';
import 'dart:typed_data';

import 'package:stellar_flutter_sdk/stellar_flutter_sdk.dart';

import '../domain/stellar_explorer.dart';
import 'expected_call.dart';
import 'stellar_chain.dart';
import 'wallet_port.dart';

/// The highest network fee the app lets a wallet pay, in stroops (10 XLM).
///
/// This is on purpose above the 5 XLM of the TypeScript SDK
/// (`maxFeeStroops`): the app registers agents, which stores their text on the
/// ledger, and real testnet registrations have needed up to 6.2 XLM.
const maxFeeStroops = 100000000;

/// The highest platform fee a `fund` may accept, in basis points (ADR-0019).
const maxPlatformFeeBps = 300;

/// How far ahead a transaction may expire. The server prepares for 10
/// minutes.
const maxValidity = Duration(minutes: 15);

/// Checks, before the wallet prompt, that a server-prepared transaction does
/// exactly what the user was shown. Contract ids are the app's own, never the
/// server's. The rules mirror `checkPreparedTransaction` in the TypeScript
/// SDK, except for [maxFeeStroops].
class TransactionGuard {
  TransactionGuard({
    required this.chain,
    String? escrow,
    this.identityRegistry = testnetIdentityRegistryAddress,
    this.reputationRegistry = testnetReputationRegistryAddress,
    this.usdc = testnetUsdcAddress,
    String? registrationOrigin,
    this.now = DateTime.now,
  }) : escrow = escrow ?? defaultEscrowContractAddress,
       registrationOrigin = registrationOrigin ?? defaultRegistrationOrigin;

  final StellarChain chain;
  final String escrow;
  final String identityRegistry;
  final String reputationRegistry;
  final String usdc;

  /// The web origin that agent registration files must be on.
  final String registrationOrigin;
  final DateTime Function() now;

  /// Throws [WalletInvalidPayload] unless [tx] is [expected] for [signer], and
  /// [WalletLedgerUnavailable] when the job it names cannot be read.
  Future<void> check(Transaction tx, ExpectedCall expected, String signer) {
    if (tx.operations.length != 1) {
      _refuse('The transaction does not have exactly one operation.');
    }
    if (tx.fee > maxFeeStroops) _refuse('The network fee is too high.');
    final operation = tx.operations.single;
    if (expected is DemoCall) {
      if (operation is! ManageDataOperation || operation.name != 'puls3') {
        _refuse('The transaction is not the puls3 demo.');
      }
      return Future.value();
    }
    if (tx.memo is! MemoNone) _refuse('The transaction carries a memo.');
    _checkBounds(tx.preconditions?.timeBounds?.maxTime ?? 0);
    if (operation is! InvokeHostFunctionOperation) {
      _refuse('The operation is not a contract call.');
    }
    final call = operation
        .toXdr()
        .body
        .invokeHostFunctionOp
        ?.function
        .invokeContract;
    if (call == null) _refuse('The operation is not a contract call.');
    final job = _checkCall(call, expected, signer);
    for (final entry in operation.auth) {
      _checkAuthorization(entry, call, expected, signer);
    }
    if (expected is UpdateAgentCall) return _checkUpdate(call, expected);
    return job == null ? Future.value() : _checkJob(job, signer);
  }

  /// Checks on chain that [agentId] is the agent of the draft [catalogId].
  Future<RegisteredAgent> checkAgent(int agentId, String catalogId) async {
    final agent = await chain.registeredAgent(identityRegistry, agentId);
    if (agent.catalogId != catalogId) {
      _refuse('Agent $agentId is not the agent of this draft.');
    }
    return agent;
  }

  /// Checks on chain that the update is for the agent of the draft, and that
  /// a new version is the one after the live version.
  Future<void> _checkUpdate(
    XdrInvokeContractArgs call,
    UpdateAgentCall expected,
  ) async {
    final agent = await checkAgent(expected.agentId, expected.catalogId);
    if (expected.step != ManifestStep.version) return;
    final live = agent.manifestVersion;
    final next = utf8.decode(call.args[3].bytes!.sCBytes, allowMalformed: true);
    if (live == null || next != '${live + 1}') {
      _refuse('The update is not the next version of the agent.');
    }
  }

  /// Throws [WalletPayloadExpired] when [tx] can no longer be sent.
  void checkNotExpired(Transaction tx) {
    final maxTime = tx.preconditions?.timeBounds?.maxTime ?? 0;
    if (maxTime != 0 && _secondsLeft(maxTime) <= 0) {
      throw const WalletPayloadExpired('The transaction has expired.');
    }
  }

  // In seconds: a huge time would overflow in milliseconds.
  int _secondsLeft(int maxTime) =>
      maxTime - now().millisecondsSinceEpoch ~/ 1000;

  void _checkBounds(int maxTime) {
    if (maxTime == 0) _refuse('The transaction never expires.');
    final left = _secondsLeft(maxTime);
    if (left <= 0) {
      throw const WalletPayloadExpired('The transaction has expired.');
    }
    if (left > maxValidity.inSeconds) {
      _refuse('The transaction stays valid for too long.');
    }
  }

  /// Checks contract, function and arguments. Returns the job the call acts
  /// on when its content still has to be read from the escrow: the call only
  /// carries its number, which comes from the server.
  _JobCheck? _checkCall(
    XdrInvokeContractArgs call,
    ExpectedCall expected,
    String signer,
  ) {
    final caller = Address.forAccountId(signer).toXdrSCVal();
    switch (expected) {
      case DemoCall():
        _refuse('The transaction is not the puls3 demo.');
      case CreateJobCall(:final agentId, :final priceUsdcStroops):
        _requireFunction(call, escrow, ['create_job']);
        // create_job(caller, provider, evaluator, expired_at, description,
        // hook, agent_id, token, budget). The escrow itself refuses a
        // provider that is not the agent's registered wallet.
        _requireArgs(call, [
          caller,
          null,
          caller,
          null,
          null,
          XdrSCVal.forVoid(),
          XdrSCVal.forU32(agentId),
          Address.forContractId(usdc).toXdrSCVal(),
          _i128(priceUsdcStroops),
        ]);
        return null;
      case FundCall(
        :final jobId,
        :final agentId,
        :final priceUsdcStroops,
        :final reserveUsdcStroops,
      ):
        final reserved = reserveUsdcStroops > 0;
        _requireFunction(call, escrow, [
          reserved ? 'fund_with_reserve' : 'fund',
        ]);
        // fund(caller, job_id, expected_budget, max_fee_bps); the reserve
        // sits before the fee in fund_with_reserve.
        _requireArgs(call, [
          caller,
          _job(jobId),
          _i128(priceUsdcStroops),
          if (reserved) _i128(reserveUsdcStroops),
          null,
        ]);
        final feeBps = call.args.last.u32?.uint32;
        if (feeBps == null || feeBps > maxPlatformFeeBps) {
          _refuse('The platform fee is too high.');
        }
        return _JobCheck(jobId, agentId, priceUsdcStroops);
      case CompleteJobCall(
        :final jobId,
        :final agentId,
        :final priceUsdcStroops,
        :final result,
      ):
        if (result == null) _refuse('The hire has no result to approve.');
        _requireFunction(call, escrow, ['complete']);
        _requireArgs(call, [
          caller,
          _job(jobId),
          XdrSCVal.forBytes(Uint8List(32)),
        ]);
        return _JobCheck(
          jobId,
          agentId,
          priceUsdcStroops,
          reviewed: (result: result),
        );
      case RejectJobCall(
        :final jobId,
        :final agentId,
        :final priceUsdcStroops,
        :final result,
        :final reason,
      ):
        _requireFunction(call, escrow, ['reject']);
        _requireArgs(call, [
          caller,
          _job(jobId),
          XdrSCVal.forBytes(Util.hash(utf8.encode(reason))),
        ]);
        return _JobCheck(
          jobId,
          agentId,
          priceUsdcStroops,
          reviewed: (result: result),
        );
      case ClaimRefundCall(:final jobId):
        _requireFunction(call, escrow, ['claim_refund']);
        _requireArgs(call, [_job(jobId)]);
        return null;
      case GiveFeedbackCall(:final agentId, :final score):
        _requireFunction(call, reputationRegistry, ['give_feedback']);
        // give_feedback(caller, agent_id, value, value_decimals, tag1, tag2,
        // endpoint, feedback_uri, feedback_hash).
        _requireArgs(call, [
          caller,
          XdrSCVal.forU32(agentId),
          _i128(score),
          XdrSCVal.forU32(0),
          null,
          null,
          null,
          null,
          null,
        ]);
        return null;
      case RegisterAgentCall():
        _requireFunction(call, identityRegistry, ['register_full']);
        _requireArgs(call, [caller, null, null]);
        _checkRegistration(call, expected);
        return null;
      case UpdateAgentCall(:final agentId, :final step):
        _requireFunction(call, identityRegistry, ['set_metadata']);
        _requireArgs(call, [caller, XdrSCVal.forU32(agentId), null, null]);
        final value = call.args[3].bytes?.sCBytes;
        // The server salts the hash, so its content cannot be recomputed here.
        // [_checkUpdate] compares the version with the live one.
        final (key, valid) = switch (step) {
          ManifestStep.hash => (_manifestHashKey, value?.length == 32),
          ManifestStep.version => (_manifestVersionKey, value != null),
        };
        if (call.args[2].str != key || !valid) {
          _refuse('The update changes something else.');
        }
        return null;
    }
  }

  void _requireFunction(
    XdrInvokeContractArgs call,
    String contract,
    List<String> functions,
  ) {
    final expected = Address.forContractId(contract).toXdr();
    if (call.contractAddress.toBase64EncodedXdrString() !=
        expected.toBase64EncodedXdrString()) {
      _refuse('The transaction calls another contract.');
    }
    if (!functions.contains(call.functionName)) {
      _refuse('The transaction calls ${call.functionName}.');
    }
  }

  /// The arguments must be exactly [expected]; a null one is not compared
  /// here.
  void _requireArgs(XdrInvokeContractArgs call, List<XdrSCVal?> expected) {
    if (call.args.length != expected.length) {
      _refuse('${call.functionName} has other arguments.');
    }
    for (final (index, value) in expected.indexed) {
      if (value != null &&
          call.args[index].toBase64EncodedXdrString() !=
              value.toBase64EncodedXdrString()) {
        _refuse(
          'Argument ${index + 1} of ${call.functionName} is not the expected '
          'one.',
        );
      }
    }
  }

  /// The metadata must be the draft's, and the agent URI the registration
  /// file of the manifest hash it carries. The hash itself is salted by the
  /// server, so it is tied to the URI instead of recomputed.
  void _checkRegistration(
    XdrInvokeContractArgs call,
    RegisterAgentCall expected,
  ) {
    final metadata = <String, Uint8List>{};
    for (final item in call.args[2].vec ?? const <XdrSCVal>[]) {
      final fields = {
        for (final entry in item.map ?? const <XdrSCMapEntry>[])
          entry.key.sym: entry.val,
      };
      final key = fields['key']?.str;
      final value = fields['value']?.bytes?.sCBytes;
      if (key == null || value == null || metadata.containsKey(key)) {
        _refuse('The agent metadata cannot be read.');
      }
      metadata[key] = value;
    }
    final values = {
      'id': expected.catalogId,
      'name': expected.name,
      'description': expected.description,
      'skills': jsonEncode(expected.skillIds),
      'priceUsdcStroops': '${expected.priceUsdcStroops}',
      'model': expected.modelId,
      _manifestVersionKey: '1',
    };
    for (final MapEntry(:key, :value) in values.entries) {
      final registered = metadata[key];
      if (registered == null ||
          utf8.decode(registered, allowMalformed: true).trim() !=
              value.trim()) {
        _refuse('The registered $key is not the one of this draft.');
      }
    }
    final hash = metadata[_manifestHashKey];
    if (metadata.length != values.length + 1 ||
        hash == null ||
        hash.length != 32) {
      _refuse('The agent metadata has other keys.');
    }
    final uri = call.args[1].str ?? '';
    final path = '/registry/${Util.bytesToHex(hash).toLowerCase()}';
    if (uri != '$registrationOrigin$path') {
      _refuse('The agent URI is not the one of this registration.');
    }
  }

  /// An authorization inside the transaction may only repeat the call itself,
  /// for the signer. Only `fund` nests one more call: the USDC transfer of
  /// the price and the reserve to the escrow.
  void _checkAuthorization(
    SorobanAuthorizationEntry entry,
    XdrInvokeContractArgs call,
    ExpectedCall expected,
    String signer,
  ) {
    final credentials = entry.credentials;
    if (credentials.arm !=
        XdrSorobanCredentialsType.SOROBAN_CREDENTIALS_SOURCE_ACCOUNT) {
      final address = credentials.innerAddressCredentials?.address;
      if (address?.accountId != signer) {
        _refuse('The transaction needs the authorization of another account.');
      }
    }
    final root = entry.rootInvocation;
    if (root.function.contractFn?.toBase64EncodedXdrString() !=
        call.toBase64EncodedXdrString()) {
      _refuse('An authorization covers another call.');
    }
    if (root.subInvocations.isEmpty) return;
    if (expected is! FundCall || root.subInvocations.length != 1) {
      _refuse('An authorization covers other calls.');
    }
    final nested = root.subInvocations.single;
    final transfer = XdrInvokeContractArgs(
      Address.forContractId(usdc).toXdr(),
      'transfer',
      [
        Address.forAccountId(signer).toXdrSCVal(),
        Address.forContractId(escrow).toXdrSCVal(),
        _i128(expected.priceUsdcStroops + expected.reserveUsdcStroops),
      ],
    );
    if (nested.subInvocations.isNotEmpty ||
        nested.function.contractFn?.toBase64EncodedXdrString() !=
            transfer.toBase64EncodedXdrString()) {
      _refuse('The payment moves something other than the amount shown.');
    }
  }

  Future<void> _checkJob(_JobCheck expected, String signer) async {
    final job = await chain.escrowJob(escrow, BigInt.from(expected.jobId));
    if (job == null) _refuse('The escrow job does not exist.');
    if (job.client != signer || job.evaluator != signer) {
      _refuse('The escrow job is not yours to pay or decide.');
    }
    if (job.agentId != expected.agentId ||
        job.budgetUsdcStroops != BigInt.from(expected.priceUsdcStroops)) {
      _refuse('The escrow job is for another agent or price.');
    }
    if (job.token != usdc) _refuse('The escrow job does not pay in USDC.');
    // The agent recorded the hash of its result on the job. This is what ties
    // the job to the hire on screen: the server chose the job number.
    if (expected.reviewed case (:final result)) {
      final delivery = result == null
          ? null
          : Util.bytesToHex(Util.hash(utf8.encode(result))).toLowerCase();
      if (job.deliverable != delivery) {
        _refuse('The delivery of the escrow job is not the result shown.');
      }
    }
  }
}

const _manifestHashKey = 'puls3.manifestHash';
const _manifestVersionKey = 'puls3.manifestVersion';

class _JobCheck {
  const _JobCheck(
    this.jobId,
    this.agentId,
    this.priceUsdcStroops, {
    this.reviewed,
  });

  final int jobId;
  final int agentId;
  final int priceUsdcStroops;

  /// For a decision, the result the user reviewed, or a null result when the
  /// hire has no delivery. Null when the delivery is not checked.
  final ({String? result})? reviewed;
}

XdrSCVal _job(int id) => XdrSCVal.forU64(BigInt.from(id));

XdrSCVal _i128(int value) =>
    XdrSCVal.forI128Parts(BigInt.zero, BigInt.from(value));

Never _refuse(String reason) => throw WalletInvalidPayload(reason);
