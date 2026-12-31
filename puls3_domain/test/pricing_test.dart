import 'package:puls3_domain/puls3_domain.dart';
import 'package:test/test.dart';

void main() {
  UsdcAmount usdc(int stroops) => UsdcAmount.stroops(stroops);

  test('the minimum price is 0.10 USDC', () {
    expect(minimumAgentPrice, usdc(1000000));
  });

  group('platformFeeOf', () {
    test('3% of 10 USDC is 0.30, so the builder receives 9.70', () {
      final fee = platformFeeOf(usdc(100000000), 300);
      expect(fee, usdc(3000000));
      expect(100000000 - fee.stroops, 97000000);
    });

    test('rounds down, like the escrow', () {
      expect(platformFeeOf(usdc(33), 300), usdc(0));
      expect(platformFeeOf(usdc(34), 300), usdc(1));
      expect(platformFeeOf(usdc(1000033), 300), usdc(30000));
    });

    test('is exact for the largest amount', () {
      final expected =
          BigInt.from(UsdcAmount.maxStroops) *
          BigInt.from(1000) ~/
          BigInt.from(10000);
      expect(
        platformFeeOf(usdc(UsdcAmount.maxStroops), 1000).stroops,
        expected.toInt(),
      );
    });

    test('0 is no fee, and a rate outside 0 to 100% is refused', () {
      expect(platformFeeOf(usdc(100000000), 0), UsdcAmount.zero);
      expect(() => platformFeeOf(usdc(1), -1), throwsRangeError);
      expect(() => platformFeeOf(usdc(1), 10001), throwsRangeError);
    });
  });
}
