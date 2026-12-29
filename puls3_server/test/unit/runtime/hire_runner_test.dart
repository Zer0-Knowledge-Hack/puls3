import 'dart:async';

import 'package:puls3_domain/puls3_domain.dart';
import 'package:puls3_server/src/ledger/ledger_errors.dart';
import 'package:puls3_server/src/runtime/agent_runner.dart';
import 'package:puls3_server/src/runtime/hire_run_store.dart';
import 'package:puls3_server/src/runtime/hire_runner.dart';
import 'package:puls3_server/src/runtime/run_manifest.dart';
import 'package:puls3_server/src/runtime/run_usage.dart';
import 'package:puls3_server/src/runtime/runtime_task.dart';
import 'package:puls3_server/src/runtime/team_run_quota.dart';
import 'package:test/test.dart';

import '../../support/in_memory_hire_run_store.dart';
import '../hire/hire_test_fakes.dart';

const _consumer = 'GABKNX5HWXUYTWF6ORIKYO2NHTAPJ67OIF46TPP2IEMVGWXGBQXIHF5H';
const _agentWallet = 'GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY';
const _timeout = Duration(milliseconds: 50);
final _t0 = DateTime.utc(2026, 10, 8, 12);

const _manifest = RunManifest(
  provider: 'anthropic',
  modelId: 'claude-opus-5-5',
  systemPrompt: 'You triage one customer message.',
  inputMaxChars: 100,
  outputMaxChars: 100,
);

const _freeManifest = RunManifest(
  provider: 'workers-ai',
  modelId: '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
  systemPrompt: 'You triage one customer message.',
  inputMaxChars: 100,
  outputMaxChars: 100,
);

final class _Quota implements TeamRunQuota {
  _Quota({this.allowed = true});

  final bool allowed;
  final agents = <int>[];

  @override
  bool reserve({required int agentId, required DateTime now}) {
    agents.add(agentId);
    return allowed;
  }
}

final class _Manifests implements RunManifestSource {
  _Manifests(this.byAgent);

  final Map<int, RunManifest> byAgent;
  Exception? failure;

  @override
  Future<RunManifest?> find(int agentId, int manifestVersion) async {
    if (failure != null) throw failure!;
    return manifestVersion == 1 ? byAgent[agentId] : null;
  }
}

final class _Model implements ModelRuntime {
  _Model(this.answer);

  Future<String> Function(RuntimeTask task) answer;
  final tasks = <RuntimeTask>[];

  @override
  Future<String> complete(RuntimeTask task, {Future<void>? abortTrigger}) {
    tasks.add(task);
    return answer(task);
  }
}

void main() {
  late FakeHireRepository hires;
  late InMemoryHireRunStore runs;
  late _Manifests manifests;
  late _Model model;
  late List<String> logs;
  late DateTime clock;

  HireRunner runner({
    Duration staleAfter = const Duration(minutes: 3),
    TeamRunQuota? teamQuota,
  }) => HireRunner(
    manifests: manifests,
    runner: AgentRunner(runtime: model, timeout: _timeout),
    staleAfter: staleAfter,
    now: () => clock,
    log: (level, message) => logs.add('${level.name}: $message'),
    teamQuota: teamQuota,
  );

  /// A funded hire for agent 13 with [input], queued like the repository
  /// queues it when the payment is recorded.
  int fundedHire({
    String input = 'My invoice is wrong',
    int version = 1,
    int expiredAt = 1800000000,
  }) {
    final id = hires.hires.length + 1;
    final open = Hire(
      id: HireId(id),
      agentId: AgentId(13),
      consumer: StellarAddress.parse(_consumer),
      price: UsdcAmount.stroops(1000000),
      manifestVersion: version,
    );
    final payment = Payment(
      transaction: TransactionHash.parse(
        '${'ab' * 31}${id.toString().padLeft(2, '0')}',
      ),
      hireId: open.id,
      payer: open.consumer,
      payee: StellarAddress.parse(_agentWallet),
      amount: open.price,
    );
    hires.hires[id] = open.fund(payment, agentWallet: payment.payee);
    runs.enqueue(
      QueuedRun(
        hireId: id,
        agentId: 13,
        manifestVersion: version,
        input: input,
        expiredAt: expiredAt,
      ),
      clock,
    );
    return id;
  }

  Future<RunPassSummary> pass() => runner().pass(runs: runs, hires: hires);

  setUp(() {
    hires = FakeHireRepository();
    runs = InMemoryHireRunStore();
    manifests = _Manifests({13: _manifest});
    model = _Model((_) async => 'Category: billing. Urgency: high.');
    logs = [];
    clock = _t0;
  });

  test('a funded hire runs its manifest and stores the result', () async {
    final id = fundedHire(input: 'My invoice is wrong');

    final summary = await pass();

    expect(summary.succeeded, 1);
    final run = await runs.find(id);
    expect(run!.state, HireRunState.succeeded);
    expect(run.result, 'Category: billing. Urgency: high.');
    final task = model.tasks.single;
    expect(task.modelId, 'claude-opus-5-5');
    expect(task.systemPrompt, 'You triage one customer message.');
    expect(task.input, 'My invoice is wrong');
    expect(task.maxOutputChars, 100);
  });

  test('a free-model hire above the team cap fails before the model', () async {
    manifests.byAgent[13] = _freeManifest;
    final id = fundedHire();
    final quota = _Quota(allowed: false);

    final summary = await runner(
      teamQuota: quota,
    ).pass(runs: runs, hires: hires);

    expect(summary.failed, 1);
    expect((await runs.find(id))!.failureReason, teamRunQuotaExceeded);
    expect(model.tasks, isEmpty);
    expect(quota.agents, [13]);
  });

  test('the team cap counts free-model hires only', () async {
    final id = fundedHire();
    final quota = _Quota(allowed: false);

    final summary = await runner(
      teamQuota: quota,
    ).pass(runs: runs, hires: hires);

    expect(summary.succeeded, 1);
    expect((await runs.find(id))!.state, HireRunState.succeeded);
    expect(model.tasks, hasLength(1));
    expect(quota.agents, isEmpty);
  });

  test('a free-model hire under the cap calls the model', () async {
    manifests.byAgent[13] = _freeManifest;
    final id = fundedHire();
    final quota = _Quota();

    final summary = await runner(
      teamQuota: quota,
    ).pass(runs: runs, hires: hires);

    final run = await runs.find(id);
    expect(summary.succeeded, 1, reason: run?.failureReason);
    expect(quota.agents, [13]);
    expect(model.tasks.single.provider, 'workers-ai');
  });

  test('changing the manifest changes the run, with no code change', () async {
    manifests.byAgent[13] = const RunManifest(
      provider: 'anthropic',
      modelId: 'claude-sonnet-5-5',
      systemPrompt: 'You translate the message into Spanish.',
      inputMaxChars: 100,
      outputMaxChars: 100,
    );
    fundedHire();

    await pass();

    expect(
      model.tasks.single.systemPrompt,
      'You translate the message into Spanish.',
    );
    expect(model.tasks.single.modelId, 'claude-sonnet-5-5');
  });

  test(
    'a non-retryable provider error fails the run with its safe code',
    () async {
      model.answer = (_) async => throw const RuntimeProviderFailed(
        status: 400,
        errorType: 'invalid_request_error',
      );
      final id = fundedHire();

      final summary = await pass();

      expect(summary.failed, 1);
      final run = await runs.find(id);
      expect(run!.state, HireRunState.failed);
      expect(run.failureReason, 'provider_error:invalid_request_error');
      expect(run.result, isNull);
    },
  );

  group('retryable provider failures are retried, bounded', () {
    const overloaded = RuntimeProviderFailed(
      status: 529,
      errorType: 'overloaded_error',
    );

    test('a 5xx puts the run back in the queue with a backoff', () async {
      model.answer = (_) async => throw overloaded;
      final id = fundedHire();

      final summary = await pass();

      expect(summary.retried, 1);
      expect(summary.failed, 0);
      final run = await runs.find(id);
      expect(run!.state, HireRunState.queued);
      expect(run.failureReason, isNull, reason: 'not failed yet');
      expect(runs.attemptsOf(id), 1);
      expect(runs.notBeforeOf(id), clock.add(retryBackoff[0]));
      expect(runs.lastErrors[id], 'provider_error:overloaded_error');
    });

    test('a retried run is not taken before its backoff ends', () async {
      model.answer = (_) async => throw overloaded;
      final id = fundedHire();
      await pass();
      model.answer = (_) async => 'Recovered';

      clock = clock.add(const Duration(seconds: 10));
      await pass();
      expect(model.tasks, hasLength(1), reason: 'still waiting');

      clock = clock.add(retryBackoff[0]);
      await pass();
      expect(model.tasks, hasLength(2));
      expect((await runs.find(id))!.result, 'Recovered');
    });

    test('after the last retry the next failure is final', () async {
      model.answer = (_) async => throw overloaded;
      final id = fundedHire();

      for (var i = 0; i < retryBackoff.length; i++) {
        await pass();
        expect((await runs.find(id))!.state, HireRunState.queued);
        clock = clock.add(retryBackoff[i] + const Duration(seconds: 1));
      }
      final summary = await pass();

      expect(model.tasks, hasLength(retryBackoff.length + 1));
      expect(summary.failed, 1);
      final run = await runs.find(id);
      expect(run!.state, HireRunState.failed);
      expect(run.failureReason, 'provider_error:overloaded_error');
    });

    test(
      'a network failure and a provider without credentials retry',
      () async {
        for (final failure in <RuntimeFailure>[
          const RuntimeProviderFailed(status: null, errorType: null),
          const RuntimeUnsupportedProvider('workers-ai'),
        ]) {
          model.answer = (_) async => throw failure;
          final id = fundedHire();
          await pass();
          expect(
            (await runs.find(id))!.state,
            HireRunState.queued,
            reason: failure.code,
          );
        }
      },
    );

    test('a timeout or an aborted call is final, not retried', () async {
      model.answer = (_) async =>
          throw const RuntimeProviderFailed(status: null, errorType: 'aborted');
      final id = fundedHire();

      await pass();

      expect((await runs.find(id))!.state, HireRunState.failed);
      expect(isRetryable(const RuntimeTimedOut(Duration(seconds: 1))), isFalse);
      expect(isRetryable(const RuntimeRefused(null)), isFalse);
      expect(isRetryable(const RuntimeInvalidModel()), isFalse);
    });

    test('a 429 stops the pass: the rest of the batch waits', () async {
      model.answer = (_) async => throw const RuntimeProviderFailed(
        status: 429,
        errorType: 'cloudflare_3036',
      );
      final first = fundedHire(input: 'a');
      final second = fundedHire(input: 'b');

      final summary = await pass();

      expect(model.tasks, hasLength(1));
      expect(summary.retried, 1);
      expect((await runs.find(first))!.state, HireRunState.queued);
      expect(runs.attemptsOf(first), 1);
      expect((await runs.find(second))!.state, HireRunState.queued);
      expect(runs.attemptsOf(second), 0);
    });
  });

  test(
    'a failure for a run that already ended is not stored or counted',
    () async {
      late int id;
      model.answer = (_) async {
        await runs.markFailed(id, runInterrupted, clock);
        throw const RuntimeProviderFailed(status: 400, errorType: 'bad');
      };
      id = fundedHire();

      final summary = await pass();

      expect(summary.failed, 0);
      final run = await runs.find(id);
      expect(run!.failureReason, runInterrupted);
      expect(
        logs.join(' '),
        contains('its failure (provider_error:bad) was not'),
      );
    },
  );

  test('a run past the timeout fails as timeout', () async {
    model.answer = (_) => Completer<String>().future;
    final id = fundedHire();

    await pass();

    final run = await runs.find(id);
    expect(run!.state, HireRunState.failed);
    expect(run.failureReason, 'timeout');
  });

  test(
    'input over the manifest limit fails without calling the model',
    () async {
      final id = fundedHire(input: 'x' * 101);

      await pass();

      expect(model.tasks, isEmpty);
      expect((await runs.find(id))!.failureReason, 'input_too_long');
    },
  );

  test(
    'an unknown manifest version fails the run, the model is not called',
    () async {
      final id = fundedHire(version: 2);

      await pass();

      expect(model.tasks, isEmpty);
      final run = await runs.find(id);
      expect(run!.state, HireRunState.failed);
      expect(run.failureReason, manifestUnavailable);
    },
  );

  test('an unreadable registry defers the run to a later pass', () async {
    manifests.failure = const LedgerUnavailable('rpc down');
    final id = fundedHire();

    final summary = await pass();

    expect(summary.deferred, 1);
    expect((await runs.find(id))!.state, HireRunState.queued);
    expect(model.tasks, isEmpty);

    manifests.failure = null;
    await pass();
    expect((await runs.find(id))!.state, HireRunState.succeeded);
  });

  test('a run already taken by another runner is not run again', () async {
    final id = fundedHire();
    await runs.markRunning(id, clock);

    final summary = await pass();

    expect(summary.total, 0);
    expect(model.tasks, isEmpty);
  });

  test(
    'a run another runner takes between list and claim is skipped',
    () async {
      final id = fundedHire();
      final racing = _RacingStore(runs, claimFirst: id, at: clock);

      final summary = await runner().pass(runs: racing, hires: hires);

      expect(summary.total, 0);
      expect(model.tasks, isEmpty);
      expect((await runs.find(id))!.state, HireRunState.running);
    },
  );

  test('a hire that is not funded is never run and leaves the queue', () async {
    final id = fundedHire();
    final next = fundedHire();
    final funded = hires.hires[id]!;
    hires.hires[id] = funded.reject();

    final summary = await pass();

    expect(model.tasks.single.input, 'My invoice is wrong');
    final run = await runs.find(id);
    expect(run!.state, HireRunState.failed);
    expect(run.failureReason, runNotRunnable);
    expect((await runs.find(next))!.state, HireRunState.succeeded);
    expect(summary.failed, 1);
    expect(logs.first, startsWith('error: Hire $id cannot run'));
  });

  test('a missing hire leaves the queue too', () async {
    final id = fundedHire();
    hires.hires.remove(id);

    await pass();

    expect(model.tasks, isEmpty);
    expect((await runs.find(id))!.failureReason, runNotRunnable);
  });

  test(
    'a run that cannot end before the job expires never calls the model',
    () async {
      final expiresSoon =
          clock.add(const Duration(milliseconds: 30)).millisecondsSinceEpoch ~/
          1000;
      final id = fundedHire(expiredAt: expiresSoon);

      await pass();

      expect(model.tasks, isEmpty);
      final run = await runs.find(id);
      expect(run!.state, HireRunState.failed);
      expect(run.failureReason, runJobExpired);
    },
  );

  test('an unexpected error fails the run and the batch goes on', () async {
    var calls = 0;
    model.answer = (task) async {
      if (calls++ == 0) throw StateError('TLS handshake failed');
      return 'ok: ${task.input}';
    };
    final first = fundedHire(input: 'a');
    final second = fundedHire(input: 'b');

    final summary = await pass();

    expect(summary.failed, 1);
    expect(summary.succeeded, 1);
    final failed = await runs.find(first);
    expect(failed!.state, HireRunState.failed);
    expect(failed.failureReason, runInternalError);
    expect((await runs.find(second))!.result, 'ok: b');
    expect(logs.join(' '), isNot(contains('TLS handshake failed')));
  });

  test(
    'an output for a run that already ended is not stored or counted',
    () async {
      late int id;
      model.answer = (_) async {
        // Another pass ends the run while the model is still answering.
        await runs.markFailed(id, runInterrupted, clock);
        return 'late output';
      };
      id = fundedHire();

      final summary = await pass();

      expect(summary.succeeded, 0);
      final run = await runs.find(id);
      expect(run!.state, HireRunState.failed);
      expect(run.failureReason, runInterrupted);
      expect(run.result, isNull);
    },
  );

  test('a run left running past staleAfter fails as interrupted', () async {
    final id = fundedHire();
    await runs.markRunning(id, _t0);
    clock = _t0.add(const Duration(minutes: 4));

    final summary = await pass();

    expect(summary.interrupted, 1);
    final run = await runs.find(id);
    expect(run!.state, HireRunState.failed);
    expect(run.failureReason, runInterrupted);
  });

  test('a recent running run is left alone', () async {
    final id = fundedHire();
    await runs.markRunning(id, _t0);
    clock = _t0.add(const Duration(minutes: 1));

    await pass();

    expect((await runs.find(id))!.state, HireRunState.running);
  });

  test('a batch runs every queued hire, one at a time', () async {
    var inFlight = 0;
    var maxInFlight = 0;
    model.answer = (task) async {
      inFlight++;
      maxInFlight = inFlight > maxInFlight ? inFlight : maxInFlight;
      await Future<void>.delayed(const Duration(milliseconds: 5));
      inFlight--;
      return 'done: ${task.input}';
    };
    final ids = [fundedHire(input: 'a'), fundedHire(input: 'b')];

    final summary = await pass();

    expect(summary.succeeded, 2);
    expect(maxInFlight, 1);
    expect((await runs.find(ids[1]))!.result, 'done: b');
  });

  test('a pass with nothing queued does nothing and logs nothing', () async {
    final summary = await pass();
    expect(summary.total, 0);
    expect(logs, isEmpty);
  });

  group('usage', () {
    void report(int input, int output) => UsageMeter.current?.add(
      RunUsage(inputTokens: input, outputTokens: output),
    );

    Future<(String?, String?, int?, int?)> stored(int id) async {
      final run = (await runs.find(id))!;
      return (
        run.modelProvider,
        run.modelId,
        run.inputTokens,
        run.outputTokens,
      );
    }

    test('a finished run stores its model and tokens', () async {
      model.answer = (_) async {
        report(12, 4);
        return 'ok';
      };
      final id = fundedHire();

      await pass();

      expect(await stored(id), ('anthropic', 'claude-opus-5-5', 12, 4));
    });

    test('a finished run says when the provider did not report', () async {
      model.answer = (_) async {
        UsageMeter.current?.add(const RunUsage.unreported());
        return 'ok';
      };
      final id = fundedHire();

      await pass();

      expect(await stored(id), ('anthropic', 'claude-opus-5-5', null, null));
    });

    test('the tokens of every retry add up', () async {
      var calls = 0;
      model.answer = (_) async {
        report(10, 1);
        if (++calls == 1) {
          throw const RuntimeProviderFailed(status: 200, errorType: null);
        }
        if (calls == 2) {
          throw const RuntimeProviderFailed(status: 503, errorType: null);
        }
        return 'ok';
      };
      final id = fundedHire();

      await pass();
      // A 200 failure is final, so this run ends on its first attempt.
      expect(await stored(id), ('anthropic', 'claude-opus-5-5', 10, 1));

      final retried = fundedHire();
      await pass();
      clock = clock.add(retryBackoff.first);
      await pass();

      expect((await runs.find(retried))!.state, HireRunState.succeeded);
      expect(await stored(retried), ('anthropic', 'claude-opus-5-5', 20, 2));
    });

    test('a run that fails before any call stores zero tokens', () async {
      final id = fundedHire(expiredAt: 1);

      await pass();

      expect((await runs.find(id))!.failureReason, runJobExpired);
      expect(await stored(id), ('anthropic', 'claude-opus-5-5', 0, 0));
    });

    test('an interrupted run is unreported', () async {
      final id = fundedHire();
      await runs.markRunning(id, clock);
      await runs.startUsage(
        id,
        provider: 'anthropic',
        model: 'claude-opus-5-5',
        earlierCalls: false,
      );
      clock = clock.add(const Duration(hours: 1));

      await pass();

      expect((await runs.find(id))!.failureReason, runInterrupted);
      expect(await stored(id), ('anthropic', 'claude-opus-5-5', null, null));
    });
  });

  group('a usage write that fails', () {
    Future<HireRun> runWith(_FailingUsageStore store, int id) async {
      await runner().pass(runs: store, hires: hires);
      return (await runs.find(id))!;
    }

    test('does not fail the run', () async {
      final id = fundedHire();

      final run = await runWith(
        _FailingUsageStore(runs, failStart: true, failures: 100),
        id,
      );

      expect(run.state, HireRunState.succeeded);
    });

    test('leaves the run unreported, not with a partial sum', () async {
      model.answer = (_) async {
        UsageMeter.current?.add(
          const RunUsage(inputTokens: 5, outputTokens: 1),
        );
        return 'ok';
      };
      final id = fundedHire();

      final run = await runWith(_FailingUsageStore(runs, failures: 1), id);

      expect(run.state, HireRunState.succeeded);
      expect((run.inputTokens, run.outputTokens), (null, null));
    });
  });
}

/// [inner] whose first [failures] calls to `addUsage` throw, as does
/// `startUsage` when [failStart] is set.
final class _FailingUsageStore extends _RacingStore {
  _FailingUsageStore(
    super.inner, {
    required this.failures,
    this.failStart = false,
  }) : super(claimFirst: 0, at: _t0);

  int failures;
  final bool failStart;

  @override
  Future<void> startUsage(
    int hireId, {
    required String provider,
    required String model,
    required bool earlierCalls,
  }) async {
    if (failStart) throw StateError('database');
    await super.startUsage(
      hireId,
      provider: provider,
      model: model,
      earlierCalls: earlierCalls,
    );
  }

  @override
  Future<void> addUsage(int hireId, RunUsage usage) async {
    if (failures-- > 0) throw StateError('database');
    await super.addUsage(hireId, usage);
  }
}

/// Lists like [inner], but another runner claims [claimFirst] right after
/// the list, so this runner's claim loses the race.
base class _RacingStore implements HireRunStore {
  _RacingStore(this.inner, {required this.claimFirst, required this.at});

  final InMemoryHireRunStore inner;
  final int claimFirst;
  final DateTime at;

  @override
  Future<List<QueuedRun>> listQueued({int limit = 10, DateTime? now}) async {
    final queued = await inner.listQueued(limit: limit, now: now);
    await inner.markRunning(claimFirst, at);
    return queued;
  }

  @override
  Future<HireRun?> find(int hireId) => inner.find(hireId);

  @override
  Future<List<int>> listRunningStartedBefore(DateTime before) =>
      inner.listRunningStartedBefore(before);

  @override
  Future<bool> markRunning(int hireId, DateTime at) =>
      inner.markRunning(hireId, at);

  @override
  Future<bool> markRetry(
    int hireId,
    String reason, {
    required DateTime notBefore,
    required DateTime at,
    String? loopState,
  }) => inner.markRetry(
    hireId,
    reason,
    notBefore: notBefore,
    at: at,
    loopState: loopState,
  );

  @override
  Future<List<AwaitingChildEntry>> listAwaitingChild({int limit = 10}) =>
      inner.listAwaitingChild(limit: limit);

  @override
  Future<bool> markAwaitingChild(
    int hireId, {
    required String loopState,
    required String pendingToolCallId,
    required int childHireId,
    required String childRequest,
    required DateTime at,
  }) => inner.markAwaitingChild(
    hireId,
    loopState: loopState,
    pendingToolCallId: pendingToolCallId,
    childHireId: childHireId,
    childRequest: childRequest,
    at: at,
  );

  @override
  Future<bool> markResumed(
    int hireId,
    DateTime at, {
    required String loopState,
  }) => inner.markResumed(hireId, at, loopState: loopState);

  @override
  Future<bool> markSucceeded(int hireId, String result, DateTime at) =>
      inner.markSucceeded(hireId, result, at);

  @override
  Future<bool> markFailed(int hireId, String reason, DateTime at) =>
      inner.markFailed(hireId, reason, at);

  @override
  Future<void> startUsage(
    int hireId, {
    required String provider,
    required String model,
    required bool earlierCalls,
  }) => inner.startUsage(
    hireId,
    provider: provider,
    model: model,
    earlierCalls: earlierCalls,
  );

  @override
  Future<void> addUsage(int hireId, RunUsage usage) =>
      inner.addUsage(hireId, usage);
}
