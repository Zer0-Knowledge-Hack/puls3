import 'package:puls3_domain/puls3_domain.dart' show minimumAgentPrice;

import '../generated/protocol.dart';

/// The agent costs less than a consumer's hire may (ADR-0019 D3). Raised
/// before any hire, preparation or envelope is stored.
final class AgentPriceBelowMinimum implements Exception {
  const AgentPriceBelowMinimum(this.priceStroops);

  final int priceStroops;

  /// The error a client gets, with both amounts in USDC stroops.
  Puls3ApiException toApiException() => Puls3ApiException(
    code: 'PriceBelowMinimum',
    message: 'A hire costs at least 0.10 USDC.',
    details: {
      'priceUsdcStroops': '$priceStroops',
      'minimumUsdcStroops': '${minimumAgentPrice.stroops}',
    },
  );

  @override
  String toString() => 'AgentPriceBelowMinimum: $priceStroops stroops';
}
