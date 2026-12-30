import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puls3_server/src/runtime/adapters/anthropic_runtime.dart';
import 'package:puls3_server/src/runtime/adapters/workers_ai_runtime.dart';
import 'package:puls3_server/src/runtime/agent_runner.dart';
import 'package:puls3_server/src/runtime/conversation.dart';
import 'package:puls3_server/src/runtime/run_usage.dart';
import 'package:test/test.dart';

const _toolModel = '@cf/mistralai/mistral-small-3.1-24b-instruct';

RuntimeTask _task(String provider) => RuntimeTask(
  provider: provider,
  modelId: provider == 'anthropic' ? 'claude-opus-5-5' : _toolModel,
  systemPrompt: 'Summarize.',
  input: 'Text',
  maxInputChars: 100,
  maxOutputChars: 100,
);

ConversationTask _conversation(String provider) => ConversationTask(
  provider: provider,
  modelId: provider == 'anthropic' ? 'claude-opus-5-5' : _toolModel,
  systemPrompt: 'Summarize.',
  messages: [UserMessage('Text')],
  tools: const [
    ToolSpec(name: 'search', description: 'Search.', parameters: {}),
  ],
  maxInputChars: 100,
  maxOutputChars: 100,
);

http.Client _answers(Object body, [int status = 200]) => MockClient(
  (_) async => http.Response(jsonEncode(body), status),
);

/// The usage [call] reported, whether or not it failed.
Future<RunUsage> _measure(Future<Object?> Function() call) async {
  final meter = UsageMeter();
  try {
    await meter.measure(call);
  } on RuntimeFailure {
    // A failed call still counts.
  }
  return meter.total;
}

Map<String, Object?> _claude(
  Map<String, Object?>? usage, {
  String stopReason = 'end_turn',
}) => {
  'content': [
    {'type': 'text', 'text': 'ok'},
  ],
  'stop_reason': stopReason,
  'usage': ?usage,
};

void main() {
  group('Anthropic', () {
    Future<RunUsage> complete(Object body, [int status = 200]) => _measure(
      () => AnthropicRuntime(
        httpClient: _answers(body, status),
        apiKey: 'key',
      ).complete(_task('anthropic')),
    );

    test('reports the input and output tokens', () async {
      expect(
        await complete(_claude({'input_tokens': 10, 'output_tokens': 5})),
        const RunUsage(inputTokens: 10, outputTokens: 5),
      );
    });

    test('counts cached input tokens as input', () async {
      expect(
        await complete(
          _claude({
            'input_tokens': 10,
            'cache_creation_input_tokens': 3,
            'cache_read_input_tokens': 2,
            'output_tokens': 5,
          }),
        ),
        const RunUsage(inputTokens: 15, outputTokens: 5),
      );
    });

    test('adds every billed attempt of a server-side fallback', () async {
      expect(
        await complete(
          _claude({
            'input_tokens': 412,
            'output_tokens': 264,
            'iterations': [
              {'type': 'message', 'input_tokens': 535, 'output_tokens': 1},
              {
                'type': 'fallback_message',
                'input_tokens': 412,
                'output_tokens': 264,
              },
            ],
          }),
        ),
        const RunUsage(inputTokens: 947, outputTokens: 265),
      );
    });

    test('says when the answer has no usage', () async {
      expect(await complete(_claude(null)), const RunUsage.unreported());
    });

    test('keeps the usage of an answer that fails the run', () async {
      expect(
        await complete(
          _claude({
            'input_tokens': 7,
            'output_tokens': 9,
          }, stopReason: 'max_tokens'),
        ),
        const RunUsage(inputTokens: 7, outputTokens: 9),
      );
    });

    test('counts nothing for a refused request (HTTP error)', () async {
      expect(await complete({'type': 'error'}, 429), RunUsage.none);
    });

    test('reports the tokens of a conversation turn', () async {
      expect(
        await _measure(
          () => AnthropicRuntime(
            httpClient: _answers(
              _claude({'input_tokens': 4, 'output_tokens': 2}),
            ),
            apiKey: 'key',
          ).converse(_conversation('anthropic')),
        ),
        const RunUsage(inputTokens: 4, outputTokens: 2),
      );
    });
  });

  group('Workers AI', () {
    WorkersAiRuntime runtime(Object body) => WorkersAiRuntime(
      httpClient: _answers(body),
      accountId: 'acc',
      apiToken: 'token',
    );

    Map<String, Object?> run(Map<String, Object?>? usage) => {
      'success': true,
      'result': {'response': 'ok', 'usage': ?usage},
    };

    Map<String, Object?> chat(Map<String, Object?>? usage) => {
      'choices': [
        {
          'finish_reason': 'stop',
          'message': {'content': 'ok'},
        },
      ],
      'usage': ?usage,
    };

    const usage = {'prompt_tokens': 30, 'completion_tokens': 8};
    const expected = RunUsage(inputTokens: 30, outputTokens: 8);

    test('reports the tokens of a run', () async {
      expect(
        await _measure(
          () => runtime(run(usage)).complete(_task('workers-ai')),
        ),
        expected,
      );
    });

    test('says when a run has no usage', () async {
      expect(
        await _measure(() => runtime(run(null)).complete(_task('workers-ai'))),
        const RunUsage.unreported(),
      );
    });

    test('reports the tokens of a chat completion with tools', () async {
      expect(
        await _measure(
          () => runtime(chat(usage)).converse(_conversation('workers-ai')),
        ),
        expected,
      );
    });

    test('says when a chat completion has no usage', () async {
      expect(
        await _measure(
          () => runtime(chat(null)).converse(_conversation('workers-ai')),
        ),
        const RunUsage.unreported(),
      );
    });
  });

  test('a timed-out call is billed by the provider but not reported', () async {
    final runner = AgentRunner(
      runtime: AnthropicRuntime(
        httpClient: MockClient((_) => Completer<http.Response>().future),
        apiKey: 'key',
      ),
      timeout: const Duration(milliseconds: 20),
    );
    expect(
      await _measure(() => runner.run(_task('anthropic'))),
      const RunUsage.unreported(),
    );
  });

  group('a connection lost after the request was sent is unreported', () {
    final dropped = MockClient(
      (_) async => throw http.ClientException('Connection closed'),
    );
    final adapters = <String, Future<Object?> Function()>{
      'Anthropic': () => AnthropicRuntime(
        httpClient: dropped,
        apiKey: 'key',
      ).complete(_task('anthropic')),
      'Workers AI run': () => WorkersAiRuntime(
        httpClient: dropped,
        accountId: 'acc',
        apiToken: 'token',
      ).complete(_task('workers-ai')),
      'Workers AI chat': () => WorkersAiRuntime(
        httpClient: dropped,
        accountId: 'acc',
        apiToken: 'token',
      ).converse(_conversation('workers-ai')),
    };
    for (final MapEntry(key: name, value: call) in adapters.entries) {
      test(name, () async {
        expect(await _measure(call), const RunUsage.unreported());
      });
    }
  });

  test('a total with an unreported call stays unreported', () {
    const some = RunUsage(inputTokens: 1, outputTokens: 2);
    expect(
      some + some,
      const RunUsage(inputTokens: 2, outputTokens: 4),
    );
    expect(some + const RunUsage.unreported(), const RunUsage.unreported());
    expect(const RunUsage.unreported() + some, const RunUsage.unreported());
  });
}
