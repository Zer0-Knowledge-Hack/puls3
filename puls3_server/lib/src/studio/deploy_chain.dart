import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:puls3_domain/puls3_domain.dart';

import '../ledger/ledger_errors.dart';
import '../ledger/soroban_rpc_client.dart';
import 'registration_events.dart';

/// What the chain currently says about one transaction.
enum ChainTxStatus { pending, success, failed }

final class ChainTx {
  const ChainTx(this.status, {this.agentId});

  final ChainTxStatus status;

  /// Set when the transaction emitted the registry's `registered` event.
  final int? agentId;
}

/// Reads a transaction the deploy relay already submitted.
abstract interface class ChainTxReader {
  Future<ChainTx> read(String hash);
}

/// [ChainTxReader] over `getTransaction`.
final class RpcChainTxReader implements ChainTxReader {
  RpcChainTxReader(this._rpc, {required this.identityRegistry});

  final SorobanRpcClient _rpc;
  final String identityRegistry;

  @override
  Future<ChainTx> read(String hash) async {
    final tx = await _rpc.getTransaction(hash);
    final status = switch (tx['status']) {
      'SUCCESS' => ChainTxStatus.success,
      'FAILED' => ChainTxStatus.failed,
      _ => ChainTxStatus.pending,
    };
    if (status != ChainTxStatus.success) return ChainTx(status);
    return ChainTx(
      status,
      agentId: registeredAgentId(tx, contractId: identityRegistry),
    );
  }
}

/// Creates a testnet account so it can be the source of `set_agent_wallet`.
abstract interface class AccountFunder {
  Future<void> fund(StellarAddress account);
}

/// The passphrase of the public network (mainnet), where Friendbot does not
/// exist.
const publicNetworkPassphrase =
    'Public Global Stellar Network ; September 2015';

/// The funder for [networkPassphrase]: Friendbot, except on the public
/// network, where nothing is funded (#659).
AccountFunder accountFunderFor(String networkPassphrase, http.Client client) =>
    networkPassphrase == publicNetworkPassphrase
    ? const PublicNetworkFunder()
    : FriendbotFunder(client);

/// Refuses every account on the public network and sends no request. On
/// mainnet an agent wallet is a smart account that the builder pays for
/// (ADR-0020 D4 and D5), so the server never creates a `G` account there.
final class PublicNetworkFunder implements AccountFunder {
  const PublicNetworkFunder();

  @override
  Future<void> fund(StellarAddress account) async {
    throw const LedgerUnavailable('No account funding on the public network');
  }
}

/// Funds [account] with Friendbot. The response body is not logged.
final class FriendbotFunder implements AccountFunder {
  FriendbotFunder(this._client, {Uri? friendbot})
    : _friendbot = friendbot ?? Uri.parse('https://friendbot.stellar.org');

  final http.Client _client;
  final Uri _friendbot;

  @override
  Future<void> fund(StellarAddress account) async {
    final uri = _friendbot.replace(
      queryParameters: {'addr': account.value},
    );
    final response = await _client.get(uri);
    if (response.statusCode >= 300) {
      throw const LedgerUnavailable('Friendbot refused the account');
    }
  }
}

/// Length in bytes of the per-manifest salt (ADR-0004 D3).
const manifestSaltBytes = 32;

final _saltHex = RegExp(r'^[0-9a-f]{64}$');

/// Generates a random 32-byte salt for one manifest version.
///
/// Uses [Random.secure] by default. Pass [random] only for deterministic tests.
Uint8List generateManifestSalt([Random? random]) {
  final source = random ?? Random.secure();
  return Uint8List.fromList(
    List<int>.generate(manifestSaltBytes, (_) => source.nextInt(256)),
  );
}

/// Encodes a 32-byte manifest [salt] as 64 lowercase hex characters.
String encodeManifestSalt(Uint8List salt) {
  if (salt.length != manifestSaltBytes) {
    throw ArgumentError.value(
      salt.length,
      'salt.length',
      'manifest salt must be $manifestSaltBytes bytes',
    );
  }
  return _hex(salt);
}

/// Decodes a 64-character lowercase hex string into a 32-byte manifest salt.
Uint8List decodeManifestSalt(String hex) {
  if (!_saltHex.hasMatch(hex)) {
    throw const FormatException(
      'manifest salt must be 64 lowercase hex characters',
    );
  }
  final bytes = Uint8List(manifestSaltBytes);
  for (var i = 0; i < manifestSaltBytes; i++) {
    bytes[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return bytes;
}

/// Computes `SHA-256(salt || utf8(manifest.toCanonicalJson()))`, the 32 raw
/// bytes stored under `puls3.manifestHash` (ADR-0004 D3 and Amendment #34).
///
/// The [salt] stays off-chain in the Serverpod database and is never written
/// to the chain or served in the public registration document.
Uint8List saltedManifestHash(AgentManifest manifest, Uint8List salt) {
  if (salt.length != manifestSaltBytes) {
    throw ArgumentError.value(
      salt.length,
      'salt.length',
      'manifest salt must be $manifestSaltBytes bytes',
    );
  }
  final canonical = utf8.encode(manifest.toCanonicalJson());
  final input = Uint8List(salt.length + canonical.length)
    ..setRange(0, salt.length, salt)
    ..setRange(salt.length, salt.length + canonical.length, canonical);
  return Uint8List.fromList(sha256.convert(input).bytes);
}

/// The registration-file URI for [hash], served by the web server at
/// `/registry/<hex>`.
String registrationUri(Uri base, Uint8List hash) =>
    '${base.origin}/registry/${_hex(hash)}';

String _hex(Uint8List bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
