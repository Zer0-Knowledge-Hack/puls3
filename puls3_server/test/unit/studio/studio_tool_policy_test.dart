import 'package:puls3_domain/puls3_domain.dart';
import 'package:puls3_server/src/payment/tool_budget.dart';
import 'package:puls3_server/src/studio/studio_tool_policy.dart';
import 'package:test/test.dart';

void main() {
  test('an operation whose tool name is too long counts as not listed', () {
    // "tia__" takes 5 of the 64 characters a tool name may have.
    final longest = 'a' * 59;
    final tooLong = 'a' * 60;
    final policy = toolPolicyFor(
      listed: {
        'tia': {longest, tooLong},
      },
      ceilings: const ToolSpendCeilings(),
    );

    bool lists(String operation) => policy.lists(
      ToolRef(integration: 'tia', operation: operation),
    );
    expect(lists(longest), isTrue);
    expect(lists(tooLong), isFalse);
  });
}
