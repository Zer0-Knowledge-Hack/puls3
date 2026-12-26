@Tags(['integration'])
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:puls3_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
// The test server is built without `run`, so it has no auth handler; this is
// Serverpod's own hook for setting one in tests.
// ignore: implementation_imports
import 'package:serverpod/src/server/server.dart' show ServerInternalMethods;
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'sdk_contract/sdk_world.dart';
import 'test_tools/serverpod_test_tools.dart';

/// The TypeScript MCP server (`puls3_mcp_ts`, #455) against this server over
/// HTTP (#375).
///
/// The same world as `sdk_contract_test.dart`: real HTTP, a CLI session from
/// the real wallet sign-in, the real endpoints and database, a faked chain.
/// The MCP server is the real `puls3-mcp` binary, started with `node` as an
/// MCP client starts it, and spoken to over stdin and stdout. So each tool's
/// arguments, its SDK call and its error text are checked against what this
/// server stores and answers. The world lives only in this Dart process,
/// which is why the test is here and drives the TypeScript binary.
///
/// It needs `node` (20 or later) and a build of `puls3_mcp_ts`
/// (`npm ci && npm run build`), as the `server` job in CI does.
void main() {
  withServerpod(
    'Given the TypeScript MCP tools over HTTP (#375, #455)',
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, _) {
      late SdkWorld world;
      late _McpProcess mcp;

      setUpAll(() async {
        AuthServices.set(tokenManagerBuilders: [JwtConfigFromPasswords()]);
        Serverpod.instance.server.setAuthenticationHandlerForTesting(
          AuthServices.instance.authenticationHandler,
        );
        world = await SdkWorld.start(sessionBuilder);
        // One sign-in for the group: the challenge endpoint is rate limited.
        mcp = await _McpProcess.start({
          'PULS3_API_URL': world.apiUrl.toString(),
          'PULS3_REFRESH_TOKEN': await world.cliRefreshToken(),
          'PULS3_NODE_SESSION_FILE': world.scratchFile('node-session.json'),
          'PULS3_WALLET': world.wallet,
        });
      });

      tearDownAll(() async {
        await mcp.close();
        await world.close();
      });

      /// The JSON a successful tool returned.
      Future<Map<String, Object?>> ok(
        String tool, [
        Map<String, Object?>? args,
      ]) async {
        final result = await mcp.callTool(tool, args);
        expect(result.isError, isFalse, reason: result.text);
        return jsonDecode(result.text) as Map<String, Object?>;
      }

      /// A hire of the session wallet with its `create_job` confirmed.
      Future<HireRecord> openHire(String requestId) async {
        final created = await world.createHire(requestId: requestId);
        return HireRecord.db.updateRow(
          world.db,
          (await HireRecord.db.findById(world.db, created.hire.id))!.copyWith(
            jobId: 9000 + created.hire.id,
          ),
        );
      }

      /// [openHire], funded, with the agent's `submit` confirmed (#454).
      Future<HireRecord> submittedHire(String requestId) async {
        final hire = await openHire(requestId);
        await HirePaymentRecord.db.insertRow(
          world.db,
          HirePaymentRecord(
            hireId: hire.id!,
            transactionHash: 'fund-${hire.id}',
            jobId: hire.jobId!,
            payer: world.wallet,
            payee: 'GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY',
            amount: agentPrice,
          ),
        );
        await ChainSubmission.db.insertRow(
          world.db,
          ChainSubmission(
            purpose: 'submit',
            transaction: 'submit-${hire.id}',
            state: 'confirmed',
            updatedAt: DateTime.now().toUtc(),
            hireId: hire.id,
          ),
        );
        return hire;
      }

      Future<EscrowPreparation> currentPreparation(int hireId) async =>
          (await EscrowPreparation.db.findFirstRow(
            world.db,
            where: (t) => t.hireId.equals(hireId) & t.supersededAt.equals(null),
            orderByList: (t) => [t.id.desc()],
          ))!;

      test('lists the seven tools, hire_start included (#405)', () async {
        final tools = await mcp.request('tools/list') as Map<String, Object?>;
        expect(
          [for (final tool in tools['tools']! as List) (tool as Map)['name']],
          [
            'catalog_list',
            'catalog_get',
            'hire_start',
            'hire_get',
            'hire_prepare_complete',
            'hire_prepare_reject',
            'studio_test_run',
          ],
        );
      });

      test('catalog_list lists what the server lists', () async {
        final result = await mcp.callTool('catalog_list');

        expect(result.isError, isFalse, reason: result.text);
        final agents = jsonDecode(result.text) as List<Object?>;
        expect(agents, hasLength(1));
        final agent = agents.single! as Map<String, Object?>;
        expect(agent['id'], 'agt-001');
        expect(agent['registryId'], agentRegistryId);
      });

      // The hire_start cases come from #454 (@fercodes), moved from the Dart
      // MCP to the TypeScript one (#405).
      test(
        'hire_start stores the hire and returns its unsigned create_job',
        () async {
          const requestId = '  mcp-start-1  ';

          final started = await ok('hire_start', {
            'agentId': agentRegistryId,
            'input': '  summarize this  ',
            'requestId': requestId,
          });

          final hire = started['hire']! as Map<String, Object?>;
          final row = (await HireRecord.db.findById(
            world.db,
            hire['id']! as int,
          ))!;
          expect(row.agentId, agentRegistryId);
          expect(row.consumer, world.wallet);
          expect(row.input, '  summarize this  ');
          expect(row.requestId, requestId, reason: 'the key is opaque');

          final prepared =
              started['preparedCreateJob']! as Map<String, Object?>;
          final stored = await currentPreparation(row.id!);
          expect(prepared['purpose'], 'createJob');
          expect(prepared['preparationId'], stored.preparationId);
          expect(
            prepared['unsignedTransactionXdr'],
            stored.unsignedEnvelopeXdr,
          );
          expect(prepared['submitted'], isFalse);
          expect(
            world.codec
                .parse(prepared['unsignedTransactionXdr']! as String)
                .signatures,
            isEmpty,
            reason: 'nothing signs it in the MCP',
          );
        },
      );

      test('the same requestId returns the same hire', () async {
        final first = await ok('hire_start', {
          'agentId': agentRegistryId,
          'input': 'same request',
          'requestId': 'mcp-start-repeat',
        });
        final second = await ok('hire_start', {
          'agentId': agentRegistryId,
          'input': 'same request',
          'requestId': 'mcp-start-repeat',
        });

        expect(
          (second['hire']! as Map<String, Object?>)['id'],
          (first['hire']! as Map<String, Object?>)['id'],
        );
        expect(
          await HireRecord.db.count(
            world.db,
            where: (t) => t.requestId.equals('mcp-start-repeat'),
          ),
          1,
        );
      });

      test('hire_start of an unknown agent is AgentNotFound', () async {
        final result = await mcp.callTool('hire_start', {
          'agentId': 9999,
          'input': 'x',
          'requestId': 'mcp-start-missing',
        });

        expect(result.isError, isTrue);
        expect(
          result.text,
          'error: AgentNotFound: no visible agent with registry id 9999',
        );
      });

      test('hire_prepare_complete returns the unsigned complete', () async {
        final hire = await submittedHire('mcp-complete');

        final prepared = await ok('hire_prepare_complete', {'hireId': hire.id});

        final stored = await currentPreparation(hire.id!);
        expect(prepared['purpose'], 'complete');
        expect(prepared['signer'], world.wallet);
        expect(prepared['preparationId'], stored.preparationId);
        expect(
          prepared['unsignedTransactionXdr'],
          stored.unsignedEnvelopeXdr,
        );
        expect(prepared['submitted'], isFalse);
      });

      test('hire_get returns the stored hire for the session wallet', () async {
        final created = await world.createHire(requestId: 'mcp-get');

        final hire = await ok('hire_get', {'hireId': created.hire.id});

        final row = (await HireRecord.db.findById(world.db, created.hire.id))!;
        expect(hire['id'], row.id);
        expect(hire['consumer'], row.consumer);
        expect(hire['priceUsdcStroops'], row.price);
        expect(hire['agentId'], 'agt-001');
        expect(hire['input'], row.input);
      });

      test('hire_prepare_reject stores the reject and sends nothing', () async {
        final hire = await openHire('mcp-reject');

        final prepared = await ok('hire_prepare_reject', {
          'hireId': hire.id,
          'reason': '  wrong agent  ',
        });

        final stored = await currentPreparation(hire.id!);
        expect(prepared['purpose'], 'reject');
        expect(prepared['submitted'], isFalse);
        expect(prepared['preparationId'], stored.preparationId);
        expect(prepared['unsignedTransactionXdr'], stored.unsignedEnvelopeXdr);
        expect(stored.rejectReason, 'wrong agent');
        expect(
          await ChainSubmission.db.count(
            world.db,
            where: (t) => t.hireId.equals(hire.id!),
          ),
          0,
        );
      });

      test(
        'a typed server error with details keeps its code (#390)',
        () async {
          final hire = await openHire('mcp-complete-open');

          final result = await mcp.callTool('hire_prepare_complete', {
            'hireId': hire.id,
          });

          expect(result.isError, isTrue);
          expect(result.text, 'error: InvalidHireTransition: ');
        },
      );

      test("another wallet's hire is refused by the server", () async {
        final created = await world.createHire(requestId: 'mcp-other');

        final result = await mcp.callTool('hire_get', {
          'hireId': created.hire.id,
          'wallet': 'GBY33NK3HMKQUKHL7YSCJ2W5JMJ62MEVKEJTRUWNQXBQIFLUVZY6TJ4R',
        });

        expect(result.isError, isTrue);
        expect(result.text, 'error: WalletMismatch: ');
      });

      test(
        'studio_test_run runs the stored draft on the input as given',
        () async {
          final draftId = await world.saveDraft();
          world.studioTasks.clear();

          final run = await ok('studio_test_run', {
            'draftId': draftId,
            'input': '  A long note.  ',
          });

          expect(world.studioTasks.single.input, '  A long note.  ');
          expect(run['output'], 'echo:   A long note.  ');
        },
      );

      test('the server log never carries the refresh token', () {
        expect(mcp.stderr, isNot(contains('sajrt:')));
      });

      // Last: it ends every CLI session of the wallet, the group's included.
      test(
        'a session ended by "Revoke all" is SessionExpired (#469)',
        () async {
          final app = await world.signedInApp();
          addTearDown(app.close);
          final grant = await app.cliSession.create(label: 'laptop');
          expect(
            [for (final s in await app.cliSession.list()) s.label],
            contains('laptop'),
          );

          expect(await app.cliSession.revokeAll(), greaterThanOrEqualTo(1));

          final other = await _McpProcess.start({
            'PULS3_API_URL': world.apiUrl.toString(),
            'PULS3_REFRESH_TOKEN': grant.refreshToken,
            'PULS3_NODE_SESSION_FILE': world.scratchFile(
              'revoked-session.json',
            ),
            'PULS3_WALLET': world.wallet,
          });
          addTearDown(other.close);
          final result = await other.callTool('hire_get', {'hireId': 1});
          expect(result.isError, isTrue);
          expect(result.text, startsWith('error: SessionExpired'));

          // The app's own session still answers.
          expect(await app.cliSession.list(), isEmpty);
        },
      );
    },
  );
}

/// What `tools/call` answered.
typedef _ToolResult = ({bool isError, String text});

/// `puls3-mcp` started with `node`, spoken to as an MCP client does: one
/// JSON-RPC message per line on stdin and stdout.
final class _McpProcess {
  _McpProcess._(this._process) {
    _process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(_onLine);
    _process.stderr.transform(utf8.decoder).listen(_stderr.write);
  }

  /// The built binary, from `puls3_server/` where `dart test` runs.
  static const script = '../puls3_mcp_ts/dist/bin/puls3-mcp.js';

  final Process _process;
  final _pending = <int, Completer<Object?>>{};
  final _stderr = StringBuffer();
  var _nextId = 1;

  /// Everything the server wrote for a person.
  String get stderr => '$_stderr';

  static Future<_McpProcess> start(Map<String, String> environment) async {
    if (!File(script).existsSync()) {
      throw StateError(
        '$script is missing: run `npm ci && npm run build` in puls3_mcp_ts.',
      );
    }
    final mcp = _McpProcess._(
      await Process.start('node', [script], environment: environment),
    );
    await mcp.request('initialize', {
      'protocolVersion': '2025-06-18',
      'capabilities': <String, Object?>{},
      'clientInfo': {'name': 'contract test', 'version': '0.0.1'},
    });
    mcp._send({'jsonrpc': '2.0', 'method': 'notifications/initialized'});
    return mcp;
  }

  void _onLine(String line) {
    if (line.trim().isEmpty) return;
    final message = jsonDecode(line) as Map<String, Object?>;
    final completer = _pending.remove(message['id']);
    if (completer == null) return;
    if (message['error'] case final Map<String, Object?> error) {
      completer.completeError(StateError('JSON-RPC error: $error'));
    } else {
      completer.complete(message['result']);
    }
  }

  void _send(Map<String, Object?> message) =>
      _process.stdin.writeln(jsonEncode(message));

  /// The result of [method], or a [StateError] with the server's stderr.
  Future<Object?> request(String method, [Map<String, Object?>? params]) {
    final id = _nextId++;
    final completer = _pending[id] = Completer<Object?>();
    _send({
      'jsonrpc': '2.0',
      'id': id,
      'method': method,
      'params': ?params,
    });
    return completer.future.timeout(
      const Duration(seconds: 30),
      onTimeout: () => throw StateError(
        'no answer to $method in 30 s; puls3-mcp stderr:\n$_stderr',
      ),
    );
  }

  Future<_ToolResult> callTool(
    String name, [
    Map<String, Object?>? arguments,
  ]) async {
    final result =
        await request('tools/call', {
              'name': name,
              'arguments': arguments ?? <String, Object?>{},
            })
            as Map<String, Object?>;
    return (
      isError: result['isError'] == true,
      text: [
        for (final content in result['content']! as List)
          (content as Map<String, Object?>)['text'],
      ].join('\n'),
    );
  }

  Future<void> close() async {
    await _process.stdin.close();
    await _process.exitCode.timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        _process.kill();
        return -1;
      },
    );
  }
}
