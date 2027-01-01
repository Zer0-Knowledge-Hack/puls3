import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puls3_flutter/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:puls3_flutter/src/data/agent_repository.dart';
import 'package:puls3_flutter/src/deploy/fake_deploy_gateway.dart';
import 'package:puls3_flutter/src/studio/fake_studio_gateway.dart';
import 'package:puls3_flutter/src/domain/stellar_explorer.dart';
import 'package:puls3_flutter/src/domain/stellar_format.dart';
import 'package:puls3_flutter/src/hire/hire_flow_store.dart';
import 'package:puls3_flutter/src/hire/hire_gateway.dart';
import 'package:puls3_flutter/src/l10n/locale_controller.dart';
import 'package:puls3_flutter/src/l10n/locale_store.dart';
import 'package:puls3_flutter/src/hire/wallet_session.dart';
import 'package:puls3_flutter/src/screens/hire_detail_screen.dart';
import 'package:puls3_flutter/src/screens/rate_hire_sheet.dart';
import 'package:puls3_flutter/src/state/agent_catalog.dart';
import 'package:puls3_flutter/src/state/app_scope.dart';
import 'package:puls3_flutter/src/state/wallet_controller.dart';
import 'package:puls3_flutter/src/theme/puls3_theme.dart';
import 'package:puls3_flutter/src/ui/molecules/score_picker.dart';
import 'package:puls3_flutter/src/wallet/wallet_port.dart';

import '../helpers.dart';
import 'hire_sheet_test.dart' show TestWallet;

const _consumer = 'GUSER123';
const _poll = Duration(seconds: 1);
const _fundHash =
    'fa11ce0000000000000000000000000000000000000000000000000000000001';

final _now = DateTime.utc(2026, 10, 26, 12);
const _decisionHash =
    'dec1510000000000000000000000000000000000000000000000000000000001';
const _feedbackHash =
    'fee0000000000000000000000000000000000000000000000000000000000001';

HireProgress _hire({
  String? status = 'funded',
  String? runtimeStatus,
  String? result,
  String? failureReason,
  String? rejectedFrom,
  String? paymentTransaction = _fundHash,
  String? paymentExplorerUrl,
  DateTime? approvalDeadline,
  DateTime? expiresAt,
  bool runFinished = false,
  String? submitErrorCode,
  String? decisionTransaction,
  String? decisionExplorerUrl,
  String? feedbackTransaction,
  String? feedbackState,
  String? feedbackErrorCode,
  int? feedbackScore,
  bool fundFailed = false,
  int? agentRegistryId = 42,
  int? jobId = 9,
  String? agentWallet,
  String? escrowContractAddress,
  int subcontractReserveUsdcStroops = 0,
}) => HireProgress(
  hireId: 3,
  agentName: 'Support Relay',
  agentRegistryId: agentRegistryId,
  agentWallet: agentWallet,
  // Like the server: no job before the create_job is confirmed.
  jobId: status == null ? null : jobId,
  escrowContractAddress: escrowContractAddress,
  priceUsdcStroops: 10000000,
  subcontractReserveUsdcStroops: subcontractReserveUsdcStroops,
  input: 'Answer ticket 42',
  status: status,
  runtimeStatus: runtimeStatus,
  result: result,
  failureReason: failureReason,
  rejectedFrom: rejectedFrom,
  paymentTransaction: paymentTransaction,
  paymentExplorerUrl: paymentExplorerUrl,
  approvalDeadline: approvalDeadline,
  expiresAt: expiresAt,
  runFinished: runFinished,
  submitErrorCode: submitErrorCode,
  decisionTransaction: decisionTransaction,
  decisionExplorerUrl: decisionExplorerUrl,
  feedbackTransaction: feedbackTransaction,
  feedbackState: feedbackState,
  feedbackErrorCode: feedbackErrorCode,
  feedbackScore: feedbackScore,
  fundFailed: fundFailed,
);

/// Answers `getHire` from a script: each read takes the next answer, and
/// the last one repeats. An answer is a [HireProgress] or an exception.
class _ProgressGateway implements HireGateway {
  _ProgressGateway(
    this.answers, {
    this.isDemo = false,
    this.failSubmit,
    this.failFundSubmit,
    this.failCheckFunds,
    this.failPrepareFundOnce,
    this.createJobPending = false,
  });

  final List<Object> answers;
  final reads = <(int, String)>[];
  final signIns = <String>[];
  final checkedFunds = <(String, int)>[];
  final prepared = <(String, String)>[];
  final submitted = <(int, String, String)>[];
  final events = <String>[];
  HireGatewayException? failSubmit;
  Object? failFundSubmit;
  HireGatewayException? failCheckFunds;
  HireGatewayException? failPrepareFundOnce;
  final bool createJobPending;

  /// `prepareFeedback` calls: hire, score, comment.
  final ratings = <(int, int, String)>[];

  /// `submitFeedback` calls: hire, signed envelope.
  final relayedRatings = <(int, String)>[];

  /// When set, the next `prepareFeedback` fails with it once.
  HireGatewayException? failFeedback;

  /// When set, `getHire` answers only once it completes.
  Completer<void>? holdGetHire;

  @override
  final bool isDemo;

  @override
  Future<List<HireSummaryItem>> listMyHires(String consumer) async => const [];

  @override
  Future<HireProgress> getHire(int hireId, String consumer) async {
    reads.add((hireId, consumer));
    events.add('getHire:$hireId');
    await holdGetHire?.future;
    final next = answers.length > 1 ? answers.removeAt(0) : answers.first;
    if (next is Exception) throw next;
    return next as HireProgress;
  }

  @override
  Future<void> ensureSignedIn(String wallet, ChallengeSigner sign) async {
    await sign(
      const SignInChallenge(
        transactionXdr: 'challenge',
        networkPassphrase: stellarTestnetPassphrase,
      ),
    );
    signIns.add(wallet);
    events.add('ensureSignedIn');
  }

  @override
  Future<void> forgetSession() async {}

  @override
  Future<void> checkFunds(String consumer, int priceUsdcStroops) async {
    checkedFunds.add((consumer, priceUsdcStroops));
    events.add('checkFunds:$consumer:$priceUsdcStroops');
    final failure = failCheckFunds;
    if (failure != null) throw failure;
  }

  @override
  Future<HireStart> createHire({
    required int agentId,
    required String consumer,
    required String input,
    required String requestId,
    int subcontractReserve = 0,
    bool allowRelatedParty = true,
  }) => throw UnimplementedError();

  @override
  Future<SubcontractTerms> hireTerms(int agentId) async =>
      SubcontractTerms.none;

  @override
  Future<EscrowPreparation> prepareCreateJob(int hireId) async {
    prepared.add(('createJob', ''));
    events.add('prepareCreateJob:$hireId');
    if (createJobPending) throw const HireCreateJobPending();
    return const EscrowPreparation(
      preparationId: 'prep-createJob',
      purpose: 'createJob',
      unsignedTransaction: 'AAAA-createJob',
    );
  }

  @override
  Future<EscrowPreparation> prepareFund(int hireId) async {
    prepared.add(('fund', ''));
    events.add('prepareFund:$hireId');
    final failure = failPrepareFundOnce;
    if (failure != null) {
      failPrepareFundOnce = null;
      throw failure;
    }
    return const EscrowPreparation(
      preparationId: 'prep-fund',
      purpose: 'fund',
      unsignedTransaction: 'AAAA-fund',
    );
  }

  @override
  Future<EscrowPreparation> prepareComplete(int hireId) async {
    prepared.add(('complete', ''));
    return EscrowPreparation(
      preparationId: 'prep-complete',
      purpose: 'complete',
      unsignedTransaction: 'AAAA-complete',
    );
  }

  @override
  Future<EscrowPreparation> prepareReject(int hireId, String reason) async {
    prepared.add(('reject', reason));
    return EscrowPreparation(
      preparationId: 'prep-reject',
      purpose: 'reject',
      unsignedTransaction: 'AAAA-reject',
    );
  }

  @override
  Future<EscrowPreparation> prepareClaimRefund(int hireId) async {
    prepared.add(('claimRefund', ''));
    return const EscrowPreparation(
      preparationId: 'prep-claimRefund',
      purpose: 'claimRefund',
      unsignedTransaction: 'AAAA-claimRefund',
    );
  }

  @override
  Future<EscrowPreparation> prepareFeedback(
    int hireId,
    int score,
    String comment,
  ) async {
    final failure = failFeedback;
    if (failure != null) {
      failFeedback = null;
      throw failure;
    }
    ratings.add((hireId, score, comment));
    return const EscrowPreparation(
      preparationId: 'prep-feedback',
      purpose: 'giveFeedback',
      unsignedTransaction: 'AAAA-feedback',
    );
  }

  @override
  Future<EscrowSubmission> submitFeedback(
    int hireId,
    EscrowPreparation preparation,
    String signedTransaction,
  ) async {
    relayedRatings.add((hireId, signedTransaction));
    return const EscrowSubmission(
      transactionHash: _feedbackHash,
      state: 'submitted',
    );
  }

  @override
  Future<EscrowSubmission> submit(
    int hireId,
    EscrowPreparation preparation,
    String signedTransaction,
  ) async {
    if (preparation.purpose == 'fund' && failFundSubmit != null) {
      final failure = failFundSubmit!;
      failFundSubmit = null;
      events.add('submit:${preparation.purpose}:failed');
      throw failure;
    }
    final failure = failSubmit;
    if (failure != null) {
      failSubmit = null;
      throw failure;
    }
    submitted.add((hireId, preparation.purpose, signedTransaction));
    events.add('submit:${preparation.purpose}');
    return EscrowSubmission(
      transactionHash:
          'dec1510000000000000000000000000000000000000000000000000000000001',
      state: 'submitted',
      explorerUrl:
          'https://stellar.expert/explorer/testnet/tx/dec1510000000000000000000000000000000000000000000000000000000001',
    );
  }
}

final _opened = <Uri>[];
final _copied = <String>[];

/// A server session that signs in through the wallet, like `WalletSession`.
class _SignIn implements WalletSignIn {
  String? signedInAs;

  @override
  Future<bool> isSignedInAs(String wallet) async => signedInAs == wallet;

  @override
  Future<void> ensureSignedIn(
    String wallet,
    Future<String> Function(SignInChallenge challenge) sign,
  ) async {
    if (signedInAs == wallet) return;
    await sign(
      const SignInChallenge(
        transactionXdr: 'session-challenge',
        networkPassphrase: stellarTestnetPassphrase,
      ),
    );
    signedInAs = wallet;
  }
}

Future<void> _pumpDetail(
  WidgetTester tester, {
  required HireGateway gateway,
  WalletPort? wallet,
  WalletController? controller,
  String id = '3',
  DateTime Function()? now,
  Widget Function()? page,
  Locale locale = const Locale('en'),
}) async {
  Puls3Fonts.useGoogleFonts = false;
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _opened.clear();
  _copied.clear();
  final router = GoRouter(
    initialLocation: '/hires/$id',
    routes: [
      GoRoute(
        path: '/hires/:id',
        builder: (_, state) => Scaffold(
          body:
              page?.call() ??
              HireDetailScreen(
                hireId: state.pathParameters['id']!,
                pollInterval: _poll,
                openUrl: (url) async => _opened.add(url),
                copyText: (text) async => _copied.add(text),
                now: now ?? () => _now,
              ),
        ),
      ),
      GoRoute(
        path: '/market',
        builder: (_, _) => const Scaffold(body: Text('market')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    AppScope(
      catalog: AgentCatalog(const InMemoryAgentRepository(testAgents)),
      wallet:
          controller ??
          WalletController(wallet ?? TestWallet(initialAddress: _consumer)),
      deployGateway: FakeDeployGateway(),
      studioGateway: FakeStudioGateway(),
      hireGateway: gateway,
      hireFlowStore: MemoryHireFlowStore(),
      locale: LocaleController(
        store: MemoryLocaleStore(),
        initial: const Locale('en'),
      ),
      child: MaterialApp.router(
        theme: Puls3Theme.dark(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

Finder _status(String label) => find.descendant(
  of: find.byKey(const ValueKey('hire-detail-status')),
  matching: find.text(label),
);

void main() {
  testWidgets('follows a funded hire from queued to finished, then shows the '
      'failed run and stops', (tester) async {
    final gateway = _ProgressGateway([
      _hire(runtimeStatus: 'queued'),
      _hire(runtimeStatus: 'running'),
      _hire(runtimeStatus: 'running', runFinished: true),
      _hire(runtimeStatus: 'failed', failureReason: 'must not be read'),
    ]);
    await _pumpDetail(tester, gateway: gateway);

    expect(gateway.reads.first, (3, _consumer));
    expect(find.text('Hire #3'), findsOneWidget);
    expect(_status('Funded · Queued'), findsOneWidget);
    expect(find.text('Queued: the agent starts shortly.'), findsOneWidget);
    expect(find.text('Answer ticket 42'), findsOneWidget);
    expect(find.text('Held in escrow'), findsOneWidget);
    expect(find.byKey(const ValueKey('hire-detail-result')), findsNothing);

    await tester.pump(_poll);
    await tester.pump();
    expect(_status('Funded · Running'), findsOneWidget);
    expect(find.text('The agent is working on your task.'), findsOneWidget);

    await tester.pump(_poll);
    await tester.pump();
    expect(_status('Funded · Recording'), findsOneWidget);
    expect(
      find.text(
        'The agent finished. Waiting for the result to be recorded on '
        'Stellar.',
      ),
      findsOneWidget,
    );
    // The result stays hidden until `submit` confirms.
    expect(find.byKey(const ValueKey('hire-detail-result')), findsNothing);
    expect(gateway.reads, hasLength(3));

    // Still waiting for the agent's submit: it keeps polling.
    await tester.pump(_poll);
    await tester.pump();
    expect(gateway.reads, hasLength(4));
    expect(_status('Funded · Run failed'), findsOneWidget);
    expect(find.byKey(const ValueKey('hire-detail-reject')), findsOneWidget);

    // A failed run keeps polling until the client rejects.
    await tester.pump(_poll);
    await tester.pump();
    expect(gateway.reads, hasLength(5));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a submit that cannot land shows the reason and offers Reject '
      'and refund', (tester) async {
    final gateway = _ProgressGateway([
      _hire(
        runtimeStatus: 'running',
        runFinished: true,
        submitErrorCode: 'EscrowCallFailed',
        expiresAt: _now.add(const Duration(hours: 20)),
      ),
    ]);
    await _pumpDetail(tester, gateway: gateway);

    expect(_status('Funded · Recording'), findsOneWidget);
    expect(
      find.text(
        'The result could not be recorded on Stellar after several attempts.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('hire-detail-reject')), findsOneWidget);
    // Not expired yet: no claim refund button.
    expect(find.byKey(const ValueKey('hire-detail-claim')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('hire-detail-reject')));
    await tester.pump();
    await tester.pump();

    expect(gateway.prepared, contains(('reject', defaultRejectReason)));
    expect(
      gateway.submitted,
      contains((3, 'reject', 'signed:AAAA-reject')),
    );
  });

  testWidgets('a funded hire past expiry offers a claim refund signed by the '
      'consumer', (tester) async {
    final gateway = _ProgressGateway([
      _hire(
        runtimeStatus: 'running',
        runFinished: true,
        expiresAt: _now.subtract(const Duration(minutes: 1)),
      ),
    ]);
    final wallet = TestWallet(initialAddress: _consumer);
    await _pumpDetail(tester, gateway: gateway, wallet: wallet);

    expect(find.byKey(const ValueKey('hire-detail-claim')), findsOneWidget);
    expect(
      find.text(
        'The job expired. Claim the refund with your wallet; no server key '
        'is needed.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('hire-detail-claim')));
    await tester.pump();
    await tester.pump();

    expect(wallet.expected, ['claimRefund job=9']);
    expect(gateway.prepared, contains(('claimRefund', '')));
    expect(
      gateway.submitted,
      contains((3, 'claimRefund', 'signed:AAAA-claimRefund')),
    );
  });

  testWidgets('Copy copies the result; the payment opens on StellarExpert', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      gateway: _ProgressGateway([
        _hire(status: 'completed', result: 'Ticket 42 answered.'),
      ]),
    );

    await tester.tap(find.byKey(const ValueKey('hire-detail-copy')));
    await tester.pump();
    expect(_copied, ['Ticket 42 answered.']);
    expect(find.text('Result copied'), findsOneWidget);

    await tester.tap(find.text('View payment on StellarExpert'));
    await tester.pump();
    expect(_opened.single.toString(), endsWith('/tx/$_fundHash'));
  });

  testWidgets('prefers the explorer link the server built', (tester) async {
    await _pumpDetail(
      tester,
      gateway: _ProgressGateway([
        _hire(
          status: 'completed',
          paymentExplorerUrl: 'https://example.test/tx/1',
        ),
      ]),
    );
    await tester.tap(find.text('View payment on StellarExpert'));
    await tester.pump();
    expect(_opened.single.toString(), 'https://example.test/tx/1');
  });

  testWidgets('a failed run shows its reason and how to get the refund back', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      gateway: _ProgressGateway([
        _hire(runtimeStatus: 'failed', failureReason: 'The model timed out.'),
      ]),
    );
    expect(_status('Funded · Run failed'), findsOneWidget);
    expect(find.text('The model timed out.'), findsOneWidget);
    expect(
      find.textContaining('Reject it to refund now'),
      findsOneWidget,
    );
  });

  testWidgets('closed hires use the #10 names and stop polling', (
    tester,
  ) async {
    final cases = {
      _hire(status: 'completed'): 'Completed',
      _hire(status: 'submitted', result: 'done'): 'Submitted',
      _hire(status: 'rejected', rejectedFrom: 'funded'): 'Rejected',
      _hire(
        status: 'rejected',
        rejectedFrom: 'open',
        paymentTransaction: null,
      ): 'Cancelled',
      _hire(status: 'expired'): 'Expired',
      _hire(status: null, paymentTransaction: null): 'Awaiting payment',
    };
    for (final MapEntry(key: hire, value: label) in cases.entries) {
      final gateway = _ProgressGateway([hire]);
      await _pumpDetail(tester, gateway: gateway);
      expect(_status(label), findsOneWidget, reason: label);
      await tester.pump(_poll);
      await tester.pump();
      final polls = hire.stage.isFinal ? 1 : 2;
      expect(gateway.reads, hasLength(polls), reason: label);
    }
    // Unmount the last screen so its poll timer is cancelled.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no payment yet: no explorer button, nothing held', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      gateway: _ProgressGateway([
        _hire(status: 'open', paymentTransaction: null),
      ]),
    );
    expect(find.text('View payment on StellarExpert'), findsNothing);
    expect(find.text('Held in escrow'), findsNothing);
    expect(
      find.text('Waiting for the payment to confirm on Stellar.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });

  group('Sign & fund awaiting payment', () {
    final pay = find.byKey(const ValueKey('hire-detail-pay'));

    testWidgets(
      'status null runs ensureSignedIn, createJob, fund, then reloads',
      (tester) async {
        final wallet = TestWallet(initialAddress: _consumer);
        final gateway = _ProgressGateway([
          _hire(status: null, paymentTransaction: null),
          _hire(status: 'open', paymentTransaction: null),
          _hire(status: 'funded', runtimeStatus: 'queued'),
        ]);
        await _pumpDetail(tester, gateway: gateway, wallet: wallet);

        expect(pay, findsOneWidget);
        expect(find.text('Sign & fund'), findsOneWidget);
        gateway.events.clear();

        await tester.tap(pay);
        await tester.pump();
        await tester.pump();

        expect(gateway.events, [
          'checkFunds:$_consumer:10000000',
          'ensureSignedIn',
          'prepareCreateJob:3',
          'submit:createJob',
          'prepareFund:3',
          'getHire:3',
          'submit:fund',
          'getHire:3',
        ]);
        expect(wallet.signed, ['AAAA-createJob', 'AAAA-fund']);
        expect(wallet.expected, [
          'createJob agent=42 price=10000000',
          'fund job=9 agent=42 price=10000000 reserve=0',
        ]);
        expect(gateway.submitted, [
          (3, 'createJob', 'signed:AAAA-createJob'),
          (3, 'fund', 'signed:AAAA-fund'),
        ]);
        expect(_status('Funded · Queued'), findsOneWidget);
        expect(pay, findsNothing);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets('status open skips createJob and runs fund, then reloads', (
      tester,
    ) async {
      final wallet = TestWallet(initialAddress: _consumer);
      final gateway = _ProgressGateway([
        _hire(status: 'open', paymentTransaction: null),
        _hire(status: 'funded', runtimeStatus: 'queued'),
      ]);
      await _pumpDetail(tester, gateway: gateway, wallet: wallet);

      expect(pay, findsOneWidget);
      gateway.events.clear();

      await tester.tap(pay);
      await tester.pump();
      await tester.pump();

      expect(gateway.events, [
        'checkFunds:$_consumer:10000000',
        'ensureSignedIn',
        'prepareFund:3',
        'submit:fund',
        'getHire:3',
      ]);
      expect(wallet.signed, ['AAAA-fund']);
      expect(gateway.submitted, [(3, 'fund', 'signed:AAAA-fund')]);
      expect(_status('Funded · Queued'), findsOneWidget);
      expect(pay, findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('wallet rejection shows a clear message and resets paying', (
      tester,
    ) async {
      final wallet = TestWallet(initialAddress: _consumer)
        ..rejectPayloadOnce = 'AAAA-fund';
      final gateway = _ProgressGateway([
        _hire(status: 'open', paymentTransaction: null),
        _hire(status: 'open', paymentTransaction: null),
        _hire(status: 'funded', runtimeStatus: 'queued'),
      ]);
      await _pumpDetail(tester, gateway: gateway, wallet: wallet);

      await tester.tap(pay);
      await tester.pump();
      await tester.pump();

      expect(
        find.text(
          'You cancelled the signature in your wallet. No payment was sent.',
        ),
        findsOneWidget,
      );
      expect(gateway.submitted, isEmpty);
      expect(find.text('Sign & fund'), findsOneWidget);

      await tester.tap(pay);
      await tester.pump();
      await tester.pump();

      expect(gateway.submitted, [(3, 'fund', 'signed:AAAA-fund')]);
      expect(_status('Funded · Queued'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets(
      'createJob succeeds then fund signature rejected keeps error, continues polling, and retry skips prepareCreateJob',
      (tester) async {
        final wallet = TestWallet(initialAddress: _consumer)
          ..rejectPayloadOnce = 'AAAA-fund';
        final gateway = _ProgressGateway([
          _hire(status: null, paymentTransaction: null),
          _hire(status: 'open', paymentTransaction: null),
          _hire(status: null, paymentTransaction: null),
          _hire(status: null, paymentTransaction: null),
          _hire(status: 'open', paymentTransaction: null),
          _hire(status: 'funded', runtimeStatus: 'queued'),
        ]);
        await _pumpDetail(tester, gateway: gateway, wallet: wallet);
        gateway.events.clear();

        await tester.tap(pay);
        await tester.pump();
        await tester.pump();

        expect(gateway.events, [
          'checkFunds:$_consumer:10000000',
          'ensureSignedIn',
          'prepareCreateJob:3',
          'submit:createJob',
          'prepareFund:3',
          'getHire:3',
          'getHire:3',
        ]);
        expect(
          find.text(
            'You cancelled the signature in your wallet. No payment was sent.',
          ),
          findsOneWidget,
        );

        // Polling must continue after the error reload and keep the error visible.
        await tester.pump(_poll);
        await tester.pump();
        expect(gateway.events, [
          'checkFunds:$_consumer:10000000',
          'ensureSignedIn',
          'prepareCreateJob:3',
          'submit:createJob',
          'prepareFund:3',
          'getHire:3',
          'getHire:3',
          'getHire:3',
        ]);
        expect(
          find.text(
            'You cancelled the signature in your wallet. No payment was sent.',
          ),
          findsOneWidget,
        );

        gateway.events.clear();
        await tester.tap(pay);
        await tester.pump();
        await tester.pump();

        expect(gateway.events, [
          'checkFunds:$_consumer:10000000',
          'ensureSignedIn',
          'prepareFund:3',
          'getHire:3',
          'submit:fund',
          'getHire:3',
        ]);
        expect(_status('Funded · Queued'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets('hides Sign & fund after fund submit while status stays open', (
      tester,
    ) async {
      final wallet = TestWallet(initialAddress: _consumer);
      final gateway = _ProgressGateway([
        _hire(status: 'open', paymentTransaction: null),
      ]);
      await _pumpDetail(tester, gateway: gateway, wallet: wallet);

      expect(pay, findsOneWidget);
      await tester.tap(pay);
      await tester.pump();
      await tester.pump();

      expect(gateway.submitted, [(3, 'fund', 'signed:AAAA-fund')]);
      expect(pay, findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('shows Sign & fund again when the submitted fund fails', (
      tester,
    ) async {
      final wallet = TestWallet(initialAddress: _consumer);
      final gateway = _ProgressGateway([
        _hire(status: 'open', paymentTransaction: null),
        _hire(status: 'open', paymentTransaction: null),
        _hire(status: 'open', paymentTransaction: null, fundFailed: true),
      ]);
      await _pumpDetail(tester, gateway: gateway, wallet: wallet);

      await tester.tap(pay);
      await tester.pump();
      await tester.pump();
      expect(pay, findsNothing);

      await tester.pump(_poll);
      await tester.pump();

      expect(pay, findsOneWidget);
      await tester.tap(pay);
      await tester.pump();
      await tester.pump();
      expect(gateway.submitted, [
        (3, 'fund', 'signed:AAAA-fund'),
        (3, 'fund', 'signed:AAAA-fund'),
      ]);
      expect(gateway.prepared, isNot(contains(('createJob', ''))));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets(
      'unexpected error after fund submit resets paying without claiming no funds moved',
      (tester) async {
        final wallet = TestWallet(initialAddress: _consumer);
        final gateway = _ProgressGateway([
          _hire(status: 'open', paymentTransaction: null),
        ], failFundSubmit: StateError('connection reset'));
        await _pumpDetail(tester, gateway: gateway, wallet: wallet);

        await tester.tap(pay);
        await tester.pump();

        expect(
          find.text(
            'The payment could not be completed. Check the hire status before '
            'trying again.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('No funds moved'), findsNothing);
        expect(find.textContaining('No payment was sent'), findsNothing);
        expect(find.text('Sign & fund'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'shows registry id, agent wallet, escrow contract, price, and reserve/total when reserve > 0 before Sign & fund',
      (tester) async {
        const agentWallet =
            'GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY';
        final gateway = _ProgressGateway([
          _hire(
            status: null,
            paymentTransaction: null,
            agentRegistryId: 42,
            agentWallet: agentWallet,
            subcontractReserveUsdcStroops: 5000000,
          ),
        ]);
        await _pumpDetail(tester, gateway: gateway);

        expect(find.text('Sign & fund'), findsOneWidget);
        expect(find.text('Registry ID'), findsOneWidget);
        expect(find.text('#42'), findsOneWidget);
        expect(find.text('Destination'), findsOneWidget);
        expect(find.text(shortenAddress(agentWallet)), findsOneWidget);
        expect(find.text('Escrow'), findsOneWidget);
        expect(
          find.text(shortenAddress(defaultEscrowContractAddress)),
          findsOneWidget,
        );
        expect(find.text('Subcontract reserve'), findsOneWidget);
        expect(find.byKey(const ValueKey('hire-detail-total')), findsOneWidget);
        expect(find.text('1.50 USDC'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'hides reserve and total when subcontract reserve is 0',
      (tester) async {
        const agentWallet =
            'GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY';
        final gateway = _ProgressGateway([
          _hire(
            status: null,
            paymentTransaction: null,
            agentRegistryId: 42,
            agentWallet: agentWallet,
          ),
        ]);
        await _pumpDetail(tester, gateway: gateway);

        expect(find.text('Registry ID'), findsOneWidget);
        expect(find.text('#42'), findsOneWidget);
        expect(find.text(shortenAddress(agentWallet)), findsOneWidget);
        expect(
          find.text(shortenAddress(defaultEscrowContractAddress)),
          findsOneWidget,
        );
        expect(find.text('Subcontract reserve'), findsNothing);
        expect(find.byKey(const ValueKey('hire-detail-total')), findsNothing);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'checks funds for price plus reserve before signing and stops on insufficient funds',
      (tester) async {
        final wallet = TestWallet(initialAddress: _consumer);
        final gateway = _ProgressGateway([
          _hire(
            status: 'open',
            paymentTransaction: null,
            subcontractReserveUsdcStroops: 5000000,
          ),
        ], failCheckFunds: const HireInsufficientFunds('Not enough USDC.'));
        await _pumpDetail(tester, gateway: gateway, wallet: wallet);
        gateway.events.clear();

        await tester.tap(pay);
        await tester.pump();
        await tester.pump();

        expect(gateway.checkedFunds, [(_consumer, 15000000)]);
        expect(gateway.prepared, isEmpty);
        expect(wallet.signed, isEmpty);
        expect(find.text('Not enough USDC.'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets('a hire that still names no job is not funded', (tester) async {
      final wallet = TestWallet(initialAddress: _consumer);
      final gateway = _ProgressGateway([
        _hire(status: null, paymentTransaction: null),
      ]);
      await _pumpDetail(tester, gateway: gateway, wallet: wallet);

      await tester.tap(pay);
      await tester.pump();
      await tester.pump();

      expect(wallet.signed, ['AAAA-createJob']);
      expect(
        find.text('This payment could not be signed safely. No funds moved.'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('leaving while the job is read asks for no payment', (
      tester,
    ) async {
      final wallet = TestWallet(initialAddress: _consumer);
      final gateway = _ProgressGateway([
        _hire(status: null, paymentTransaction: null),
        _hire(status: 'open', paymentTransaction: null),
      ]);
      await _pumpDetail(tester, gateway: gateway, wallet: wallet);
      final hold = gateway.holdGetHire = Completer<void>();

      await tester.tap(pay);
      await tester.pump();
      await tester.pump();
      expect(gateway.reads, hasLength(2));

      await tester.pumpWidget(const SizedBox());
      hold.complete();
      await tester.pump();
      expect(wallet.signed, ['AAAA-createJob']);
    });

    testWidgets('a create_job still in flight goes on to fund', (tester) async {
      final wallet = TestWallet(initialAddress: _consumer);
      final gateway = _ProgressGateway([
        _hire(status: null, paymentTransaction: null),
        _hire(status: 'funded', runtimeStatus: 'queued'),
      ], createJobPending: true);
      await _pumpDetail(tester, gateway: gateway, wallet: wallet);
      gateway.events.clear();

      await tester.tap(pay);
      await tester.pump();
      await tester.pump();

      expect(
        gateway.events,
        containsAllInOrder(['prepareFund:3', 'submit:fund']),
      );
      expect(gateway.events, isNot(contains('submit:createJob')));
    });

    testWidgets(
      'resets createJobSent when prepareFund fails so retry prepares createJob again',
      (tester) async {
        final wallet = TestWallet(initialAddress: _consumer);
        final gateway = _ProgressGateway(
          [
            _hire(status: null, paymentTransaction: null),
            _hire(status: null, paymentTransaction: null),
            _hire(status: 'open', paymentTransaction: null),
            _hire(status: 'funded', runtimeStatus: 'queued'),
          ],
          failPrepareFundOnce: const HireBackendUnavailable(
            'The escrow job is taking longer than usual to confirm. '
            'Try again in a moment.',
          ),
        );
        await _pumpDetail(tester, gateway: gateway, wallet: wallet);
        gateway.events.clear();

        await tester.tap(pay);
        await tester.pump();
        await tester.pump();

        expect(gateway.events, [
          'checkFunds:$_consumer:10000000',
          'ensureSignedIn',
          'prepareCreateJob:3',
          'submit:createJob',
          'prepareFund:3',
          'getHire:3',
        ]);
        expect(
          find.text(
            'The escrow job is taking longer than usual to confirm. '
            'Try again in a moment.',
          ),
          findsOneWidget,
        );

        gateway.events.clear();
        await tester.tap(pay);
        await tester.pump();
        await tester.pump();

        expect(gateway.events, [
          'checkFunds:$_consumer:10000000',
          'ensureSignedIn',
          'prepareCreateJob:3',
          'submit:createJob',
          'prepareFund:3',
          'getHire:3',
          'submit:fund',
          'getHire:3',
        ]);
        expect(_status('Funded · Queued'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      },
    );

    for (final (locale, message) in const [
      (
        Locale('en'),
        'The time to review the result is shorter than agreed. '
            'No payment was made.',
      ),
      (
        Locale('es'),
        'El tiempo para revisar el resultado es menor al acordado. '
            'No se hizo ningún pago.',
      ),
      (
        Locale('pt', 'BR'),
        'O tempo para revisar o resultado é menor que o combinado. '
            'Nenhum pagamento foi feito.',
      ),
      (
        Locale('pt', 'PT'),
        'O tempo para rever o resultado é menor do que o combinado. '
            'Não foi feito nenhum pagamento.',
      ),
    ]) {
      testWidgets('a review time shorter than agreed is explained and nothing '
          'is paid (#669, $locale)', (tester) async {
        final wallet = TestWallet(initialAddress: _consumer);
        final gateway = _ProgressGateway([
          _hire(status: 'open', paymentTransaction: null),
          _hire(status: 'open', paymentTransaction: null),
        ], failPrepareFundOnce: const HireApprovalWindowTooShort());
        await _pumpDetail(
          tester,
          gateway: gateway,
          wallet: wallet,
          locale: locale,
        );

        await tester.tap(find.byKey(const ValueKey('hire-detail-pay')));
        await tester.pump();
        await tester.pump();

        expect(find.text(message), findsOneWidget);
        expect(gateway.events, isNot(contains('submit:fund')));
        expect(wallet.signed, isEmpty);
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets(
      'pay error persists across scheduled polls while awaitingPayment and clears once funded',
      (tester) async {
        final wallet = TestWallet(initialAddress: _consumer)
          ..rejectPayloadOnce = 'AAAA-fund';
        final gateway = _ProgressGateway([
          _hire(status: 'open', paymentTransaction: null),
          _hire(status: 'open', paymentTransaction: null),
          _hire(status: 'open', paymentTransaction: null),
          _hire(status: 'funded', runtimeStatus: 'queued'),
        ]);
        await _pumpDetail(tester, gateway: gateway, wallet: wallet);

        await tester.tap(pay);
        await tester.pump();
        await tester.pump();

        expect(
          find.text(
            'You cancelled the signature in your wallet. No payment was sent.',
          ),
          findsOneWidget,
        );

        // Next scheduled poll still sees awaitingPayment: error stays visible.
        await tester.pump(_poll);
        await tester.pump();
        expect(
          find.text(
            'You cancelled the signature in your wallet. No payment was sent.',
          ),
          findsOneWidget,
        );

        // Following poll sees funded: error clears automatically.
        await tester.pump(_poll);
        await tester.pump();
        expect(_status('Funded · Queued'), findsOneWidget);
        expect(
          find.text(
            'You cancelled the signature in your wallet. No payment was sent.',
          ),
          findsNothing,
        );
        await tester.pumpWidget(const SizedBox());
      },
    );
  });

  testWidgets('a plain hire shows no subcontract receipt (#334)', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      gateway: _ProgressGateway([_hire(status: 'completed', result: 'Done')]),
    );
    expect(find.byKey(const ValueKey('hire-receipt')), findsNothing);
    expect(find.text('No subcontracts yet.'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a hire with a reserve shows its receipt and opens a line on '
      'StellarExpert (#334)', (tester) async {
    const hash =
        'c0ffee0000000000000000000000000000000000000000000000000000000001';
    final base = _hire(status: 'completed', result: 'Done');
    await _pumpDetail(
      tester,
      gateway: _ProgressGateway([
        HireProgress(
          hireId: base.hireId,
          agentName: base.agentName,
          priceUsdcStroops: base.priceUsdcStroops,
          input: base.input,
          status: base.status,
          result: base.result,
          paymentTransaction: base.paymentTransaction,
          subcontractReserveUsdcStroops: 30000000,
          receipt: [
            HireReceiptEntry(
              id: 1,
              providerAgentId: 19,
              providerWallet: 'GPROVIDER',
              budgetUsdcStroops: 20000000,
              state: 'funded',
              createTransaction: hash,
              relatedParty: true,
              justification: 'Best rated translator',
              createdAt: DateTime.utc(2026, 11, 24),
            ),
          ],
        ),
      ]),
    );
    expect(find.byKey(const ValueKey('hire-receipt-line-1')), findsOneWidget);
    expect(find.text('Related party'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('hire-receipt-opened-1')),
    );
    await tester.tap(find.byKey(const ValueKey('hire-receipt-opened-1')));
    await tester.pump();
    expect(_opened.single.toString(), endsWith('/tx/$hash'));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an unknown or foreign hire is "Hire not found"', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      gateway: _ProgressGateway([const HireNotFound()]),
    );
    expect(find.text('Hire not found'), findsOneWidget);

    await tester.tap(find.text('Back to Marketplace'));
    await tester.pumpAndSettle();
    expect(find.text('market'), findsOneWidget);
  });

  testWidgets('an id that is not a hire id asks nothing', (tester) async {
    final gateway = _ProgressGateway([_hire()]);
    await _pumpDetail(tester, gateway: gateway, id: 'abc');
    expect(find.text('Hire not found'), findsOneWidget);
    expect(gateway.reads, isEmpty);
  });

  testWidgets('without a wallet it asks to connect, then loads the hire', (
    tester,
  ) async {
    final gateway = _ProgressGateway([_hire(status: 'completed')]);
    await _pumpDetail(tester, gateway: gateway, wallet: TestWallet());
    expect(find.text('Connect your wallet'), findsOneWidget);
    expect(gateway.reads, isEmpty);

    await tester.tap(find.text('Connect wallet'));
    await tester.pump();
    await tester.pump();
    expect(gateway.reads.single.$2, 'GTESTUSERWALLET1234567890');
    expect(_status('Completed'), findsOneWidget);
  });

  testWidgets('no session: the wallet signs in, then the hire loads', (
    tester,
  ) async {
    final wallet = TestWallet(initialAddress: _consumer);
    final gateway = _ProgressGateway([
      const HireNotSignedIn(),
      _hire(status: 'completed'),
    ]);
    await _pumpDetail(tester, gateway: gateway, wallet: wallet);
    expect(find.text('Sign in to see this hire'), findsOneWidget);

    await tester.tap(find.text('Sign in with wallet'));
    await tester.pump();
    await tester.pump();

    expect(wallet.challenges, ['challenge']);
    expect(gateway.signIns, [_consumer]);
    expect(_status('Completed'), findsOneWidget);
  });

  testWidgets('a session that appears after the address reloads the hire, '
      'with no second sign-in', (tester) async {
    final wallet = TestWallet(initialAddress: _consumer);
    final controller = WalletController(wallet, signIn: _SignIn());
    final gateway = _ProgressGateway([
      const HireNotSignedIn(),
      _hire(status: 'completed'),
    ]);
    await _pumpDetail(tester, gateway: gateway, controller: controller);
    expect(find.text('Sign in to see this hire'), findsOneWidget);

    await tester.runAsync(controller.ensureSession);
    await tester.pump();
    await tester.pump();

    expect(wallet.challenges, ['session-challenge']);
    expect(gateway.signIns, isEmpty);
    expect(_status('Completed'), findsOneWidget);
  });

  testWidgets('a declined sign-in says so and can be retried', (tester) async {
    final wallet = TestWallet(initialAddress: _consumer)
      ..failNextChallenge = const WalletSignatureRejected();
    final gateway = _ProgressGateway([
      const HireNotSignedIn(),
      _hire(status: 'completed'),
    ]);
    await _pumpDetail(tester, gateway: gateway, wallet: wallet);

    await tester.tap(find.text('Sign in with wallet'));
    await tester.pump();
    expect(
      find.text('You cancelled the sign-in in your wallet.'),
      findsOneWidget,
    );
    expect(gateway.signIns, isEmpty);

    await tester.tap(find.text('Sign in with wallet'));
    await tester.pump();
    await tester.pump();
    expect(_status('Completed'), findsOneWidget);
  });

  testWidgets('a failed first load shows Retry', (tester) async {
    final gateway = _ProgressGateway([
      const HireBackendUnavailable('Stellar Testnet could not be reached.'),
      _hire(status: 'completed'),
    ]);
    await _pumpDetail(tester, gateway: gateway);
    expect(find.text('Could not load this hire'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();
    expect(_status('Completed'), findsOneWidget);
  });

  testWidgets('a failed refresh keeps the last status with a Retry banner', (
    tester,
  ) async {
    final gateway = _ProgressGateway([
      _hire(runtimeStatus: 'running'),
      const HireBackendUnavailable('Stellar Testnet could not be reached.'),
      _hire(runtimeStatus: 'running', result: 'Ticket 42 answered.'),
    ]);
    await _pumpDetail(tester, gateway: gateway);

    await tester.pump(_poll);
    await tester.pump();
    expect(_status('Funded · Running'), findsOneWidget);
    expect(find.text('Showing the last known status'), findsOneWidget);

    // A failed refresh stops polling until Retry.
    await tester.pump(_poll * 3);
    expect(gateway.reads, hasLength(2));

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Showing the last known status'), findsNothing);
    expect(find.text('Ticket 42 answered.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the app routes /hires/:id to the hire detail', (tester) async {
    await pumpApp(tester, location: '/hires/3');
    // The default wallet is not connected yet.
    expect(find.text('Connect your wallet'), findsOneWidget);
  });

  testWidgets('submitted hire: Approve signs complete and shows Completed', (
    tester,
  ) async {
    final wallet = TestWallet(initialAddress: _consumer);
    final gateway = _ProgressGateway([
      _hire(
        status: 'submitted',
        result: 'Ticket 42 answered.',
        approvalDeadline: _now.add(const Duration(hours: 1)),
      ),
      _hire(
        status: 'completed',
        result: 'Ticket 42 answered.',
        decisionTransaction: _decisionHash,
      ),
    ]);
    await _pumpDetail(tester, gateway: gateway, wallet: wallet);

    expect(_status('Submitted'), findsOneWidget);
    expect(find.byKey(const ValueKey('hire-detail-approve')), findsOneWidget);
    expect(find.byKey(const ValueKey('hire-detail-reject')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('hire-detail-approve')));
    await tester.pump();
    await tester.pump();

    expect(wallet.signed, ['AAAA-complete']);
    expect(wallet.expected, [
      'complete job=9 agent=42 price=10000000 result=Ticket 42 answered.',
    ]);
    expect(gateway.prepared, [('complete', '')]);
    expect(gateway.submitted.single.$2, 'complete');
    expect(gateway.submitted.single.$3, 'signed:AAAA-complete');
    expect(_status('Completed'), findsOneWidget);
    expect(find.byKey(const ValueKey('hire-detail-approve')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('hire-detail-decision')));
    await tester.pump();
    expect(_opened.single.toString(), endsWith('/tx/$_decisionHash'));
  });

  testWidgets('a refused decision keeps its error and reloads the hire', (
    tester,
  ) async {
    final wallet = TestWallet(initialAddress: _consumer)
      ..refuseOnce = const WalletInvalidPayload('stale');
    final gateway = _ProgressGateway([
      _hire(runtimeStatus: 'failed', failureReason: 'The model timed out.'),
      _hire(status: 'submitted', result: 'Ticket 42 answered.'),
    ]);
    await _pumpDetail(tester, gateway: gateway, wallet: wallet);

    await tester.tap(find.byKey(const ValueKey('hire-detail-reject')));
    await tester.pump();
    await tester.pump();

    expect(gateway.submitted, isEmpty);
    expect(_status('Submitted'), findsOneWidget);
    expect(
      find.text('This payment could not be signed safely. No funds moved.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Reject and refund on submitted shows Rejected with the tx', (
    tester,
  ) async {
    final wallet = TestWallet(initialAddress: _consumer);
    final gateway = _ProgressGateway([
      _hire(
        status: 'submitted',
        result: 'Ticket 42 answered.',
        approvalDeadline: _now.add(const Duration(hours: 1)),
      ),
      _hire(
        status: 'rejected',
        rejectedFrom: 'submitted',
        result: 'Ticket 42 answered.',
        decisionTransaction: _decisionHash,
      ),
    ]);
    await _pumpDetail(tester, gateway: gateway, wallet: wallet);

    await tester.enterText(
      find.byKey(const ValueKey('hire-detail-reject-reason')),
      'Not what I asked',
    );
    await tester.tap(find.byKey(const ValueKey('hire-detail-reject')));
    await tester.pump();
    await tester.pump();

    expect(gateway.prepared, [('reject', 'Not what I asked')]);
    expect(wallet.signed, ['AAAA-reject']);
    expect(wallet.expected, [
      'reject job=9 agent=42 price=10000000 result=Ticket 42 answered. '
          'reason=Not what I asked',
    ]);
    expect(_status('Rejected'), findsOneWidget);
    expect(
      find.text('This hire was rejected. The escrow returned the USDC to you.'),
      findsOneWidget,
    );
  });

  testWidgets('a failed run offers Reject and refund', (tester) async {
    final wallet = TestWallet(initialAddress: _consumer);
    final gateway = _ProgressGateway([
      _hire(runtimeStatus: 'failed', failureReason: 'The model timed out.'),
      _hire(
        status: 'rejected',
        rejectedFrom: 'funded',
        failureReason: 'The model timed out.',
      ),
    ]);
    await _pumpDetail(tester, gateway: gateway, wallet: wallet);

    expect(find.byKey(const ValueKey('hire-detail-approve')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('hire-detail-reject')));
    await tester.pump();
    await tester.pump();
    expect(gateway.prepared, [('reject', defaultRejectReason)]);
    expect(_status('Rejected'), findsOneWidget);
  });

  testWidgets('after the approval deadline Reject is hidden', (tester) async {
    await _pumpDetail(
      tester,
      gateway: _ProgressGateway([
        _hire(
          status: 'submitted',
          result: 'done',
          approvalDeadline: _now.subtract(const Duration(minutes: 1)),
        ),
      ]),
    );
    expect(find.byKey(const ValueKey('hire-detail-approve')), findsNothing);
    expect(find.byKey(const ValueKey('hire-detail-reject')), findsNothing);
    expect(
      find.byKey(const ValueKey('hire-detail-deadline-passed')),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a declined wallet signature stays on the hire', (tester) async {
    final wallet = TestWallet(initialAddress: _consumer)
      ..failNextSignature = const WalletSignatureRejected();
    final gateway = _ProgressGateway([
      _hire(
        status: 'submitted',
        result: 'done',
        approvalDeadline: _now.add(const Duration(hours: 1)),
      ),
    ]);
    await _pumpDetail(tester, gateway: gateway, wallet: wallet);

    await tester.tap(find.byKey(const ValueKey('hire-detail-approve')));
    await tester.pump();
    expect(
      find.text(
        'You cancelled the signature in your wallet. Nothing was sent.',
      ),
      findsOneWidget,
    );
    expect(_status('Submitted'), findsOneWidget);
    expect(gateway.submitted, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a relay error keeps the hire and can be retried', (
    tester,
  ) async {
    final wallet = TestWallet(initialAddress: _consumer);
    final gateway = _ProgressGateway(
      [
        _hire(
          status: 'submitted',
          result: 'done',
          approvalDeadline: _now.add(const Duration(hours: 1)),
        ),
      ],
      failSubmit: const HireBackendUnavailable(
        'Stellar Testnet could not be reached.',
      ),
    );
    await _pumpDetail(tester, gateway: gateway, wallet: wallet);

    await tester.tap(find.byKey(const ValueKey('hire-detail-approve')));
    await tester.pump();
    expect(find.text('Stellar Testnet could not be reached.'), findsOneWidget);
    expect(_status('Submitted'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a demo hire labels the flow and has no explorer link', (
    tester,
  ) async {
    final wallet = TestWallet(initialAddress: _consumer);
    final gateway = _ProgressGateway([
      _hire(
        status: 'submitted',
        result: 'Demo result. No funds moved.',
        approvalDeadline: _now.add(const Duration(hours: 1)),
      ),
      _hire(
        status: 'completed',
        result: 'Demo result. No funds moved.',
      ),
    ], isDemo: true);
    await _pumpDetail(tester, gateway: gateway, wallet: wallet);

    expect(find.byKey(const ValueKey('hire-detail-demo')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('hire-detail-approve')));
    await tester.pump();
    await tester.pump();
    expect(_status('Completed'), findsOneWidget);
    expect(find.byKey(const ValueKey('hire-detail-decision')), findsNothing);
  });

  group('F7 rate a completed hire', () {
    final rate = find.byKey(const ValueKey('hire-detail-rate'));
    final send = find.byKey(const ValueKey('rate-send'));
    final comment = find.byKey(const ValueKey('rate-comment'));
    final sheetError = find.byKey(const ValueKey('rate-error'));

    bool sendEnabled(WidgetTester tester) =>
        tester
            .widget<TextButton>(
              find.descendant(of: send, matching: find.byType(TextButton)),
            )
            .onPressed !=
        null;

    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(rate);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    Future<void> pickScore(WidgetTester tester, int score) async {
      await tester.tap(find.byKey(ValueKey('score-star-$score')));
      await tester.pump();
    }

    testWidgets('Rate shows only on a completed hire with no rating', (
      tester,
    ) async {
      final cases = {
        _hire(runtimeStatus: 'running'): false,
        _hire(
          status: 'submitted',
          result: 'done',
          approvalDeadline: _now.add(const Duration(hours: 1)),
        ): false,
        _hire(status: 'rejected', rejectedFrom: 'submitted'): false,
        _hire(status: 'expired'): false,
        _hire(
          status: 'completed',
          feedbackTransaction: _feedbackHash,
          feedbackState: 'confirmed',
        ): false,
        _hire(status: 'completed'): true,
        // A failed rating can be sent again.
        _hire(status: 'completed', feedbackState: 'failed'): true,
        // Unless its outcome is unknown: the relay refuses a new one.
        _hire(
          status: 'completed',
          feedbackState: 'failed',
          feedbackErrorCode: 'OutcomeUnknown',
        ): false,
      };
      for (final MapEntry(key: hire, value: shown) in cases.entries) {
        await _pumpDetail(tester, gateway: _ProgressGateway([hire]));
        expect(
          rate,
          shown ? findsOneWidget : findsNothing,
          reason: '${hire.status} ${hire.feedbackState}',
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('a reloaded rated hire shows the score from the server', (
      tester,
    ) async {
      await _pumpDetail(
        tester,
        gateway: _ProgressGateway([
          _hire(
            status: 'completed',
            result: 'done',
            feedbackTransaction: _feedbackHash,
            feedbackState: 'confirmed',
            feedbackScore: 4,
          ),
        ]),
      );

      final score = tester.widget<ScorePicker>(
        find.byKey(const ValueKey('hire-detail-score')),
      );
      expect(score.score, 4);
      expect(find.text('Rating saved'), findsOneWidget);
    });

    testWidgets('pick a score, comment, sign: S06 shows the rating once the '
        'tracker confirms it, then stops polling', (tester) async {
      final wallet = TestWallet(initialAddress: _consumer);
      final gateway = _ProgressGateway([
        _hire(status: 'completed', result: 'done'),
        _hire(
          status: 'completed',
          result: 'done',
          feedbackTransaction: _feedbackHash,
          feedbackState: 'submitted',
        ),
        _hire(
          status: 'completed',
          result: 'done',
          feedbackTransaction: _feedbackHash,
          feedbackState: 'confirmed',
        ),
      ]);
      await _pumpDetail(tester, gateway: gateway, wallet: wallet);
      await openSheet(tester);

      expect(find.text('Rate Support Relay'), findsOneWidget);
      expect(sendEnabled(tester), isFalse);

      await pickScore(tester, 5);
      await tester.enterText(comment, '  Fast and right.  ');
      await tester.pump();
      expect(sendEnabled(tester), isTrue);

      await tester.tap(send);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(gateway.ratings, [(3, 5, 'Fast and right.')]);
      expect(wallet.signed, ['AAAA-feedback']);
      expect(wallet.expected, ['feedback agent=42 score=5']);
      expect(gateway.relayedRatings, [(3, 'signed:AAAA-feedback')]);
      expect(send, findsNothing);
      expect(rate, findsNothing);
      expect(
        find.text('Rating sent. Waiting for Stellar to confirm it.'),
        findsOneWidget,
      );

      await tester.pump(_poll);
      await tester.pump();
      expect(find.text('Rating saved'), findsOneWidget);
      expect(find.byKey(const ValueKey('hire-detail-score')), findsOneWidget);
      final reads = gateway.reads.length;

      // Completed and confirmed: nothing left to poll.
      await tester.pump(_poll * 3);
      expect(gateway.reads, hasLength(reads));

      await tester.tap(find.byKey(const ValueKey('hire-detail-feedback')));
      await tester.pump();
      expect(_opened.single.toString(), endsWith('/tx/$_feedbackHash'));
    });

    testWidgets('a rating that fails on chain says so, and Rate is offered '
        'again', (tester) async {
      final gateway = _ProgressGateway([
        _hire(
          status: 'completed',
          result: 'done',
          feedbackTransaction: _feedbackHash,
          feedbackState: 'submitted',
        ),
        _hire(
          status: 'completed',
          result: 'done',
          feedbackState: 'failed',
          feedbackErrorCode: 'TransactionFailed',
        ),
      ]);
      await _pumpDetail(tester, gateway: gateway);
      expect(
        find.text('Rating sent. Waiting for Stellar to confirm it.'),
        findsOneWidget,
      );
      expect(rate, findsNothing);

      await tester.pump(_poll);
      await tester.pump();

      expect(
        find.text(
          'Your rating did not go through (TransactionFailed). '
          'Try again.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Rating sent. Waiting for Stellar to confirm it.'),
        findsNothing,
      );
      expect(rate, findsOneWidget);
    });

    testWidgets('a rating whose outcome is unknown pauses Rate and says why', (
      tester,
    ) async {
      await _pumpDetail(
        tester,
        gateway: _ProgressGateway([
          _hire(
            status: 'completed',
            result: 'done',
            feedbackState: 'failed',
            feedbackErrorCode: 'OutcomeUnknown',
          ),
        ]),
      );

      expect(
        find.byKey(const ValueKey('hire-detail-rating-failed')),
        findsOneWidget,
      );
      expect(
        find.textContaining('could not confirm whether your rating'),
        findsOneWidget,
      );
      expect(rate, findsNothing);
    });

    testWidgets('the server refusing a rating shows translated copy, not the '
        'raw server text', (tester) async {
      final cases = <HireGatewayException, String>{
        const HireOwnerCannotRate(): 'The owner of this agent cannot rate it.',
        const HireNotRatable(): 'Only a completed hire can be rated.',
        const HireInvalidRating():
            'Pick a score from 1 to 5 and keep the comment to 500 characters.',
        const HireRatingInProgress():
            'A rating for this hire is still being confirmed. Check back in a '
            'moment.',
      };
      for (final MapEntry(key: failure, value: copy) in cases.entries) {
        final wallet = TestWallet(initialAddress: _consumer);
        final gateway = _ProgressGateway([_hire(status: 'completed')])
          ..failFeedback = failure;
        await _pumpDetail(tester, gateway: gateway, wallet: wallet);
        await openSheet(tester);
        await pickScore(tester, 4);
        await tester.tap(send);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(sheetError, findsOneWidget, reason: '$failure');
        expect(find.text(copy), findsOneWidget, reason: '$failure');
        expect(wallet.signed, isEmpty);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('the limit and the counter use the trimmed text in the '
        "server's unit", (tester) async {
      final counter = find.byKey(const ValueKey('rate-comment-counter'));
      await _pumpDetail(
        tester,
        gateway: _ProgressGateway([_hire(status: 'completed')]),
      );
      await openSheet(tester);
      await pickScore(tester, 4);

      // 500 characters plus surrounding spaces: the server gets 500.
      await tester.enterText(comment, '   ${'x' * 500}   ');
      await tester.pump();
      expect(find.text('Keep the comment to 500 characters.'), findsNothing);
      expect(tester.widget<Text>(counter).data, '500/500');
      expect(sendEnabled(tester), isTrue);

      // An emoji is two UTF-16 code units, as the server counts it: the
      // counter and the error agree.
      await tester.enterText(comment, '😀' * 251);
      await tester.pump();
      expect(tester.widget<Text>(counter).data, '502/500');
      expect(find.text('Keep the comment to 500 characters.'), findsOneWidget);
      expect(sendEnabled(tester), isFalse);
    });

    testWidgets('a comment over 500 characters shows an inline error and '
        'disables Send', (tester) async {
      await _pumpDetail(
        tester,
        gateway: _ProgressGateway([_hire(status: 'completed')]),
      );
      await openSheet(tester);
      await pickScore(tester, 4);

      await tester.enterText(comment, 'x' * 501);
      await tester.pump();
      expect(
        find.text('Keep the comment to 500 characters.'),
        findsOneWidget,
      );
      expect(sendEnabled(tester), isFalse);

      await tester.enterText(comment, 'x' * 500);
      await tester.pump();
      expect(find.text('Keep the comment to 500 characters.'), findsNothing);
      expect(sendEnabled(tester), isTrue);
    });

    testWidgets('a declined signature stays on the sheet: "Rating not sent"', (
      tester,
    ) async {
      final wallet = TestWallet(initialAddress: _consumer)
        ..failNextSignature = const WalletSignatureRejected();
      final gateway = _ProgressGateway([_hire(status: 'completed')]);
      await _pumpDetail(tester, gateway: gateway, wallet: wallet);
      await openSheet(tester);
      await pickScore(tester, 3);

      await tester.tap(send);
      await tester.pump();
      await tester.pump();

      expect(
        find.text(
          'Rating not sent: you cancelled the signature in your wallet.',
        ),
        findsOneWidget,
      );
      expect(send, findsOneWidget);
      expect(gateway.relayedRatings, isEmpty);

      // The same sheet can try again.
      await tester.tap(send);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(gateway.relayedRatings, hasLength(1));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('an already rated hire stays on the sheet with the F7 copy', (
      tester,
    ) async {
      final gateway = _ProgressGateway([_hire(status: 'completed')])
        ..failFeedback = const HireAlreadyRated();
      await _pumpDetail(tester, gateway: gateway);
      await openSheet(tester);
      await pickScore(tester, 5);

      await tester.tap(send);
      await tester.pump();
      await tester.pump();

      expect(
        tester.widget<Text>(sheetError).data,
        'You already rated this hire.',
      );
      expect(send, findsOneWidget);
    });

    testWidgets('the server refusing the wallet asks for the one that hired', (
      tester,
    ) async {
      final gateway = _ProgressGateway([_hire(status: 'completed')])
        ..failFeedback = const HireWrongWallet();
      await _pumpDetail(tester, gateway: gateway);
      await openSheet(tester);
      await pickScore(tester, 2);

      await tester.tap(send);
      await tester.pump();
      await tester.pump();

      expect(find.text('Rate with the wallet that hired.'), findsOneWidget);
      expect(send, findsOneWidget);
    });

    testWidgets('another connected wallet cannot sign: "Rate with the wallet '
        'that hired"', (tester) async {
      final wallet = TestWallet(initialAddress: 'GSOMEONEELSE');
      final gateway = _ProgressGateway([_hire(status: 'completed')]);
      await _pumpDetail(
        tester,
        gateway: gateway,
        wallet: wallet,
        page: () => RateHireSheet(
          hire: _hire(status: 'completed'),
          consumer: _consumer,
        ),
      );
      await tester.pump();
      await pickScore(tester, 5);

      await tester.tap(send);
      await tester.pump();

      expect(find.text('Rate with the wallet that hired.'), findsOneWidget);
      expect(wallet.signed, isEmpty);
      expect(gateway.ratings, isEmpty);
      expect(gateway.signIns, isEmpty);
    });

    testWidgets('a hire rated before this visit says so, with its tx', (
      tester,
    ) async {
      await _pumpDetail(
        tester,
        gateway: _ProgressGateway([
          _hire(
            status: 'completed',
            feedbackTransaction: _feedbackHash,
            feedbackState: 'confirmed',
          ),
        ]),
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('hire-detail-rating')))
            .data,
        'You already rated this hire.',
      );
      expect(find.byKey(const ValueKey('hire-detail-score')), findsNothing);
      expect(rate, findsNothing);

      await tester.tap(find.byKey(const ValueKey('hire-detail-feedback')));
      await tester.pump();
      expect(_opened.single.toString(), endsWith('/tx/$_feedbackHash'));
    });
  });
}
