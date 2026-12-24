import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puls3_domain/puls3_domain.dart';
import 'package:puls3_server/src/ledger/ledger_errors.dart';
import 'package:puls3_server/src/payment/paid_tool_calls.dart';
import 'package:puls3_server/src/payment/provider_payment_port.dart';
import 'package:puls3_server/src/payment/settlement_lookup.dart';
import 'package:puls3_server/src/payment/tool_budget.dart';
import 'package:puls3_server/src/payment/tool_spend_store.dart';
import 'package:puls3_server/src/payment/x402/x402_client.dart';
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
  receiptUrl: 'https://tia.test/v1/receipt/tx/{txHash}',
);

const _config = ToolPaymentConfig(network: 'stellar:testnet', usdcSac: _usdc);

final _oneUsdc = ToolBudget.declared(perHire: 10000000, perDay: 10000000);

void main() {
  late MemoryToolSpendStore spend;
  late _FakePort port;
  late _FakeSettlements settlements;
  late List<Uri> receiptRequests;
  late http.Response Function(Uri) receiptAnswer;
  late DateTime now;

  setUp(() {
    spend = MemoryToolSpendStore();
    port = _FakePort();
    settlements = _FakeSettlements();
    receiptRequests = [];
    receiptAnswer = (_) => http.Response('{"rate":17.2,"recovered":true}', 200);
    now = DateTime.utc(2026, 12, 1, 12);
  });

  PaidToolCalls calls() => PaidToolCalls(
    payments: port,
    spend: spend,
    config: _config,
    settlements: settlements,
    receipts: MockClient((request) async {
      receiptRequests.add(request.url);
      return receiptAnswer(request.url);
    }),
    clock: () => now,
  );

  Future<ToolCallResult> callQuote({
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
    settlements.next = Settled('ab' * 32);
    final result = await callQuote();

    expect((result as ToolAnswer).body, '{"rate":17.2}');
    expect(result.recovered, isFalse);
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

  group('a paid call that lost its answer', () {
    setUp(() {
      port.next = () => ProviderAnswered(
        statusCode: 504,
        body: 'FUNCTION_INVOCATION_TIMEOUT',
        payment: _payment(amount: _price, settled: false),
      );
    });

    test('settled on chain: the answer comes from the receipt', () async {
      settlements.next = Settled('cd' * 32);
      final result = await callQuote();

      final answer = result as ToolAnswer;
      expect(answer.recovered, isTrue);
      expect(answer.body, contains('recovered'));
      expect(
        receiptRequests.single.toString(),
        'https://tia.test/v1/receipt/tx/${'cd' * 32}',
      );
      expect(port.calls, hasLength(1));
      final row = spend.rows.single;
      expect(row.status, ToolSpendStatus.settled);
      expect(row.transaction, 'cd' * 32);
      expect(settlements.checked.single.ledgerAtSigning, 1000);
      expect(settlements.checked.single.expirationLedger, 1050);
    });

    test('settled with no receipt: a tool error, not retryable', () async {
      settlements.next = Settled('cd' * 32);
      receiptAnswer = (_) => http.Response('not found', 404);
      final result = await callQuote();
      expect((result as ToolFailure).retryable, isFalse);
      expect(spend.rows.single.status, ToolSpendStatus.settled);
    });

    test('not settled yet: not retryable, and it stays unconfirmed', () async {
      settlements.next = const SettlementPending();
      final result = await callQuote();
      expect((result as ToolFailure).retryable, isFalse);
      expect(spend.rows.single.status, ToolSpendStatus.unconfirmed);
      expect(receiptRequests, isEmpty);
    });

    test('lapsed: retryable, and it still counts', () async {
      settlements.next = const Lapsed();
      final result = await callQuote();
      expect((result as ToolFailure).retryable, isTrue);
      expect(spend.rows.single.status, ToolSpendStatus.lapsed);
      await expectLater(callQuote(), throwsA(isA<ToolCallRefused>()));
    });

    test('the chain cannot be read: not retryable', () async {
      settlements.error = const LedgerUnavailable('rpc down');
      final result = await callQuote();
      expect((result as ToolFailure).retryable, isFalse);
      expect(spend.rows.single.status, ToolSpendStatus.unconfirmed);
    });

    test('no answer at all is reconciled the same way', () async {
      port.next = () => ProviderUnanswered(
        payment: _payment(amount: _price, settled: false),
        reason: 'TimeoutException',
      );
      settlements.next = Settled('cd' * 32);
      final result = await callQuote();
      expect((result as ToolAnswer).recovered, isTrue);
    });

    test('transactions of earlier calls are not taken for this one', () async {
      port.next = () => _paid(amount: 1000000, settled: true);
      settlements.next = Settled('ab' * 32);
      await callQuote(
        budget: ToolBudget.declared(perHire: 10000000, perDay: 50000000),
      );
      port.next = () => ProviderAnswered(
        statusCode: 504,
        body: '',
        payment: _payment(amount: 1000000, settled: false),
      );
      settlements.next = const SettlementPending();
      await callQuote(
        budget: ToolBudget.declared(perHire: 10000000, perDay: 50000000),
      );
      expect(settlements.known.last, {'ab' * 32});
    });

    test('the hash of an error answer is checked on chain too', () async {
      port.next = () => ProviderAnswered(
        statusCode: 500,
        body: 'oops',
        payment: _payment(amount: _price, settled: true),
      );
      settlements.next = Settled('cd' * 32);
      final result = await callQuote();
      expect((result as ToolAnswer).recovered, isTrue);
      expect(spend.rows.single.transaction, 'cd' * 32);
    });
  });

  group('the transaction a provider reports is recorded from the chain', () {
    setUp(() => port.next = () => _paid(amount: _price, settled: true));

    test('one the chain does not show is not recorded', () async {
      final result = await callQuote();
      expect(result, isA<ToolAnswer>());
      expect(spend.rows.single.status, ToolSpendStatus.unconfirmed);
      expect(spend.rows.single.transaction, isNull);
    });

    test('the hash the chain shows wins', () async {
      settlements.next = Settled('cd' * 32);
      await callQuote();
      expect(spend.rows.single.status, ToolSpendStatus.settled);
      expect(spend.rows.single.transaction, 'cd' * 32);
    });

    test('an unreadable chain keeps the answer, unconfirmed', () async {
      settlements.error = const LedgerUnavailable('rpc down');
      expect(await callQuote(), isA<ToolAnswer>());
      expect(spend.rows.single.status, ToolSpendStatus.unconfirmed);
      expect(spend.rows.single.transaction, isNull);
    });
  });

  test('a paid answer survives a spend store that fails to confirm', () async {
    port.next = () => _paid(amount: _price, settled: true);
    settlements.nextFor = () => throw Exception('database down');
    expect(await callQuote(), isA<ToolAnswer>());
    expect(spend.rows.single.status, ToolSpendStatus.unconfirmed);
  });

  test('a receipt that cannot be read is no answer', () async {
    port.next = () => ProviderAnswered(
      statusCode: 504,
      body: '',
      payment: _payment(amount: _price, settled: false),
    );
    settlements.next = Settled('cd' * 32);
    receiptAnswer = (_) => http.Response.bytes(
      [0xc3, 0x28],
      200,
      headers: {'content-type': 'application/json'},
    );
    expect(await callQuote(), isA<ToolFailure>());
  });

  test('a receipt over the size limit is not read', () async {
    port.next = () => ProviderAnswered(
      statusCode: 504,
      body: '',
      payment: _payment(amount: _price, settled: false),
    );
    settlements.next = Settled('cd' * 32);
    receiptAnswer = (_) => http.Response('x' * (maxResponseBytes + 1), 200);
    expect(await callQuote(), isA<ToolFailure>());
  });

  test(
    'an answer without a receipt header is kept and reconciled later',
    () async {
      port.next = () => ProviderAnswered(
        statusCode: 200,
        body: '{"rate":17.2}',
        payment: _payment(amount: _price, settled: false),
      );
      final result = await callQuote();
      expect(result, isA<ToolAnswer>());
      expect(spend.rows.single.status, ToolSpendStatus.unconfirmed);
      expect(settlements.checked, isEmpty);

      settlements.next = Settled('ef' * 32);
      expect(await calls().reconcileUnconfirmed(), 1);
      expect(spend.rows.single.status, ToolSpendStatus.settled);
      expect(spend.rows.single.transaction, 'ef' * 32);
      expect(settlements.checked.single.asset, _usdc);
      expect(settlements.checked.single.payer, _agent);
    },
  );

  test('the sweep marks a lapsed payment and leaves a pending one', () async {
    port.next = () => ProviderAnswered(
      statusCode: 200,
      body: '{}',
      payment: _payment(amount: 1000000, settled: false),
    );
    await callQuote(hireId: 1);
    await callQuote(hireId: 2);

    final answers = <SettlementCheck>[
      const Lapsed(),
      const SettlementPending(),
    ];
    settlements.nextFor = () => answers.removeAt(0);
    expect(await calls().reconcileUnconfirmed(), 1);
    expect(spend.rows.map((r) => r.status), [
      ToolSpendStatus.lapsed,
      ToolSpendStatus.unconfirmed,
    ]);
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
      expect(await callQuote(), isA<ToolAnswer>());
      expect(spend.rows, isEmpty);
    });

    test('a free 503 is retryable', () async {
      port.next = () => const ProviderAnswered(statusCode: 503, body: '');
      expect((await callQuote() as ToolFailure).retryable, isTrue);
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

final class _FakeSettlements implements PaymentSettlementLookup {
  final checked = <SignedTransfer>[];
  final known = <Set<String>>[];
  SettlementCheck next = const SettlementPending();
  SettlementCheck Function()? nextFor;
  LedgerException? error;

  @override
  Future<SettlementCheck> check(
    SignedTransfer transfer, {
    Set<String> known = const {},
  }) async {
    checked.add(transfer);
    this.known.add(known);
    final failure = error;
    if (failure != null) throw failure;
    return nextFor?.call() ?? next;
  }
}
