/// StellarExpert testnet explorer URL utilities and default contract addresses.
library;

/// Escrow contract of the testnet deployment (#421).
const String testnetEscrowContractAddress =
    'CCFZ6NLPBVZ3NVJLN2S5UFCU6Z5WUR6DUAUGGKEFUL6VUNQ5QGA553ZO';

/// Agent Identity Registry contract of the testnet deployment (#13).
const String testnetIdentityRegistryAddress =
    'CD5QZOKGRBV35C5SDT6PG7S72XGG4BHQAC2L56YLNBJDUL4LDMTXFIJJ';

/// Reputation Registry contract of the testnet deployment (#14).
const String testnetReputationRegistryAddress =
    'CBJZYEJ5DS7TDLA2ECRAW3ICQIYAOMTCQ5QSY7PYJ5PJ2W5EAHPBP5Q4';

/// The USDC token contract the testnet escrow accepts.
const String testnetUsdcAddress =
    'CBIELTK6YBZJU5UP2WWQEUCYKLPU6AUNZ2BQ4WWFEIE3USCIHMXQDAMA';

/// Where the testnet server publishes the registration file of an agent
/// (`<origin>/registry/<manifest hash>`). The TypeScript SDK pins the same one.
const String testnetRegistrationOrigin =
    'https://puls3-testnet.serverpod.space';

/// Returns [raw] without spaces around it or a final slash, or
/// [testnetRegistrationOrigin] when it is blank.
String resolveRegistrationOrigin(String raw) {
  final trimmed = raw.trim().replaceFirst(RegExp(r'/$'), '');
  return trimmed.isEmpty ? testnetRegistrationOrigin : trimmed;
}

/// The `PULS3_REGISTRATION_ORIGIN` dart-define of a build for another server,
/// otherwise the testnet one. It is never taken from the server, because it
/// checks what the server prepared.
final String defaultRegistrationOrigin = resolveRegistrationOrigin(
  const String.fromEnvironment('PULS3_REGISTRATION_ORIGIN'),
);

/// Raw `PULS3_ESCROW_CONTRACT` dart-define. No default on purpose: a define
/// that is present but empty (`PULS3_ESCROW_CONTRACT=` in a
/// `--dart-define-from-file` .env) would otherwise yield ''.
const String escrowContractOverride = String.fromEnvironment(
  'PULS3_ESCROW_CONTRACT',
);

/// Returns [raw] trimmed, or [testnetEscrowContractAddress] when it is blank.
String resolveEscrowContractAddress(String raw) {
  final trimmed = raw.trim();
  return trimmed.isEmpty ? testnetEscrowContractAddress : trimmed;
}

/// Escrow contract address shown in the UI: the `PULS3_ESCROW_CONTRACT`
/// dart-define when set, otherwise the testnet deployment.
final String defaultEscrowContractAddress = resolveEscrowContractAddress(
  escrowContractOverride,
);

/// Base URL for StellarExpert on testnet.
const String stellarExpertTestnetBase =
    'https://stellar.expert/explorer/testnet';

/// Returns the testnet transaction explorer URL for [hash].
String stellarExpertTxUrl(String hash) => '$stellarExpertTestnetBase/tx/$hash';

/// Returns the testnet account explorer URL for [address].
String stellarExpertAccountUrl(String address) =>
    '$stellarExpertTestnetBase/account/$address';

/// Returns the testnet contract explorer URL for [contractId].
String stellarExpertContractUrl(String contractId) =>
    '$stellarExpertTestnetBase/contract/$contractId';
