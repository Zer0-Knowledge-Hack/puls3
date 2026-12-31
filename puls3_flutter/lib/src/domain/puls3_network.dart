import 'project_links.dart';
import 'stellar_explorer.dart';

/// The Stellar network the app works on: what it signs for, which contracts
/// it accepts and where it reads balances and jobs. It mirrors `Puls3Network`
/// in the TypeScript SDK. These values come from the build, never from the
/// server.
class Puls3Network {
  const Puls3Network({
    required this.id,
    required this.shortName,
    required this.passphrase,
    required this.escrow,
    required this.identityRegistry,
    required this.reputationRegistry,
    required this.usdc,
    required this.usdcIssuer,
    required this.registrationOrigin,
    required this.rpcUrl,
    required this.horizonUrl,
    required this.explorerUrl,
  });

  /// The `PULS3_NETWORK` value that selects it.
  final String id;

  /// `Testnet` or `Mainnet`.
  final String shortName;

  /// The passphrase every signature covers.
  final String passphrase;

  final String escrow;
  final String identityRegistry;
  final String reputationRegistry;

  /// The contract of the USDC the escrow accepts, and its classic issuer.
  final String usdc;
  final String usdcIssuer;

  /// The web origin of the server that publishes the registration file of an
  /// agent (`<origin>/registry/<manifest hash>`).
  final String registrationOrigin;

  /// The Stellar RPC that jobs, agents and ledgers are read from.
  final String rpcUrl;

  /// The Horizon that balances are read from.
  final String horizonUrl;

  /// The StellarExpert base of this network.
  final String explorerUrl;

  /// The name shown to the user, such as `Stellar Testnet`.
  String get name => 'Stellar $shortName';

  /// Whether payments move real USDC.
  bool get isMainnet => passphrase == stellarMainnetPassphrase;

  String transactionUrl(String hash) => '$explorerUrl/tx/$hash';
  String accountUrl(String address) => '$explorerUrl/account/$address';
  String contractUrl(String contractId) => '$explorerUrl/contract/$contractId';

  /// This network with the non-blank values of a build.
  Puls3Network withOverrides({
    String escrow = '',
    String registrationOrigin = '',
    String rpcUrl = '',
  }) {
    String pick(String override, String own) =>
        override.trim().isEmpty ? own : override.trim();
    final origin = registrationOrigin.trim().replaceFirst(RegExp(r'/+$'), '');
    return Puls3Network(
      id: id,
      shortName: shortName,
      passphrase: passphrase,
      escrow: pick(escrow, this.escrow),
      identityRegistry: identityRegistry,
      reputationRegistry: reputationRegistry,
      usdc: usdc,
      usdcIssuer: usdcIssuer,
      registrationOrigin: pick(origin, this.registrationOrigin),
      rpcUrl: pick(rpcUrl, this.rpcUrl),
      horizonUrl: horizonUrl,
      explorerUrl: explorerUrl,
    );
  }
}

const stellarTestnetPassphrase = 'Test SDF Network ; September 2015';
const stellarMainnetPassphrase =
    'Public Global Stellar Network ; September 2015';

/// puls3 on Stellar Testnet, from `contracts/deployments/testnet.json`.
const testnetNetwork = Puls3Network(
  id: 'testnet',
  shortName: 'Testnet',
  passphrase: stellarTestnetPassphrase,
  escrow: testnetEscrowContractAddress,
  identityRegistry: testnetIdentityRegistryAddress,
  reputationRegistry: testnetReputationRegistryAddress,
  usdc: testnetUsdcAddress,
  usdcIssuer: testnetUsdcIssuer,
  registrationOrigin: testnetRegistrationOrigin,
  rpcUrl: 'https://soroban-testnet.stellar.org',
  horizonUrl: 'https://horizon-testnet.stellar.org',
  explorerUrl: 'https://stellar.expert/explorer/testnet',
);

/// The public key the testnet server signs its sign-in challenges with. The
/// TypeScript SDK pins the same one.
const testnetSigningKey =
    'GBEELNIKCJBWCVR4KYEP4LTLXWGD5MOSLRF32CHFULLMPGNTKBBKHOEG';

/// puls3 on the Stellar public network. It is not deployed yet: the empty
/// contracts come from `contracts/deployments/mainnet.json` once it exists,
/// and [mainnetBuildProblem] stops a build without them.
const mainnetNetwork = Puls3Network(
  id: 'mainnet',
  shortName: 'Mainnet',
  passphrase: stellarMainnetPassphrase,
  escrow: '',
  identityRegistry: '',
  reputationRegistry: '',
  // Circle's USDC. The contract is the one the issuer and code derive.
  usdc: 'CCW67TSZV3SSS2HXMBQ5JFGCKJNXKZM7UQUWUZPUTHXSTZLEO7SJMI75',
  usdcIssuer: 'GA5ZSEJYB37JRC5AVCIA5MOP4RHTM335X2KGX3IHOJAPP5RE34K4KZVN',
  registrationOrigin: '',
  // The Stellar Development Foundation runs no public mainnet RPC, so the
  // build names one (`PULS3_RPC_URL`).
  rpcUrl: '',
  horizonUrl: 'https://horizon.stellar.org',
  explorerUrl: 'https://stellar.expert/explorer/public',
);

/// The network [raw] names, testnet when it is blank. `public` is accepted
/// for mainnet, as in the MCP server. Anything else is refused, so a typo
/// never picks a network.
Puls3Network resolveNetwork(String raw) => switch (raw.trim().toLowerCase()) {
  '' || 'testnet' => testnetNetwork,
  'mainnet' || 'public' => mainnetNetwork,
  _ => throw StateError(
    'Unknown PULS3_NETWORK "$raw": use "testnet" or "mainnet".',
  ),
};

/// The network this build works on, from its dart-defines.
Puls3Network networkOfBuild() =>
    resolveNetwork(const String.fromEnvironment('PULS3_NETWORK')).withOverrides(
      escrow: const String.fromEnvironment('PULS3_ESCROW_CONTRACT'),
      registrationOrigin: const String.fromEnvironment(
        'PULS3_REGISTRATION_ORIGIN',
      ),
      rpcUrl: const String.fromEnvironment('PULS3_RPC_URL'),
    );

/// The network the app works on. Everything that signs, reads the chain or
/// names the network uses this one. It is set before the app starts and not
/// changed while it runs.
Puls3Network activeNetwork = networkOfBuild();

/// Why a mainnet app must not start, or null when it may or when [network] is
/// another one. A demo backend, a value left empty or one of testnet would
/// show something else under the mainnet name.
String? mainnetBuildProblem(
  Puls3Network network, {
  required String apiUrl,
  required String wallet,
  required String hire,
  required String studio,
  required Map<String, String> authPins,
}) {
  if (!network.isMainnet) return null;
  final values = {
    'escrow contract': (network.escrow, testnetNetwork.escrow),
    'Identity Registry': (
      network.identityRegistry,
      testnetNetwork.identityRegistry,
    ),
    'Reputation Registry': (
      network.reputationRegistry,
      testnetNetwork.reputationRegistry,
    ),
  };
  for (final MapEntry(key: name, value: (value, testnet)) in values.entries) {
    if (value.isEmpty) return 'The mainnet $name is not set.';
    if (value == testnet) return 'The mainnet $name is the testnet one.';
  }
  final urls = {
    'registration origin': network.registrationOrigin,
    'RPC URL': network.rpcUrl,
    'server URL': apiUrl,
  };
  for (final MapEntry(key: name, value: url) in urls.entries) {
    if (url.trim().isEmpty) return 'The mainnet $name is not set.';
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'The mainnet $name must be an https URL.';
    }
    if (_isTestnetHost(uri.host)) {
      return 'The mainnet $name is the testnet one.';
    }
  }
  if (wallet != 'freighter') return 'Mainnet needs WALLET=freighter.';
  if (hire != 'server') return 'Mainnet needs HIRE=server.';
  if (studio != 'server') return 'Mainnet needs STUDIO=server.';
  for (final MapEntry(key: name, :value) in authPins.entries) {
    if (value.trim().isEmpty) return 'The mainnet sign-in $name is not set.';
    if (_isTestnetHost(value) || value.trim() == testnetSigningKey) {
      return 'The mainnet sign-in $name is the testnet one.';
    }
  }
  return null;
}

/// Whether [host] is one that puls3 or Stellar uses for testnet, however it is
/// written.
bool _isTestnetHost(String host) {
  final name = host.trim().toLowerCase().replaceFirst(RegExp(r'\.$'), '');
  return [
    testnetApiUrl,
    testnetNetwork.registrationOrigin,
    testnetNetwork.rpcUrl,
    testnetNetwork.horizonUrl,
  ].any((url) => Uri.parse(url).host == name);
}
