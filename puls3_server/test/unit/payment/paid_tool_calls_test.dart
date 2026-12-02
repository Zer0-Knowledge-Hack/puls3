import 'dart:async';

import 'package:puls3_domain/puls3_domain.dart';
import 'package:puls3_server/src/payment/paid_tool_calls.dart';
import 'package:puls3_server/src/payment/provider_payment_port.dart';
import 'package:puls3_server/src/payment/tool_budget.dart';
import 'package:puls3_server/src/payment/tool_spend_store.dart';
import 'package:test/test.dart';

import 'x402_support.dart';

const _agent = 'GDVEU3DD4KOFECV66VIHWEZOYX4ZKR3WV27L464SIIPOU2IUI3JCZA57';
const _usdc = usdc;

/// 0.6 USDC: two calls do not fit in 1 USDC.
const _price = 6000000;

final _quote = IntegrationOperation(
  id: 'quote',
  url: Uri.parse('https://tia.test/v1/quote?corridor=pe'),
  maxPrice: _price,
);

final _tia = PinnedIntegration(
  id: 'tia',
  version: '1.0.0',
  network: 'stellar:testnet',
  allowedPayTo: {tiaPayTo},
  operations: [_quote],
);

const _config = ToolPaymentConfig(network: 'stellar:testnet', usdcSac: _usdc);

final _oneUsdc = ToolBudget.declared(perHire: 10000000, perDay: 10000000);

void main() {
  late MemoryToolSpendStore spend;
  late _FakePort port;
  late DateTime now;

  setUp(() {
    spend = MemoryToolSpendStore();
    port = _FakePort();
    now = DateTime.utc(2026, 12, 1, 12);
  });

  PaidToolCalls calls() => PaidToolCalls(
    payments: port,
    spend: spend,
    config: _config,
    clock: () => now,
  );

  Future<ProviderCallOutcome> callQuote({
    int hireId = 21,
    ToolBudget? budget,
    PinnedIntegration? integration,
    String operationId = 'quote',
    Map<String, String> query = const {'amount': '100'},
  }) => calls().call(
    agentWallet: StellarAddress.parse(_agent),
    hireId: hireId,
    integration: integration ?? _tia,
    operationId: operationId,
    budget: budget ?? _oneUsdc,
    query: query,
  );

  test('pays within the pinned limits and counts what was paid', () async {
    port.next = () => _paid(amount: 5000000, settled: true);
    final outcome = await callQuote();

    expect((outcome as ProviderAnswered).ok, isTrue);
    final call = port.calls.single;
    expect(
      call.url.toString(),
      'https://tia.test/v1/quote?corridor=pe&amount=100',
    );
    expect(call.limits.network, 'stellar:testnet');
    expect(call.limits.assets, {_usdc});
    expect(call.limits.payTo, {tiaPayTo});
    expect(call.limits.maxAmount, _price);

    final row = spend.rows.single;
    expect(row.status, ToolSpendStatus.settled);
    expect(row.amount, 5000000);
    expect(row.transaction, 'ab' * 32);
    expect(row.hireId, 21);
  });

  group('refused before the port is called', () {
    test('an operation outside the pinned manifest', () async {
      await expectLater(
        callQuote(operationId: 'transfer'),
        throwsA(isA<ToolCallRefused>()),
      );
      expect(port.calls, isEmpty);
      expect(spend.rows, isEmpty);
    });

    test('an integration listed for another network', () async {
      final pubnet = PinnedIntegration(
        id: 'tia',
        version: '1.0.0',
        network: 'stellar:pubnet',
        allowedPayTo: {tiaPayTo},
        operations: [_quote],
      );
      await expectLater(
        callQuote(integration: pubnet),
        throwsA(isA<ToolCallRefused>()),
      );
      expect(port.calls, isEmpty);
    });

    test('arguments that set a fixed parameter', () async {
      await expectLater(
        callQuote(query: {'corridor': 'mx'}),
        throwsA(isA<ToolCallRefused>()),
      );
      expect(port.calls, isEmpty);
    });

    test('a call over the per-hire cap', () async {
      port.next = () => _paid(amount: _price, settled: true);
      await callQuote();
      await expectLater(callQuote(), throwsA(isA<ToolCallRefused>()));
      expect(port.calls, hasLength(1));
    });

    test('a call over the per-day cap, across hires', () async {
      final budget = ToolBudget.declared(perHire: 10000000, perDay: 10000000);
      port.next = () => _paid(amount: _price, settled: true);
      await callQuote(hireId: 1, budget: budget);
      await expectLater(
        callQuote(hireId: 2, budget: budget),
        throwsA(isA<ToolCallRefused>()),
      );
      expect(port.calls, hasLength(1));
    });
  });

  test('spend older than 24 hours leaves the per-day cap', () async {
    port.next = () => _paid(amount: _price, settled: true);
    await callQuote(hireId: 1);
    now = now.add(const Duration(hours: 24, minutes: 1));
    await callQuote(hireId: 2);
    expect(port.calls, hasLength(2));
  });

  test('an unconfirmed payment counts toward the caps', () async {
    port.next = () => ProviderAnswered(
      statusCode: 504,
      body: 'FUNCTION_INVOCATION_TIMEOUT',
      payment: _payment(amount: _price, settled: false),
    );
    final outcome = await callQuote();
    expect((outcome as ProviderAnswered).statusCode, 504);
    expect(spend.rows.single.status, ToolSpendStatus.unconfirmed);
    expect(spend.rows.single.amount, _price);

    await expectLater(callQuote(), throwsA(isA<ToolCallRefused>()));
    expect(port.calls, hasLength(1));
  });

  test('an unanswered payment counts toward the caps', () async {
    port.next = () => ProviderUnanswered(
      payment: _payment(amount: _price, settled: false),
      reason: 'ClientException',
    );
    await callQuote();
    expect(spend.rows.single.status, ToolSpendStatus.unconfirmed);
  });

  group('nothing signed, nothing counted', () {
    test('terms the port refuses', () async {
      port.next = () => throw ProviderPaymentRefused(['payTo not allowed']);
      await expectLater(callQuote(), throwsA(isA<ToolCallRefused>()));
      expect(spend.rows, isEmpty);
    });

    test('a provider that cannot be reached', () async {
      port.next = () => throw ProviderUnreachable('timeout');
      await expectLater(callQuote(), throwsA(isA<ProviderUnreachable>()));
      expect(spend.rows, isEmpty);
    });

    test('a free answer', () async {
      port.next = () => const ProviderAnswered(statusCode: 200, body: '{}');
      await callQuote();
      expect(spend.rows, isEmpty);
    });
  });

  test('two concurrent calls cannot both pass the per-hire cap', () async {
    final gate = Completer<void>();
    port.next = () async {
      await gate.future;
      return _paid(amount: _price, settled: true);
    };
    final first = callQuote();
    final second = callQuote();
    gate.complete();
    final results = await Future.wait([
      first.then((_) => 'paid', onError: (Object e) => '$e'),
      second.then((_) => 'paid', onError: (Object e) => '$e'),
    ]);
    expect(results.where((r) => r == 'paid'), hasLength(1));
    expect(port.calls, hasLength(1));
  });
}

ProviderPayment _payment({required int amount, required bool settled}) =>
    ProviderPayment(
      amount: amount,
      asset: _usdc,
      payTo: tiaPayTo,
      network: 'stellar:testnet',
      expirationLedger: 1050,
      ledgerAtSigning: 1000,
      transaction: settled ? 'ab' * 32 : null,
      settled: settled,
    );

ProviderAnswered _paid({required int amount, required bool settled}) =>
    ProviderAnswered(
      statusCode: 200,
      body: '{"rate":17.2}',
      payment: _payment(amount: amount, settled: settled),
    );

final class _FakePort implements ProviderPaymentPort {
  final calls = <ProviderCall>[];
  FutureOr<ProviderCallOutcome> Function() next = () =>
      const ProviderAnswered(statusCode: 200, body: '{}');

  @override
  Future<ProviderCallOutcome> call(ProviderCall call) async {
    calls.add(call);
    return next();
  }
}
