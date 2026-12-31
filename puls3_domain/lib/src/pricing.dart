import 'values.dart';

/// The lowest price an agent may be published at, and a consumer may start a
/// hire for: 0.10 USDC (ADR-0019 D3).
///
/// The escrow contract keeps its own rule, an amount above zero, so a
/// subcontract between agents may cost less.
final UsdcAmount minimumAgentPrice = UsdcAmount.stroops(
  UsdcAmount.stroopsPerUsdc ~/ 10,
);

const _bpsDenominator = 10000;

/// What puls3 keeps of [price] when a hire completes, at [feeBps] basis points
/// (300 is 3%): `floor(price * feeBps / 10000)`, as the escrow computes it.
///
/// The price is split first, so no product leaves the integers that are exact
/// on the web.
UsdcAmount platformFeeOf(UsdcAmount price, int feeBps) {
  RangeError.checkValueInInterval(feeBps, 0, _bpsDenominator, 'feeBps');
  final whole = price.stroops ~/ _bpsDenominator;
  final rest = price.stroops % _bpsDenominator;
  return UsdcAmount.stroops(whole * feeBps + rest * feeBps ~/ _bpsDenominator);
}
