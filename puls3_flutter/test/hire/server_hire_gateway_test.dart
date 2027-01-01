import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:puls3_client/puls3_client.dart';
import 'package:puls3_flutter/src/hire/hire_gateway.dart';
import 'package:puls3_flutter/src/hire/server_hire_gateway.dart';
import 'package:puls3_flutter/src/wallet/wallet_port.dart';
import 'package:puls3_flutter/src/hire/wallet_funds.dart';

const _consumer = 'GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY';

Hire _hire(int id) => Hire(
  id: id,
  agentId: 9,
  consumer: _consumer,
  price: 45000000,
  manifestVersion: 1,
);

PreparedTransaction _prepared(
  String purpose, {
  String? xdr = 'AAAA-unsigned',
}) => PreparedTransaction(
  preparationId: 'prep-$purpose',
  purpose: purpose,
  signer: _consumer,
  networkPassphrase: 'Test SDF Network ; September 2015',
  unsignedTransactionXdr: xdr,
  expiresAt: DateTime(2030),
);

HireDetail _detail(
  String state, {
  String? errorCode,
  String? feedbackReference,
  ChainSubmission? feedbackSubmission,
  int? feedbackScore,
}) => HireDetail(
  hire: _hire(3).copyWith(feedbackReference: feedbackReference),
  feedbackSubmission: feedbackSubmission,
  feedbackScore: feedbackScore,
  agent: AgentSummary(
    id: 'agt-003',
    registryId: 9,
    name: 'Soroban Auditor',
    description: 'Reviews contracts',
    skills: ['security'],
    priceUsdcStroops: 45000000,
  ),
  input: 'Audit this',
  escrowSubmission: ChainSubmission(
    preparationId: 'prep-fund',
    purpose: 'fund',
    transaction: 'abc123',
    state: state,
    errorCode: errorCode,
    explorerUrl: 'https://stellar.expert/explorer/testnet/tx/abc123',
    updatedAt: DateTime(2030),
  ),
);

const _feedbackHash =
    'fee0000000000000000000000000000000000000000000000000000000000001';

ChainSubmission _feedback(String state, {String? errorCode}) => ChainSubmission(
  preparationId: 'prep-giveFeedback',
  purpose: 'giveFeedback',
  transaction: _feedbackHash,
  state: state,
  errorCode: errorCode,
  explorerUrl: 'https://stellar.expert/explorer/testnet/tx/$_feedbackHash',
  updatedAt: DateTime(2030),
);

ServerHireGateway _gateway({
  CreateHireCall? createHire,
  PrepareEscrowCall? prepareCreateJob,
  PrepareEscrowCall? prepareFund,
  PrepareEscrowCall? prepareComplete,
  PrepareRejectCall? prepareReject,
  PrepareClaimRefundCall? prepareClaimRefund,
  SubmitEscrowCall? submit,
  GetHireCall? getHire,
  PrepareFeedbackCall? prepareFeedback,
  SubmitFeedbackCall? submitFeedback,
  ReadWalletFunds? readFunds,
  GetHireTermsCall? getHireTerms,
  Duration confirmationTimeout = const Duration(seconds: 1),
}) => ServerHireGateway(
  readFunds: readFunds,
  getHireTerms: getHireTerms,
  createHire:
      createHire ??
      (_, _, _, _, {subcontractReserve, allowRelatedParty}) async =>
          CreateHireResult(
            hire: _hire(3),
            preparedCreateJob: _prepared('createJob'),
          ),
  prepareCreateJob: prepareCreateJob ?? (_) async => _prepared('createJob'),
  prepareFund: prepareFund ?? (_) async => _prepared('fund'),
  prepareComplete: prepareComplete ?? (_) async => _prepared('complete'),
  prepareReject: prepareReject ?? (_, _) async => _prepared('reject'),
  prepareClaimRefund:
      prepareClaimRefund ?? (_) async => _prepared('claimRefund'),
  submitEscrowCall: submit ?? (_, _, _) async => _detail('submitted'),
  getHire: getHire ?? (_, _) async => _detail('confirmed'),
  prepareFeedback:
      prepareFeedback ?? (_, _, _) async => _prepared('giveFeedback'),
  submitFeedback:
      submitFeedback ??
      (_, _, _) async => _detail(
        'confirmed',
        feedbackReference: _feedbackHash,
        feedbackSubmission: _feedback('submitted'),
      ),
  pollInterval: const Duration(milliseconds: 5),
  confirmationTimeout: confirmationTimeout,
);

void main() {
  test('getHire carries the escrow job, and none before it exists', () async {
    final hire = await _gateway(
      getHire: (_, _) async => _detail('confirmed').copyWith(jobId: 9),
    ).getHire(3, 'GUSER');
    expect(hire.jobId, 9);
    expect(hire.requiredJobId, 9);

    final unpaid = await _gateway().getHire(3, 'GUSER');
    expect(unpaid.jobId, isNull);
    expect(
      () => unpaid.requiredJobId,
      throwsA(isA<WalletInvalidPayload>()),
    );
  });

  group('ServerHireGateway feedback (F7)', () {
    test('prepareFeedback passes the score and comment through', () async {
      final calls = <List<Object>>[];
      final gateway = _gateway(
        prepareFeedback: (hireId, score, comment) async {
          calls.add([hireId, score, comment]);
          return _prepared('giveFeedback');
        },
      );
      final preparation = await gateway.prepareFeedback(3, 5, 'Fast');
      expect(calls.single, [3, 5, 'Fast']);
      expect(preparation.purpose, 'giveFeedback');
      expect(preparation.unsignedTransaction, 'AAAA-unsigned');
    });

    test('submitFeedback relays the signed envelope unchanged', () async {
      final calls = <List<Object>>[];
      final gateway = _gateway(
        submitFeedback: (hireId, preparationId, signed) async {
          calls.add([hireId, preparationId, signed]);
          return _detail(
            'confirmed',
            feedbackReference: _feedbackHash,
            feedbackSubmission: _feedback('submitted'),
          );
        },
      );
      final submission = await gateway.submitFeedback(
        3,
        await gateway.prepareFeedback(3, 4, ''),
        'AAAA-signed',
      );
      expect(calls.single, [3, 'prep-giveFeedback', 'AAAA-signed']);
      expect(submission.transactionHash, _feedbackHash);
      expect(submission.state, 'submitted');
      expect(submission.explorerUrl, endsWith('/tx/$_feedbackHash'));
    });

    test('a failed rating is an error, not a sent one', () async {
      final gateway = _gateway(
        submitFeedback: (_, _, _) async => _detail(
          'confirmed',
          feedbackSubmission: _feedback(
            'failed',
            errorCode: 'TransactionFailed',
          ),
        ),
      );
      await expectLater(
        gateway.submitFeedback(
          3,
          await gateway.prepareFeedback(3, 4, ''),
          'AAAA-signed',
        ),
        throwsA(isA<HireSubmissionFailed>()),
      );
    });

    test('maps the rating rules to their errors', () async {
      Future<void> expectCode(String code, Matcher matcher) => expectLater(
        _gateway(
          prepareFeedback: (_, _, _) async =>
              throw Puls3ApiException(code: code),
        ).prepareFeedback(3, 5, ''),
        throwsA(matcher),
        reason: code,
      );
      await expectCode('HireAlreadyRated', isA<HireAlreadyRated>());
      await expectCode('HireNotOwned', isA<HireWrongWallet>());
      await expectCode('HireNotFound', isA<HireNotFound>());
      await expectCode('HireNotCompleted', isA<HireNotRatable>());
      await expectCode('FeedbackFromAgentOwner', isA<HireOwnerCannotRate>());
      await expectCode('InvalidFeedback', isA<HireInvalidRating>());
      // The relay blocks a new give_feedback while one is in flight or has
      // an unknown outcome: never the raw server text.
      await expectCode('SubmissionInProgress', isA<HireRatingInProgress>());
      await expectCode('OutcomeUnknown', isA<HireRatingOutcomeUnknown>());
      await expectCode('NotAuthenticated', isA<HireNotSignedIn>());
    });

    test('HireNotOwned outside a rating stays "not found"', () async {
      await expectLater(
        _gateway(
          getHire: (_, _) async =>
              throw Puls3ApiException(code: 'HireNotOwned'),
        ).getHire(3, _consumer),
        throwsA(isA<HireNotFound>()),
      );
    });

    test('getHire reports the rating and its state', () async {
      final rated = await _gateway(
        getHire: (_, _) async => _detail(
          'confirmed',
          feedbackReference: _feedbackHash,
          feedbackSubmission: _feedback('submitted'),
          feedbackScore: 4,
        ),
      ).getHire(3, _consumer);
      expect(rated.feedbackTransaction, _feedbackHash);
      expect(rated.feedbackState, 'submitted');
      expect(rated.feedbackExplorerUrl, endsWith('/tx/$_feedbackHash'));
      expect(rated.feedbackScore, 4);
      expect(rated.feedbackPending, isTrue);

      // A failed rating clears the reference: the hire can be rated again.
      final failed = await _gateway(
        getHire: (_, _) async => _detail(
          'confirmed',
          feedbackSubmission: _feedback('failed'),
        ),
      ).getHire(3, _consumer);
      expect(failed.feedbackTransaction, isNull);
      expect(failed.feedbackState, 'failed');
      expect(failed.feedbackScore, isNull);
      expect(failed.feedbackExplorerUrl, isNull);
      expect(failed.feedbackPending, isFalse);
      expect(failed.feedbackFailed, isTrue);
      expect(failed.feedbackOutcomeUnknown, isFalse);

      // The failure code reaches the app, so S06 can say why.
      final unknown = await _gateway(
        getHire: (_, _) async => _detail(
          'confirmed',
          feedbackSubmission: _feedback('failed', errorCode: 'OutcomeUnknown'),
        ),
      ).getHire(3, _consumer);
      expect(unknown.feedbackErrorCode, 'OutcomeUnknown');
      expect(unknown.feedbackOutcomeUnknown, isTrue);
    });
  });

  group('ServerHireGateway', () {
    test(
      'an agent whose payee is not custodied is HireAgentCannotDeliver',
      () async {
        final gateway = _gateway(
          createHire:
              (_, _, _, _, {subcontractReserve, allowRelatedParty}) async =>
                  throw Puls3ApiException(code: 'AgentCannotDeliver'),
        );

        await expectLater(
          gateway.createHire(
            agentId: 9,
            consumer: _consumer,
            input: 'Audit this',
            requestId: 'req-1',
          ),
          throwsA(
            isA<HireAgentCannotDeliver>().having(
              (e) => e.message,
              'message',
              'This agent cannot be hired yet.',
            ),
          ),
        );
      },
    );

    test('a review time below the minimum is HireApprovalWindowTooShort '
        '(#669)', () async {
      final gateway = _gateway(
        prepareFund: (_) async =>
            throw Puls3ApiException(code: 'ApprovalWindowTooShort'),
      );

      await expectLater(
        gateway.prepareFund(3),
        throwsA(isA<HireApprovalWindowTooShort>()),
      );
    });

    test('an amount outside the limits has its own error', () async {
      Future<void> create(String code) =>
          _gateway(
            createHire:
                (_, _, _, _, {subcontractReserve, allowRelatedParty}) async =>
                    throw Puls3ApiException(code: code),
          ).createHire(
            agentId: 9,
            consumer: _consumer,
            input: 'Audit this',
            requestId: 'req-1',
          );

      await expectLater(
        create('PriceBelowMinimum'),
        throwsA(isA<HirePriceBelowMinimum>()),
      );
      await expectLater(
        create('JobAmountAboveMax'),
        throwsA(isA<HireAmountAboveMaximum>()),
      );
    });

    test('prepareClaimRefund returns the consumer-signed claim', () async {
      final asked = <int>[];
      final gateway = _gateway(
        prepareClaimRefund: (hireId) async {
          asked.add(hireId);
          return _prepared('claimRefund');
        },
      );

      final preparation = await gateway.prepareClaimRefund(3);

      expect(asked, [3]);
      expect(preparation.purpose, 'claimRefund');
      expect(preparation.unsignedTransaction, 'AAAA-unsigned');
    });

    test(
      'createHire passes the request through and returns the create_job',
      () async {
        final calls = <List<Object>>[];
        final named = <(int?, bool?)>[];
        final gateway = _gateway(
          createHire:
              (
                agentId,
                consumer,
                input,
                requestId, {
                subcontractReserve,
                allowRelatedParty,
              }) async {
                calls.add([agentId, consumer, input, requestId]);
                named.add((subcontractReserve, allowRelatedParty));
                return CreateHireResult(
                  hire: _hire(3),
                  preparedCreateJob: _prepared('createJob'),
                );
              },
        );
        final start = await gateway.createHire(
          agentId: 9,
          consumer: _consumer,
          input: 'Audit this',
          requestId: 'req-1',
        );
        expect(calls.single, [9, _consumer, 'Audit this', 'req-1']);
        // A plain hire sends no subcontract terms, exactly as before #334.
        expect(named.single, (null, null));
        expect(start.hireId, 3);
        expect(start.createJob!.purpose, 'createJob');
        expect(start.createJob!.unsignedTransaction, 'AAAA-unsigned');
        expect(gateway.isDemo, isFalse);
      },
    );

    test('createHire sends the subcontract reserve and the related-party '
        'flag', () async {
      final named = <(int?, bool?)>[];
      final gateway = _gateway(
        createHire:
            (
              _,
              _,
              _,
              _, {
              subcontractReserve,
              allowRelatedParty,
            }) async {
              named.add((subcontractReserve, allowRelatedParty));
              return CreateHireResult(
                hire: _hire(3),
                preparedCreateJob: _prepared('createJob'),
              );
            },
      );

      await gateway.createHire(
        agentId: 9,
        consumer: _consumer,
        input: 'Audit this',
        requestId: 'req-1',
        subcontractReserve: 10000000,
        allowRelatedParty: false,
      );

      expect(named.single, (10000000, false));
    });

    test('hireTerms maps the server terms', () async {
      final gateway = _gateway(
        getHireTerms: (agentId) async {
          expect(agentId, 9);
          return HireTerms(
            reserveMaxStroops: 20000000,
            maxChildren: 2,
            suggestedReserveStroops: 30000000,
            approvalWindowSeconds: 86400,
          );
        },
      );

      final terms = await gateway.hireTerms(9);

      expect(terms.reserveMaxStroops, 20000000);
      expect(terms.maxChildren, 2);
      expect(terms.suggestedReserveStroops, 30000000);
      expect(terms.approvalWindow, const Duration(days: 1));
      expect(terms.offered, isTrue);
    });

    test('hireTerms without the call offers no reserve', () async {
      expect((await _gateway().hireTerms(9)).offered, isFalse);
    });

    test('no wallet session yet is a clear "not signed in" error', () async {
      final gateway = _gateway(
        createHire:
            (_, _, _, _, {subcontractReserve, allowRelatedParty}) async =>
                throw Puls3ApiException(code: 'AuthenticationUnavailable'),
      );
      await expectLater(
        gateway.createHire(
          agentId: 9,
          consumer: _consumer,
          input: 'x',
          requestId: 'r',
        ),
        throwsA(isA<HireNotSignedIn>()),
      );
    });

    test('a session that cannot refresh asks for a new sign-in', () async {
      final gateway = _gateway(
        createHire:
            (_, _, _, _, {subcontractReserve, allowRelatedParty}) async =>
                throw ServerpodClientUnauthorized(),
      );
      await expectLater(
        gateway.createHire(
          agentId: 9,
          consumer: _consumer,
          input: 'x',
          requestId: 'r',
        ),
        throwsA(isA<HireNotSignedIn>()),
      );
    });

    test('a bad request that is not a typed error is a server error', () async {
      final gateway = _gateway(
        createHire:
            (_, _, _, _, {subcontractReserve, allowRelatedParty}) async =>
                throw ServerpodClientBadRequest('<html>nope</html>'),
      );
      await expectLater(
        gateway.createHire(
          agentId: 9,
          consumer: _consumer,
          input: 'x',
          requestId: 'r',
        ),
        throwsA(isA<HireBackendUnavailable>()),
      );
    });

    test('a network failure is still a retryable server error', () async {
      final gateway = _gateway(
        createHire:
            (_, _, _, _, {subcontractReserve, allowRelatedParty}) async =>
                throw const ServerpodClientNetworkException('offline'),
      );
      await expectLater(
        gateway.createHire(
          agentId: 9,
          consumer: _consumer,
          input: 'x',
          requestId: 'r',
        ),
        throwsA(isA<HireBackendUnavailable>()),
      );
    });

    test('prepareFund waits while the create_job confirms', () async {
      var calls = 0;
      final gateway = _gateway(
        prepareFund: (_) async {
          calls++;
          if (calls == 1) {
            throw Puls3ApiException(code: 'SubmissionInProgress');
          }
          if (calls == 2) {
            throw Puls3ApiException(code: 'InvalidHireTransition');
          }
          return _prepared('fund');
        },
      );
      final fund = await gateway.prepareFund(3);
      expect(calls, 3);
      expect(fund.purpose, 'fund');
    });

    test('prepareCreateJob reports a create_job still in flight', () async {
      final gateway = _gateway(
        prepareCreateJob: (_) async =>
            throw Puls3ApiException(code: 'SubmissionInProgress'),
      );
      await expectLater(
        gateway.prepareCreateJob(3),
        throwsA(isA<HireCreateJobPending>()),
      );
    });

    test('prepareCreateJob reports a create_job already confirmed', () async {
      final gateway = _gateway(
        prepareCreateJob: (_) async => throw Puls3ApiException(
          code: 'InvalidHireTransition',
          details: {'status': 'open'},
        ),
      );
      await expectLater(
        gateway.prepareCreateJob(3),
        throwsA(isA<HireCreateJobPending>()),
      );
    });

    test('prepareFund gives up after its limit', () async {
      final gateway = _gateway(
        prepareFund: (_) async =>
            throw Puls3ApiException(code: 'SubmissionInProgress'),
        confirmationTimeout: const Duration(milliseconds: 30),
      );
      await expectLater(
        gateway.prepareFund(3),
        throwsA(isA<HireBackendUnavailable>()),
      );
    });

    test('a hire in another state is refused, not polled', () async {
      final gateway = _gateway(
        prepareFund: (_) async => throw Puls3ApiException(
          code: 'InvalidHireTransition',
          details: {'status': 'funded'},
        ),
      );
      await expectLater(
        gateway.prepareFund(3),
        throwsA(isA<HirePaymentAlreadySubmitted>()),
      );
    });

    test('a failed fund simulation does not claim missing funds', () async {
      final gateway = _gateway(
        prepareFund: (_) async => throw Puls3ApiException(
          code: 'ChainUnavailable',
          details: {'reason': 'simulationFailed'},
        ),
      );
      await expectLater(
        gateway.prepareFund(3),
        throwsA(
          isA<HirePaymentNotPrepared>().having(
            (e) => e.message,
            'message',
            allOf(contains('USDC and XLM'), contains('could not be prepared')),
          ),
        ),
      );
    });

    test('an earlier payment is never prepared again', () async {
      final gateway = _gateway(
        prepareFund: (_) async =>
            throw Puls3ApiException(code: 'PaymentAlreadySubmitted'),
      );
      await expectLater(
        gateway.prepareFund(3),
        throwsA(isA<HirePaymentAlreadySubmitted>()),
      );
    });

    test('submit relays the signed envelope unchanged', () async {
      final sent = <List<Object>>[];
      final gateway = _gateway(
        submit: (hireId, preparationId, signed) async {
          sent.add([hireId, preparationId, signed]);
          return _detail('submitted');
        },
      );
      final submission = await gateway.submit(
        3,
        const EscrowPreparation(
          preparationId: 'prep-fund',
          purpose: 'fund',
          unsignedTransaction: 'AAAA-unsigned',
        ),
        'AAAA-signed',
      );
      expect(sent.single, [3, 'prep-fund', 'AAAA-signed']);
      expect(submission.transactionHash, 'abc123');
      expect(submission.explorerUrl, contains('/tx/abc123'));
    });

    test('an expired preparation and a failed submission are typed', () async {
      const prep = EscrowPreparation(
        preparationId: 'p',
        purpose: 'fund',
        unsignedTransaction: 'x',
      );
      await expectLater(
        _gateway(
          submit: (_, _, _) async =>
              throw Puls3ApiException(code: 'PreparationExpired'),
        ).submit(3, prep, 's'),
        throwsA(isA<HirePreparationExpired>()),
      );
      await expectLater(
        _gateway(
          submit: (_, _, _) async =>
              _detail('failed', errorCode: 'TransactionFailed'),
        ).submit(3, prep, 's'),
        throwsA(isA<HireSubmissionFailed>()),
      );
    });

    test('a payment that does not match the hire never claims that no '
        'funds moved', () async {
      const prep = EscrowPreparation(
        preparationId: 'p',
        purpose: 'fund',
        unsignedTransaction: 'x',
      );
      await expectLater(
        _gateway(
          submit: (_, _, _) async =>
              _detail('failed', errorCode: 'JobMismatch'),
        ).submit(3, prep, 's'),
        throwsA(
          isA<HireRejected>().having(
            (e) => e.message,
            'message',
            allOf(contains('stay in the escrow'), isNot(contains('No funds'))),
          ),
        ),
      );
    });

    test('final submission failures ask for a new preparation', () async {
      const prep = EscrowPreparation(
        preparationId: 'p',
        purpose: 'fund',
        unsignedTransaction: 'x',
      );
      for (final code in ['SubmissionRejected', 'TransactionFailed']) {
        await expectLater(
          _gateway(
            submit: (_, _, _) async => _detail('failed', errorCode: code),
          ).submit(3, prep, 's'),
          throwsA(isA<HireSubmissionFailed>()),
          reason: code,
        );
      }
      await expectLater(
        _gateway(
          submit: (_, _, _) async =>
              throw Puls3ApiException(code: 'PreparationNotFound'),
        ).submit(3, prep, 's'),
        throwsA(isA<HireSubmissionFailed>()),
      );
    });

    test(
      'a resumed hire that is already funded is never prepared again',
      () async {
        for (final status in ['funded', 'submitted', 'completed']) {
          await expectLater(
            _gateway(
              prepareFund: (_) async => throw Puls3ApiException(
                code: 'InvalidHireTransition',
                details: {'status': status},
              ),
            ).prepareFund(3),
            throwsA(isA<HirePaymentAlreadySubmitted>()),
            reason: status,
          );
        }
        await expectLater(
          _gateway(
            prepareFund: (_) async => throw Puls3ApiException(
              code: 'InvalidHireTransition',
              details: {'status': 'expired'},
            ),
          ).prepareFund(3),
          throwsA(isA<HireClosed>()),
        );
      },
    );

    test('a server that does not answer is a retryable error', () async {
      final gateway = ServerHireGateway(
        createHire: (_, _, _, _, {subcontractReserve, allowRelatedParty}) =>
            Completer<CreateHireResult>().future,
        prepareCreateJob: (_) async => _prepared('createJob'),
        prepareFund: (_) async => _prepared('fund'),
        prepareComplete: (_) async => _prepared('complete'),
        prepareReject: (_, _) async => _prepared('reject'),
        prepareClaimRefund: (_) async => _prepared('claimRefund'),
        submitEscrowCall: (_, _, _) async => _detail('submitted'),
        getHire: (_, _) async => _detail('confirmed'),
        prepareFeedback: (_, _, _) async => _prepared('giveFeedback'),
        submitFeedback: (_, _, _) async => _detail('confirmed'),
        callTimeout: const Duration(milliseconds: 20),
      );
      await expectLater(
        gateway.createHire(
          agentId: 9,
          consumer: _consumer,
          input: 'x',
          requestId: 'r',
        ),
        throwsA(isA<HireBackendUnavailable>()),
      );
    });
  });

  group('ServerHireGateway.checkFunds (F5-2)', () {
    test('enough USDC passes; the account and price are the ones asked', () {
      final reads = <String>[];
      final gateway = _gateway(
        readFunds: (account) async {
          reads.add(account);
          return const WalletFunds(accountExists: true, usdcStroops: 45000000);
        },
      );
      expect(gateway.checkFunds(_consumer, 45000000), completes);
      expect(reads, [_consumer]);
    });

    test('too little USDC, no trustline and no account are refused', () async {
      for (final funds in const [
        WalletFunds(accountExists: true, usdcStroops: 44999999),
        WalletFunds(accountExists: true),
        WalletFunds(accountExists: false),
      ]) {
        await expectLater(
          _gateway(
            readFunds: (_) async => funds,
          ).checkFunds(_consumer, 45000000),
          throwsA(isA<HireInsufficientFunds>()),
        );
      }
    });

    test('an unreadable balance or no reader never blocks the payment', () {
      expect(
        _gateway(
          readFunds: (_) async => throw Exception('Horizon is down'),
        ).checkFunds(_consumer, 45000000),
        completes,
      );
      expect(_gateway().checkFunds(_consumer, 45000000), completes);
    });
  });

  group('ServerHireGateway.getHire (S06)', () {
    HireDetail funded({
      String? status = 'funded',
      String? runtimeStatus = 'running',
      String? result,
      String? paymentTransaction = 'fa11ce',
      ChainSubmission? submission,
      DateTime? expiresAt,
      bool runFinished = false,
      String? submitErrorCode,
    }) => HireDetail(
      hire: _hire(3).copyWith(
        status: status,
        runtimeStatus: runtimeStatus,
        paymentTransaction: paymentTransaction,
      ),
      agent: AgentSummary(
        id: 'agt-007',
        registryId: 13,
        name: 'Support Relay',
        description: 'Answers support tickets',
        skills: ['support'],
        priceUsdcStroops: 45000000,
        wallet: 'GAGENTWALLET00000000000000000000000000000000000000000000',
      ),
      input: 'Answer this ticket',
      result: result,
      expiresAt: expiresAt,
      runFinished: runFinished,
      submitErrorCode: submitErrorCode,
      escrowSubmission: submission,
    );

    ChainSubmission submission(String purpose, String hash) => ChainSubmission(
      purpose: purpose,
      transaction: hash,
      state: 'confirmed',
      explorerUrl: 'https://stellar.expert/explorer/testnet/tx/$hash',
      updatedAt: DateTime(2030),
    );

    ChainSubmission failedFund(String? errorCode) => ChainSubmission(
      purpose: 'fund',
      transaction: 'fa11ed',
      state: 'failed',
      errorCode: errorCode,
      explorerUrl: 'https://stellar.expert/explorer/testnet/tx/fa11ed',
      updatedAt: DateTime(2030),
    );

    Future<HireProgress> read(ChainSubmission fund) => _gateway(
      getHire: (_, _) async => funded(
        status: 'open',
        runtimeStatus: null,
        paymentTransaction: null,
        submission: fund,
      ),
    ).getHire(3, _consumer);

    test('a failed fund is not a payment, so it can be retried', () async {
      for (final code in [
        'TransactionFailed',
        'SubmissionRejected',
        'PreparationExpired',
      ]) {
        final hire = await read(failedFund(code));

        expect(hire.paymentTransaction, isNull, reason: code);
        expect(hire.paymentExplorerUrl, isNull, reason: code);
        expect(hire.fundFailed, isTrue, reason: code);
      }
    });

    test('a failed fund that may have moved funds keeps its payment', () async {
      for (final code in [
        'JobMismatch',
        'JobEvidenceUnavailable',
        'OutcomeUnknown',
        'SomeFutureCode',
        null,
      ]) {
        final hire = await read(failedFund(code));

        expect(hire.paymentTransaction, 'fa11ed', reason: code);
        expect(hire.fundFailed, isFalse, reason: code);
      }
    });

    test('reads the hire of the consumer and maps the detail', () async {
      final calls = <(int, String)>[];
      final gateway = _gateway(
        getHire: (id, consumer) async {
          calls.add((id, consumer));
          return funded(
            result: 'Ticket answered',
            submission: submission('fund', 'fa11ce'),
          );
        },
      );

      final hire = await gateway.getHire(3, _consumer);

      expect(calls, [(3, _consumer)]);
      expect(hire.hireId, 3);
      expect(hire.agentName, 'Support Relay');
      expect(hire.agentRegistryId, 13);
      expect(
        hire.agentWallet,
        'GAGENTWALLET00000000000000000000000000000000000000000000',
      );
      expect(hire.priceUsdcStroops, 45000000);
      expect(hire.input, 'Answer this ticket');
      expect(hire.result, 'Ticket answered');
      expect(hire.stage, HireStage.delivered);
      expect(hire.paymentTransaction, 'fa11ce');
      expect(
        hire.paymentExplorerUrl,
        'https://stellar.expert/explorer/testnet/tx/fa11ce',
      );
    });

    test(
      'maps a finished run, a blocked submit and the refund window',
      () async {
        final expires = DateTime.utc(2026, 11, 20);
        final hire = await _gateway(
          getHire: (_, _) async => funded(
            runFinished: true,
            submitErrorCode: 'EscrowCallFailed',
            expiresAt: expires,
          ),
        ).getHire(3, _consumer);

        expect(hire.stage, HireStage.recording);
        expect(hire.result, isNull);
        expect(hire.runFinished, isTrue);
        expect(hire.submitErrorCode, 'EscrowCallFailed');
        expect(hire.submitBlockedReason, contains('several attempts'));
        expect(hire.canRejectStuckSubmit, isTrue);
        expect(
          hire.canClaimRefundAt(expires.subtract(const Duration(minutes: 1))),
          isFalse,
        );
        expect(hire.canClaimRefundAt(expires), isTrue);

        final unknown = await _gateway(
          getHire: (_, _) async => funded(
            runFinished: true,
            submitErrorCode: 'OutcomeUnknown',
            expiresAt: expires,
          ),
        ).getHire(3, _consumer);
        expect(unknown.canRejectStuckSubmit, isFalse);
        expect(unknown.canClaimRefundAt(expires), isFalse);
      },
    );

    test('takes the payment from the fund submission until the hire has '
        'one', () async {
      final hire = await _gateway(
        getHire: (_, _) async => funded(
          status: null,
          paymentTransaction: null,
          submission: submission('fund', 'beef'),
        ),
      ).getHire(3, _consumer);
      expect(hire.paymentTransaction, 'beef');
      expect(hire.paymentExplorerUrl, contains('/tx/beef'));
      expect(hire.stage, HireStage.awaitingPayment);
    });

    test('maps the approval deadline and a complete/reject tx', () async {
      final deadline = DateTime.utc(2026, 10, 27);
      final hire = await _gateway(
        getHire: (_, _) async => HireDetail(
          hire: _hire(3).copyWith(status: 'submitted'),
          agent: AgentSummary(
            id: 'agt-007',
            registryId: 13,
            name: 'Support Relay',
            description: 'Answers support tickets',
            skills: ['support'],
            priceUsdcStroops: 45000000,
          ),
          input: 'Answer this ticket',
          result: 'done',
          approvalDeadline: deadline,
          escrowSubmission: submission('complete', 'c0a1e5ce'),
        ),
      ).getHire(3, _consumer);
      expect(hire.approvalDeadline, deadline);
      expect(hire.decisionTransaction, 'c0a1e5ce');
      expect(hire.decisionExplorerUrl, contains('/tx/c0a1e5ce'));
      expect(
        hire.showApproveAt(deadline.subtract(const Duration(minutes: 1))),
        isTrue,
      );
      expect(
        hire.showRejectAt(deadline.subtract(const Duration(minutes: 1))),
        isTrue,
      );
      expect(hire.showApproveAt(deadline), isFalse);
      expect(hire.showRejectAt(deadline), isFalse);
    });

    test('never links another submission as the payment', () async {
      final hire = await _gateway(
        getHire: (_, _) async => funded(
          paymentTransaction: null,
          submission: submission('createJob', 'c0ffee'),
        ),
      ).getHire(3, _consumer);
      expect(hire.paymentTransaction, isNull);
      expect(hire.paymentExplorerUrl, isNull);

      final paid = await _gateway(
        getHire: (_, _) async =>
            funded(submission: submission('submit', '5eed')),
      ).getHire(3, _consumer);
      expect(paid.paymentTransaction, 'fa11ce');
      expect(paid.paymentExplorerUrl, isNull);
    });

    test('an unknown or foreign hire is HireNotFound', () async {
      for (final code in ['HireNotFound', 'HireNotOwned', 'InvalidHireId']) {
        await expectLater(
          _gateway(
            getHire: (_, _) async => throw Puls3ApiException(code: code),
          ).getHire(3, _consumer),
          throwsA(isA<HireNotFound>()),
          reason: code,
        );
      }
    });

    test('no session is HireNotSignedIn; an unreachable chain is '
        'retryable', () async {
      await expectLater(
        _gateway(
          getHire: (_, _) async =>
              throw Puls3ApiException(code: 'NotAuthenticated'),
        ).getHire(3, _consumer),
        throwsA(isA<HireNotSignedIn>()),
      );
      await expectLater(
        _gateway(
          getHire: (_, _) async =>
              throw Puls3ApiException(code: 'ChainDataUnavailable'),
        ).getHire(3, _consumer),
        throwsA(isA<HireBackendUnavailable>()),
      );
    });

    test('maps the subcontract reserve and every receipt line field '
        '(#334)', () async {
      final created = DateTime.utc(2026, 11, 24, 10);
      final base = funded();
      final hire = await _gateway(
        getHire: (_, _) async => base.copyWith(
          hire: base.hire.copyWith(subcontractReserve: 30000000),
          receipt: [
            HireReceiptLine(
              id: 7,
              childHireId: 41,
              childJobId: 52,
              providerAgentId: 19,
              providerWallet: 'GPROVIDER',
              budget: 12000000,
              fee: 600000,
              payout: 11400000,
              state: 'completed',
              createTransaction: 'c0ffee',
              createExplorerUrl: 'https://example.test/tx/c0ffee',
              settleTransaction: '5e771e',
              settleExplorerUrl: 'https://example.test/tx/5e771e',
              deliverableHash: 'd311',
              relatedParty: true,
              justification: 'Best rated translator',
              createdAt: created,
            ),
          ],
        ),
      ).getHire(3, _consumer);

      expect(hire.subcontractReserveUsdcStroops, 30000000);
      final line = hire.receipt.single;
      expect(line.id, 7);
      expect(line.childHireId, 41);
      expect(line.childJobId, 52);
      expect(line.providerAgentId, 19);
      expect(line.providerWallet, 'GPROVIDER');
      expect(line.budgetUsdcStroops, 12000000);
      expect(line.feeUsdcStroops, 600000);
      expect(line.payoutUsdcStroops, 11400000);
      expect(line.state, 'completed');
      expect(line.createTransaction, 'c0ffee');
      expect(line.createExplorerUrl, 'https://example.test/tx/c0ffee');
      expect(line.settleTransaction, '5e771e');
      expect(line.settleExplorerUrl, 'https://example.test/tx/5e771e');
      expect(line.deliverableHash, 'd311');
      expect(line.relatedParty, isTrue);
      expect(line.justification, 'Best rated translator');
      expect(line.createdAt, created);
    });

    test('a hire without a receipt maps to no lines and no reserve', () async {
      final hire = await _gateway(
        getHire: (_, _) async => funded(),
      ).getHire(3, _consumer);

      expect(hire.receipt, isEmpty);
      expect(hire.subcontractReserveUsdcStroops, 0);
    });
  });

  group('HireProgress.stage', () {
    HireProgress progress({
      String? status,
      String? runtimeStatus,
      String? result,
      String? rejectedFrom,
    }) => HireProgress(
      hireId: 3,
      agentName: 'Support Relay',
      priceUsdcStroops: 1,
      input: 'x',
      status: status,
      runtimeStatus: runtimeStatus,
      result: result,
      rejectedFrom: rejectedFrom,
    );

    test('follows the escrow status and, while funded, the run', () {
      expect(progress().stage, HireStage.awaitingPayment);
      expect(progress(status: 'open').stage, HireStage.awaitingPayment);
      expect(progress(status: 'funded').stage, HireStage.queued);
      expect(
        progress(status: 'funded', runtimeStatus: 'queued').stage,
        HireStage.queued,
      );
      expect(
        progress(status: 'funded', runtimeStatus: 'running').stage,
        HireStage.running,
      );
      // A succeeded run reads `running` until its submit lands.
      expect(
        progress(
          status: 'funded',
          runtimeStatus: 'running',
          result: 'ok',
        ).stage,
        HireStage.delivered,
      );
      expect(
        progress(status: 'funded', runtimeStatus: 'failed').stage,
        HireStage.runFailed,
      );
      expect(progress(status: 'submitted').stage, HireStage.submitted);
      expect(progress(status: 'completed').stage, HireStage.completed);
      expect(progress(status: 'rejected').stage, HireStage.rejected);
      expect(progress(status: 'expired').stage, HireStage.expired);
    });

    test('polling stops only where nothing moves without the client', () {
      expect(
        HireStage.values.where((s) => s.isFinal),
        [
          HireStage.completed,
          HireStage.rejected,
          HireStage.expired,
        ],
      );
    });

    test(
      'a failed run can still be rejected; submitted follows the window',
      () {
        final now = DateTime.utc(2026, 10, 26, 12);
        expect(
          progress(status: 'funded', runtimeStatus: 'failed').showRejectAt(now),
          isTrue,
        );
        expect(
          progress(
            status: 'funded',
            runtimeStatus: 'failed',
          ).showApproveAt(now),
          isFalse,
        );
        final open = HireProgress(
          hireId: 3,
          agentName: 'Support Relay',
          priceUsdcStroops: 1,
          input: 'x',
          status: 'submitted',
          approvalDeadline: now.add(const Duration(hours: 1)),
        );
        expect(open.showApproveAt(now), isTrue);
        expect(open.showRejectAt(now), isTrue);
        expect(open.showApproveAt(now.add(const Duration(hours: 2))), isFalse);
      },
    );

    test('a reject from open is a cancel', () {
      expect(
        progress(status: 'rejected', rejectedFrom: 'open').isCancelled,
        isTrue,
      );
      expect(
        progress(status: 'rejected', rejectedFrom: 'funded').isCancelled,
        isFalse,
      );
    });
  });
}
