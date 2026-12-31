import 'package:puls3_domain/puls3_domain.dart';
import 'package:puls3_server/src/runtime/run_usage.dart';
import 'package:puls3_server/src/runtime/runtime_task.dart';
import 'package:puls3_server/src/studio/builder_credential.dart';
import 'package:puls3_server/src/studio/memory_studio_draft_store.dart';
import 'package:puls3_server/src/studio/studio_draft_errors.dart';
import 'package:puls3_server/src/studio/studio_draft_service.dart';
import 'package:puls3_server/src/studio/studio_model_policy.dart';
import 'package:puls3_server/src/studio/studio_test_errors.dart';
import 'package:puls3_server/src/studio/studio_test_run_service.dart';
import 'package:puls3_server/src/studio/studio_tool_samples.dart';
import 'package:puls3_server/src/studio/test_run_quota.dart';
import 'package:puls3_server/src/studio/test_run_usage_store.dart';
import 'package:test/test.dart';

void main() {
  const owner = 'GABKNX5HWXUYTWF6ORIKYO2NHTAPJ67OIF46TPP2IEMVGWXGBQXIHF5H';
  const other = 'GBRPYHIL2CI3FNQ4BXLFMNDLFJUNPU2HY3ZMFSHONUCEOASW7QC7OX2H';
  const prompt = 'You are Brief Bot. Reply with at most five bullet points.';
  const builderToken = 'builder-cloudflare-token';

  StellarAddress wallet(String value) => StellarAddress.parse(value);

  ({
    StudioTestRunService runs,
    List<RuntimeTask> tasks,
    List<String> secrets,
    MemoryStudioDraftStore drafts,
  })
  harness({
    StudioTestRunner? run,
    StudioTeamTestRunner? runTeam,
    TestRunQuota? quota,
    PaidRunQuota? paidQuota,
    MemoryBuilderCredentialStore? credentials,
    ToolSamples? toolSamples,
    TestRunUsageStore? usage,
  }) {
    final store = MemoryStudioDraftStore();
    final tasks = <RuntimeTask>[];
    final secrets = <String>[];
    final runs = StudioTestRunService(
      drafts: StudioDraftService(
        store,
        now: () => DateTime.utc(2026, 10, 14, 15),
      ),
      quota: quota ?? MemoryTestRunQuota(),
      paidQuota: paidQuota,
      usage: usage,
      credentials: credentials ?? MemoryBuilderCredentialStore(),
      policy: studioServerModelPolicy,
      toolSamples: toolSamples,
      now: () => DateTime.utc(2026, 10, 14, 15),
      runTeam:
          runTeam ??
          (task) async {
            tasks.add(task);
            return 'five bullets';
          },
      run:
          run ??
          (task, credential) async {
            secrets.add(credential.secret);
            return 'five bullets';
          },
    );
    return (runs: runs, tasks: tasks, secrets: secrets, drafts: store);
  }

  Map<String, Object?> document({
    String provider = 'workers-ai',
    List<Object?>? tools,
  }) => {
    'tools': ?tools,
    'name': 'Brief Bot',
    'description':
        'Summarizes long text into a short brief with the key points.',
    'skills': [
      {
        'id': 'summarize',
        'name': 'Summarize',
        'description': 'Turns a long text into five bullet points.',
        'tags': ['summary'],
      },
    ],
    'model': {
      'provider': provider,
      'id': provider == 'workers-ai'
          ? '@cf/meta/llama-3.3-70b-instruct-fp8-fast'
          : 'claude-haiku-5-5',
    },
    'system_prompt': prompt,
    'input': {'type': 'text', 'max_chars': 100},
    'output': {'type': 'markdown', 'max_chars': 2000},
    'price': {'asset': 'USDC', 'amount': 1000000},
  };

  Future<int> save(
    MemoryStudioDraftStore drafts, {
    String provider = 'workers-ai',
    List<Object?>? tools,
  }) async {
    final saved = await StudioDraftService(drafts).save(
      owner: wallet(owner),
      document: document(provider: provider, tools: tools),
    );
    return saved.draftId;
  }

  Future<void> storeCredential(
    StudioTestRunService runs, {
    String provider = 'workers-ai',
  }) => runs.saveCredential(
    owner: wallet(owner),
    credential: BuilderProviderCredential(
      provider: provider,
      secret: builderToken,
      accountId: provider == 'workers-ai' ? 'builder-account' : null,
    ),
  );

  test(
    'a free-model test run uses the team runner, ignores a stored credential '
    'and does not spend a hire',
    () async {
      final box = harness();
      final id = await save(box.drafts);
      await storeCredential(box.runs);

      final result = await box.runs.testRun(
        owner: wallet(owner),
        draftId: id,
        input: 'A long note.',
      );

      expect(result.output, 'five bullets');
      expect(result.remainingDailyRuns, studioDailyTestRuns - 1);
      expect(box.tasks, hasLength(1));
      expect(box.tasks.single.systemPrompt, prompt);
      expect(box.tasks.single.input, 'A long note.');
      expect(box.secrets, isEmpty);
    },
  );

  test(
    'a paid-provider test run uses the builder credential',
    () async {
      final box = harness();
      final id = await save(box.drafts, provider: 'anthropic');
      await storeCredential(box.runs, provider: 'anthropic');

      final result = await box.runs.testRun(
        owner: wallet(owner),
        draftId: id,
        input: 'A long note.',
      );

      expect(result.output, 'five bullets');
      expect(box.tasks, isEmpty);
      expect(box.secrets.single, builderToken);
    },
  );

  test(
    'no paid credential never calls the model and does not spend quota',
    () async {
      final box = harness();
      final id = await save(box.drafts, provider: 'anthropic');

      await expectLater(
        () => box.runs.testRun(owner: wallet(owner), draftId: id, input: 'Hi'),
        throwsA(isA<StudioCredentialMissing>()),
      );
      expect(box.tasks, isEmpty);
      expect(box.secrets, isEmpty);

      await storeCredential(box.runs, provider: 'anthropic');
      final result = await box.runs.testRun(
        owner: wallet(owner),
        draftId: id,
        input: 'Hi',
      );
      expect(result.remainingDailyRuns, studioDailyTestRuns - 1);
      expect(box.secrets, [builderToken]);
    },
  );

  test(
    'an unusable credential is CredentialInvalid, not a missing one',
    () async {
      final box = harness();

      for (final credential in const [
        BuilderProviderCredential(
          provider: 'workers-ai',
          secret: '   ',
          accountId: 'builder-account',
        ),
        BuilderProviderCredential(
          provider: 'workers-ai',
          secret: 'builder-token',
          accountId: '   ',
        ),
        BuilderProviderCredential(
          provider: 'workers-ai',
          secret: 'builder-token',
        ),
      ]) {
        await expectLater(
          () => box.runs.saveCredential(
            owner: wallet(owner),
            credential: credential,
          ),
          throwsA(isA<StudioCredentialInvalid>()),
          reason: '${credential.provider} ${credential.accountId}',
        );
      }
    },
  );

  test('an unknown provider is ProviderUnsupported, not a bad token', () async {
    final box = harness();

    await expectLater(
      () => box.runs.saveCredential(
        owner: wallet(owner),
        credential: const BuilderProviderCredential(
          provider: 'unknown',
          secret: 'builder-token',
        ),
      ),
      throwsA(isA<StudioProviderUnsupported>()),
    );
  });

  test('saved secrets and account ids are trimmed', () async {
    final credentials = MemoryBuilderCredentialStore();
    final box = harness(credentials: credentials);

    await box.runs.saveCredential(
      owner: wallet(owner),
      credential: const BuilderProviderCredential(
        provider: 'workers-ai',
        secret: '  builder-token  ',
        accountId: '  builder-account  ',
      ),
    );

    final stored = await credentials.find(
      owner: owner,
      provider: 'workers-ai',
    );
    expect(stored?.secret, 'builder-token');
    expect(stored?.accountId, 'builder-account');
  });

  test('another wallet gets no prompt and no run', () async {
    final box = harness();
    final id = await save(box.drafts);
    try {
      await box.runs.testRun(owner: wallet(other), draftId: id, input: 'Hi');
      fail('expected StudioDraftNotOwned');
    } on StudioDraftNotOwned catch (e) {
      expect('$e', isNot(contains(prompt)));
    }
    expect(box.tasks, isEmpty);
  });

  test(
    'an input over the limit is refused before the model and the quota',
    () async {
      final box = harness();
      final id = await save(box.drafts);
      await expectLater(
        () => box.runs.testRun(
          owner: wallet(owner),
          draftId: id,
          input: 'x' * 101,
        ),
        throwsA(isA<StudioInputTooLong>()),
      );
      expect(box.tasks, isEmpty);
      final result = await box.runs.testRun(
        owner: wallet(owner),
        draftId: id,
        input: 'ok',
      );
      expect(result.remainingDailyRuns, studioDailyTestRuns - 1);
    },
  );

  test(
    'a draft that cannot be deployed is rejected before the model',
    () async {
      final box = harness();
      final saved = await StudioDraftService(box.drafts).save(
        owner: wallet(owner),
        document: {'name': 'Brief Bot'},
      );
      await expectLater(
        () => box.runs.testRun(
          owner: wallet(owner),
          draftId: saved.draftId,
          input: 'Hi',
        ),
        throwsA(isA<InvalidManifest>()),
      );
      expect(box.tasks, isEmpty);
    },
  );

  test('the 21st run is the quota error and does not call the model', () async {
    final box = harness();
    final id = await save(box.drafts);
    for (var i = 0; i < studioDailyTestRuns; i++) {
      await box.runs.testRun(owner: wallet(owner), draftId: id, input: 'Hi');
    }
    expect(box.tasks, hasLength(studioDailyTestRuns));
    await expectLater(
      () => box.runs.testRun(owner: wallet(owner), draftId: id, input: 'Hi'),
      throwsA(
        isA<StudioTestQuotaExceeded>().having(
          (e) => e.resetsAt,
          'resetsAt',
          DateTime.utc(2026, 10, 15),
        ),
      ),
    );
    expect(box.tasks, hasLength(studioDailyTestRuns));
  });

  test('a provider failure spends the run and hides the prompt', () async {
    final quota = MemoryTestRunQuota();
    final failing = harness(
      quota: quota,
      runTeam: (task) async {
        throw const RuntimeProviderFailed(
          status: 503,
          errorType: 'unavailable',
        );
      },
    );
    final id = await save(failing.drafts);
    try {
      await failing.runs.testRun(
        owner: wallet(owner),
        draftId: id,
        input: 'Hi',
      );
      fail('expected StudioRunFailed');
    } on StudioRunFailed catch (e) {
      expect(e.code, contains('provider_error'));
      expect(e.code, isNot(contains(prompt)));
      expect('$e', isNot(contains(prompt)));
    }
    final next = await StudioTestRunService(
      drafts: StudioDraftService(failing.drafts),
      quota: quota,
      credentials: MemoryBuilderCredentialStore(),
      policy: studioServerModelPolicy,
      now: () => DateTime.utc(2026, 10, 14, 15),
      runTeam: (task) async => 'ok',
      run: (task, credential) async => 'ok',
    ).testRun(owner: wallet(owner), draftId: id, input: 'Hi');
    expect(next.remainingDailyRuns, studioDailyTestRuns - 2);
  });

  test('a test run of an agent with tools gets their free samples', () async {
    final asked = <List<ToolRef>>[];
    final box = harness(
      toolSamples: (tools) async {
        asked.add(tools);
        return 'SAMPLE NOTE';
      },
    );
    final id = await save(
      box.drafts,
      tools: [
        {'integration': 'tia', 'operation': 'getRoute'},
      ],
    );

    await box.runs.testRun(owner: wallet(owner), draftId: id, input: 'Hi');

    expect(asked.single.single.operation, 'getRoute');
    expect(box.tasks.single.systemPrompt, '$prompt\n\nSAMPLE NOTE');
  });

  test('a paid agent stops at the daily paid-run cap', () async {
    final box = harness(paidQuota: MemoryPaidRunQuota());
    final id = await save(box.drafts, provider: 'anthropic');
    await storeCredential(box.runs, provider: 'anthropic');

    for (var i = 0; i < studioDailyPaidRunsPerAgent; i++) {
      await box.runs.testRun(owner: wallet(owner), draftId: id, input: 'Hi');
    }
    expect(box.secrets, hasLength(studioDailyPaidRunsPerAgent));

    await expectLater(
      () => box.runs.testRun(owner: wallet(owner), draftId: id, input: 'Hi'),
      throwsA(isA<StudioTestQuotaExceeded>()),
    );
    expect(box.secrets, hasLength(studioDailyPaidRunsPerAgent));
  });

  test('a full wallet does not burn a paid agent slot', () async {
    final paid = _RecordingPaidQuota();
    final box = harness(quota: _FullQuota(), paidQuota: paid);
    final id = await save(box.drafts, provider: 'anthropic');
    await storeCredential(box.runs, provider: 'anthropic');

    await expectLater(
      () => box.runs.testRun(owner: wallet(owner), draftId: id, input: 'Hi'),
      throwsA(isA<StudioTestQuotaExceeded>()),
    );
    expect(paid.calls, isEmpty);
  });

  group('usage', () {
    void report() => UsageMeter.current?.add(
      const RunUsage(inputTokens: 21, outputTokens: 6),
    );

    test('each test run records its model and tokens, without text', () async {
      final usage = MemoryTestRunUsageStore();
      final box = harness(
        usage: usage,
        runTeam: (task) async {
          report();
          return 'five bullets';
        },
      );
      final id = await save(box.drafts);

      await box.runs.testRun(owner: wallet(owner), draftId: id, input: 'Hi');

      final record = usage.records.single;
      expect(record.draftId, id);
      expect(record.provider, 'workers-ai');
      expect(record.model, '@cf/meta/llama-3.3-70b-instruct-fp8-fast');
      expect(record.usage, const RunUsage(inputTokens: 21, outputTokens: 6));
    });

    test('a failed test run records what was billed', () async {
      final usage = MemoryTestRunUsageStore();
      final box = harness(
        usage: usage,
        runTeam: (task) async {
          report();
          throw const RuntimeOutputTruncated();
        },
      );
      final id = await save(box.drafts);

      await expectLater(
        box.runs.testRun(owner: wallet(owner), draftId: id, input: 'Hi'),
        throwsA(isA<StudioRunFailed>()),
      );

      expect(
        usage.records.single.usage,
        const RunUsage(inputTokens: 21, outputTokens: 6),
      );
    });

    test('a test run that never reaches a model records nothing', () async {
      final usage = MemoryTestRunUsageStore();
      final box = harness(
        usage: usage,
        runTeam: (task) async => throw const StudioRuntimeUnavailable(),
      );
      final id = await save(box.drafts);

      await expectLater(
        box.runs.testRun(owner: wallet(owner), draftId: id, input: 'Hi'),
        throwsA(isA<StudioRuntimeUnavailable>()),
      );

      expect(usage.records, isEmpty);
    });
  });
}

final class _FullQuota implements TestRunQuota {
  @override
  Future<int> reserve({required String owner, required DateTime now}) async {
    throw StudioTestQuotaExceeded(DateTime.utc(2026, 10, 15));
  }
}

final class _RecordingPaidQuota implements PaidRunQuota {
  final calls = <int>[];

  @override
  Future<void> reserve({
    required String owner,
    required int draftId,
    required DateTime now,
  }) async {
    calls.add(draftId);
  }
}
