/// The testnet deployment, and the explorer links of the active network.
library;

import 'puls3_network.dart';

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

/// Circle's testnet USDC issuer, the classic asset behind [testnetUsdcAddress].
const String testnetUsdcIssuer =
    'GBBD47IF6LWK7P7MDEVSCWR7DPUWV3NY3DTQEVFL4NAT4AQH3ZLLFLA5';

/// Where the testnet server publishes the registration file of an agent
/// (`<origin>/registry/<manifest hash>`). The TypeScript SDK pins the same one.
const String testnetRegistrationOrigin =
    'https://puls3-testnet.serverpod.space';

/// The escrow contract shown in the UI when the server names none.
String get defaultEscrowContractAddress => activeNetwork.escrow;

/// The explorer page of a transaction, account or contract on the network the
/// app works on.
String stellarExpertTxUrl(String hash) => activeNetwork.transactionUrl(hash);
String stellarExpertAccountUrl(String address) =>
    activeNetwork.accountUrl(address);
String stellarExpertContractUrl(String contractId) =>
    activeNetwork.contractUrl(contractId);
