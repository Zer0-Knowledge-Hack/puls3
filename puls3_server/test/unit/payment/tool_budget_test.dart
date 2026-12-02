import 'package:puls3_server/src/payment/tool_budget.dart';
import 'package:test/test.dart';

void main() {
  test('a declared budget within the ceilings is kept', () {
    final budget = ToolBudget.declared(perHire: 10000000, perDay: 250000000);
    expect(budget.perHire, 10000000);
    expect(budget.perDay, 250000000);
  });

  test('a declared budget above a ceiling is refused', () {
    expect(
      () => ToolBudget.declared(perHire: 10000001, perDay: 1),
      throwsA(isA<ToolBudgetInvalid>()),
    );
    expect(
      () => ToolBudget.declared(perHire: 1, perDay: 250000001),
      throwsA(isA<ToolBudgetInvalid>()),
    );
  });

  test('a cap that is not positive is refused', () {
    expect(
      () => ToolBudget.declared(perHire: 0, perDay: 1),
      throwsA(isA<ToolBudgetInvalid>()),
    );
  });

  test('the default is the lower of the price and 1 USDC, and 5 a day', () {
    final cheap = ToolBudget.defaultFor(price: 3000000);
    expect(cheap.perHire, 3000000);
    expect(cheap.perDay, 50000000);

    final dear = ToolBudget.defaultFor(price: 40000000);
    expect(dear.perHire, 10000000);
  });

  test('a per-hire cap above the price is flagged, not refused', () {
    final budget = ToolBudget.declared(perHire: 10000000, perDay: 50000000);
    expect(budget.exceedsPrice(5000000), isTrue);
    expect(budget.exceedsPrice(10000000), isFalse);
  });
}
