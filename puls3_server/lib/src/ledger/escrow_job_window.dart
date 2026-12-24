import 'dart:typed_data';

import 'package:puls3_domain/puls3_domain.dart' show StellarAddress;

import 'ledger_errors.dart';
import 'soroban_rpc_client.dart';
import 'strkey.dart';
import 'xdr_invoke_encoder.dart';
import 'xdr_reader.dart';

/// The `approval_window` in seconds that the escrow snapshotted when a job
/// was funded, or `null` when it stores none: an escrow older than 0.3.0, or
/// a job that is no longer funded.
typedef JobApprovalWindow = Future<int?> Function(int jobId);

/// [JobApprovalWindow] read from the escrow at [escrow].
///
/// The contract has no getter for it, so this reads the persistent entry
/// `DataKey::JobApprovalWindow(job_id)` with `getLedgerEntries`. An
/// unreachable node, or an answer that is not that entry, is a
/// [LedgerUnavailable], never `null`.
JobApprovalWindow ledgerJobApprovalWindow(
  SorobanRpcClient rpc, {
  required StellarAddress escrow,
}) => (jobId) async {
  final key = _entryKey(escrow, jobId);
  final data = await rpc.ledgerEntry(
    (XdrWriter()
          ..uint32(_ledgerEntryTypeContractData)
          ..raw(key))
        .bytes,
  );
  if (data == null) return null;
  try {
    return _windowOf(data, key);
  } on FormatException {
    throw const LedgerUnavailable(
      'The approval window entry of the job cannot be read',
    );
  }
};

/// What identifies the entry in both its `LedgerKey` and its
/// `ContractDataEntry`: the contract, the key and the durability.
Uint8List _entryKey(StellarAddress escrow, int jobId) =>
    (XdrWriter()
          ..uint32(_scAddressContract)
          ..opaque(rawKey(escrow))
          ..raw(
            encodeScVal(
              ScArg.vec([
                const ScArg.symbol('JobApprovalWindow'),
                ScArg.u64(jobId),
              ]),
            ),
          )
          ..uint32(_durabilityPersistent))
        .bytes;

/// The `u64` in the `LedgerEntryData` [data] of the entry [key].
int _windowOf(Uint8List data, Uint8List key) {
  final reader = XdrReader(data);
  if (reader.uint32() != _ledgerEntryTypeContractData || reader.uint32() != 0) {
    throw const FormatException('not a contract data entry');
  }
  // XDR is always a multiple of 4 bytes, so this reads no padding.
  final stored = reader.opaque(key.length);
  for (var i = 0; i < key.length; i++) {
    if (stored[i] != key[i]) throw const FormatException('another entry');
  }
  if (reader.uint32() != _scvU64) throw const FormatException('not a u64');
  final window = reader.int64();
  if (window < 0 || reader.remaining != 0) {
    throw const FormatException('not a window');
  }
  return window;
}

// XDR discriminants, from Stellar-ledger-entries.x and Stellar-contract.x.
const _ledgerEntryTypeContractData = 6;
const _durabilityPersistent = 1;
const _scAddressContract = 1;
const _scvU64 = 5;
