import 'package:stellar_flutter_sdk/stellar_flutter_sdk.dart';

import '../domain/puls3_network.dart';
import '../domain/usdc.dart';
import 'hire_gateway.dart';

/// What a wallet holds of the USDC the escrow accepts (api.md F5-2).
class WalletFunds {
  const WalletFunds({required this.accountExists, this.usdcStroops});

  /// The account is on the network (it has been funded with XLM).
  final bool accountExists;

  /// The USDC it can spend, in stroops; null when it has no USDC trustline.
  final int? usdcStroops;
}

/// Reads the [WalletFunds] of a `G…` account.
typedef ReadWalletFunds = Future<WalletFunds> Function(String account);

/// [ReadWalletFunds] over the Horizon of [network].
ReadWalletFunds fundsReader(Puls3Network network, {StellarSDK? horizon}) {
  final sdk = horizon ?? StellarSDK(network.horizonUrl);
  return (account) => _readFunds(sdk, network, account);
}

Future<WalletFunds> _readFunds(
  StellarSDK horizon,
  Puls3Network network,
  String account,
) async {
  final AccountResponse response;
  try {
    response = await horizon.accounts.account(account);
  } on ErrorResponse catch (e) {
    if (e.code == 404) return const WalletFunds(accountExists: false);
    rethrow;
  }
  for (final balance in response.balances) {
    if (balance.assetCode == 'USDC' &&
        balance.assetIssuer == network.usdcIssuer) {
      final selling = balance.sellingLiabilities;
      return WalletFunds(
        accountExists: true,
        usdcStroops:
            horizonAmountToStroops(balance.balance) -
            (selling == null ? 0 : horizonAmountToStroops(selling)),
      );
    }
  }
  return const WalletFunds(accountExists: true);
}

/// A Horizon amount such as `"12.5000000"` in stroops, with integer math
/// only (money is never a `double`).
int horizonAmountToStroops(String amount) {
  final match = RegExp(r'^(\d+)(?:\.(\d{1,7}))?$').firstMatch(amount.trim());
  if (match == null) {
    throw FormatException('Not a Stellar amount', amount);
  }
  final fraction = (match.group(2) ?? '').padRight(usdcDecimals, '0');
  return int.parse(match.group(1)!) * stroopsPerUsdc + int.parse(fraction);
}

/// Throws [HireInsufficientFunds] when [funds] cannot pay [priceUsdcStroops]
/// on [network], which is the active one by default.
void requireFunds(
  WalletFunds funds,
  int priceUsdcStroops, {
  Puls3Network? network,
}) {
  final on = network ?? activeNetwork;
  final price = formatUsdc(priceUsdcStroops);
  final usdc = funds.usdcStroops;
  const retry = 'then try again. Nothing was signed.';
  if (!funds.accountExists) {
    throw HireInsufficientFunds(
      on.isMainnet
          ? 'Your wallet is not on ${on.name} yet. Send it XLM, add a USDC '
                'trustline and $price USDC, $retry'
          : 'Your wallet is not on ${on.name} yet. Fund it with testnet XLM '
                '(Friendbot), add a USDC trustline and get $price testnet '
                'USDC from faucet.circle.com, $retry',
    );
  }
  if (usdc == null) {
    throw HireInsufficientFunds(
      'Your wallet has no USDC trustline. Add USDC (issuer ${on.usdcIssuer}) '
      'in your wallet and '
      '${on.isMainnet ? 'add $price USDC' : 'get $price testnet USDC from faucet.circle.com'}, '
      '$retry',
    );
  }
  if (usdc < priceUsdcStroops) {
    throw HireInsufficientFunds(
      'This hire costs $price USDC and your wallet holds '
      '${formatUsdc(usdc)} USDC. '
      '${on.isMainnet ? 'Add USDC' : 'Get testnet USDC from faucet.circle.com'}, '
      '$retry',
    );
  }
}
