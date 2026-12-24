import 'package:puls3_domain/puls3_domain.dart';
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

  group('forManifest', () {
    AgentManifest manifest({
      List<ToolRef>? tools,
      ToolsBudget? budget,
      int price = 3000000,
    }) =>
        AgentManifestDraft(
          name: 'Remit Pilot',
          description: 'Compares remittance routes for an amount.',
          skills: [Skill(id: 'route', name: 'Route')],
          model: ModelId(provider: 'anthropic', id: 'claude-sonnet-5'),
          systemPrompt: 'You compare remittance routes and never invent rates.',
          inputType: InputType.text,
          inputMaxChars: 1000,
          outputType: OutputType.markdown,
          outputMaxChars: 4000,
          price: UsdcAmount.stroops(price),
          tools: tools,
          toolsBudget: budget,
        ).validate(
          ModelPolicy(workersAiModels: {}, paidProviders: {'anthropic'}),
          ManifestVersion.first,
        );
    final route = ToolRef(integration: 'tia', operation: 'getRoute');

    test('a declared budget comes from the manifest', () {
      final budget = ToolBudget.forManifest(
        manifest(
          tools: [route],
          budget: ToolsBudget(maxSpendPerHire: 2500000, maxSpendPerDay: 9),
        ),
      );
      expect((budget.perHire, budget.perDay), (2500000, 9));
    });

    test('without a budget it takes the defaults for the price', () {
      final budget = ToolBudget.forManifest(manifest(tools: [route]));
      expect((budget.perHire, budget.perDay), (3000000, 50000000));
      final dear = ToolBudget.forManifest(
        manifest(tools: [route], price: 40000000),
      );
      expect(dear.perHire, 10000000);
    });

    test('a manifest without tools has no tool budget', () {
      expect(
        () => ToolBudget.forManifest(manifest()),
        throwsA(isA<ToolBudgetInvalid>()),
      );
    });

    test('a budget above lowered ceilings is refused at run time', () {
      expect(
        () => ToolBudget.forManifest(
          manifest(
            tools: [route],
            budget: ToolsBudget(maxSpendPerHire: 2500000, maxSpendPerDay: 9),
          ),
          ceilings: const ToolSpendCeilings(perHire: 1000000),
        ),
        throwsA(isA<ToolBudgetInvalid>()),
      );
    });
  });
}
