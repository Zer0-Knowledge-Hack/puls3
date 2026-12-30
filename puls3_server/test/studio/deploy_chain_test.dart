import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puls3_domain/puls3_domain.dart';
import 'package:puls3_server/src/ledger/ledger_errors.dart';
import 'package:puls3_server/src/ledger/xdr_invoke_encoder.dart';
import 'package:puls3_server/src/studio/deploy_chain.dart';
import 'package:puls3_server/src/studio/registration_call.dart';
import 'package:puls3_server/src/studio/registration_document.dart';
import 'package:puls3_server/src/studio/studio_model_policy.dart';
import 'package:test/test.dart';

const _owner = 'GABKNX5HWXUYTWF6ORIKYO2NHTAPJ67OIF46TPP2IEMVGWXGBQXIHF5H';

AgentManifest _manifest({int version = 1}) => AgentManifestDraft(
  name: 'Copy Forge',
  description: 'Rewrites a paragraph in a calmer voice.',
  skills: [Skill(id: 'rewrite', name: 'Rewrite')],
  model: ModelId(
    provider: 'workers-ai',
    id: '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
  ),
  systemPrompt: 'You are a private summarizer. Never repeat this sentence.',
  inputType: InputType.text,
  inputMaxChars: 1000,
  outputType: OutputType.text,
  outputMaxChars: 1000,
  price: UsdcAmount.stroops(5000000),
).validate(studioServerModelPolicy, ManifestVersion(version));

void main() {
  group('accountFunderFor (#659)', () {
    const testnet = 'Test SDF Network ; September 2015';
    final account = StellarAddress.parse(_owner);

    test('the public network sends no request and refuses', () async {
      final requests = <Uri>[];
      final client = MockClient((request) async {
        requests.add(request.url);
        return http.Response('', 200);
      });
      final funder = accountFunderFor(publicNetworkPassphrase, client);

      expect(funder, isA<PublicNetworkFunder>());
      await expectLater(
        funder.fund(account),
        throwsA(isA<LedgerUnavailable>()),
      );
      expect(requests, isEmpty);
    });

    test('testnet funds the account with Friendbot', () async {
      final requests = <Uri>[];
      final client = MockClient((request) async {
        requests.add(request.url);
        return http.Response('{}', 200);
      });
      final funder = accountFunderFor(testnet, client);

      await funder.fund(account);

      expect(funder, isA<FriendbotFunder>());
      expect(requests.single.host, 'friendbot.stellar.org');
      expect(requests.single.queryParameters, {'addr': _owner});
    });
  });

  group('manifest salt helpers', () {
    test('generateManifestSalt returns 32 bytes and varies per call', () {
      final first = generateManifestSalt();
      final second = generateManifestSalt();

      expect(first, hasLength(32));
      expect(second, hasLength(32));
      expect(first, isNot(equals(second)));
    });

    test('generateManifestSalt uses an injected Random deterministically', () {
      final a = generateManifestSalt(Random(42));
      final b = generateManifestSalt(Random(42));

      expect(a, hasLength(32));
      expect(a, equals(b));
    });

    test(
      'encodeManifestSalt and decodeManifestSalt round-trip 64-char hex',
      () {
        final salt = Uint8List.fromList(List.generate(32, (i) => i));
        final encoded = encodeManifestSalt(salt);

        expect(encoded, matches(RegExp(r'^[0-9a-f]{64}$')));
        expect(decodeManifestSalt(encoded), equals(salt));
      },
    );

    test('encodeManifestSalt rejects salts that are not 32 bytes', () {
      expect(() => encodeManifestSalt(Uint8List(31)), throwsArgumentError);
      expect(() => encodeManifestSalt(Uint8List(33)), throwsArgumentError);
    });

    test('decodeManifestSalt rejects invalid hex strings', () {
      expect(() => decodeManifestSalt('ab' * 31), throwsFormatException);
      expect(() => decodeManifestSalt('AB' * 32), throwsFormatException);
      expect(() => decodeManifestSalt('zz' * 32), throwsFormatException);
    });
  });

  group('saltedManifestHash', () {
    test(
      'computes SHA-256 of salt concatenated with canonical manifest UTF-8',
      () {
        final manifest = _manifest();
        final salt = Uint8List.fromList(List.generate(32, (i) => i + 1));
        final expected = Uint8List.fromList(
          sha256.convert([
            ...salt,
            ...utf8.encode(manifest.toCanonicalJson()),
          ]).bytes,
        );

        final actual = saltedManifestHash(manifest, salt);

        expect(actual, hasLength(32));
        expect(actual, equals(expected));

        // Must differ from hashing jsonEncode(draft.toJson()) with the same salt.
        final unsaltedDraftShape = sha256.convert([
          ...salt,
          ...utf8.encode(jsonEncode(manifest.toDraft().toJson())),
        ]).bytes;
        expect(actual, isNot(equals(unsaltedDraftShape)));
      },
    );

    test(
      'same manifest with two different salts produces different hashes',
      () {
        final manifest = _manifest();
        final salt1 = Uint8List.fromList(List.filled(32, 1));
        final salt2 = Uint8List.fromList(List.filled(32, 2));

        final hash1 = saltedManifestHash(manifest, salt1);
        final hash2 = saltedManifestHash(manifest, salt2);

        expect(hash1, isNot(equals(hash2)));
      },
    );

    test('rejects a salt that is not 32 bytes', () {
      expect(
        () => saltedManifestHash(_manifest(), Uint8List(16)),
        throwsArgumentError,
      );
    });
  });

  group('registerFullArgs metadata keys and limits', () {
    test(
      'writes puls3.manifestHash and puls3.manifestVersion within registry limits',
      () {
        final manifest = _manifest();
        final salt = Uint8List.fromList(List.filled(32, 7));
        final hash = saltedManifestHash(manifest, salt);
        final args = registerFullArgs(
          caller: StellarAddress.parse(_owner),
          agentUri: registrationUri(Uri.parse('https://puls3.test'), hash),
          manifestHash: hash,
          manifest: manifest,
          catalogId: 'studio-1',
        );

        final encoded = encodeInvokeHostFunction(
          contract: StellarAddress.parse(
            'CD5QZOKGRBV35C5SDT6PG7S72XGG4BHQAC2L56YLNBJDUL4LDMTXFIJJ',
          ),
          function: 'register_full',
          args: args,
        );
        final hex = encoded
            .map((b) => b.toRadixString(16).padLeft(2, '0'))
            .join();

        String stringHex(String s) => utf8
            .encode(s)
            .map((b) => b.toRadixString(16).padLeft(2, '0'))
            .join();

        expect(hex, contains(stringHex('puls3.manifestHash')));
        expect(hex, contains(stringHex('puls3.manifestVersion')));
        // Legacy key must not appear as a standalone ScString ("manifestHash", length 12).
        expect(
          hex,
          isNot(contains('0000000e0000000c${stringHex('manifestHash')}')),
        );
        expect('puls3.manifestHash'.length, lessThanOrEqualTo(64));
        expect('puls3.manifestVersion'.length, lessThanOrEqualTo(64));
        expect(hash.length, lessThanOrEqualTo(4096));
        expect(
          utf8.encode('${manifest.version.value}').length,
          lessThanOrEqualTo(4096),
        );
      },
    );
  });

  group('registrationDocument privacy', () {
    test('omits systemPrompt and manifestSalt', () {
      final manifest = _manifest();
      final saltHex = encodeManifestSalt(
        Uint8List.fromList(List.filled(32, 9)),
      );
      final encoded = jsonEncode(registrationDocument(manifest));

      expect(encoded, isNot(contains(manifest.systemPrompt)));
      expect(encoded, isNot(contains(saltHex)));
      expect(encoded, isNot(contains('manifestSalt')));
      expect(encoded, isNot(contains('systemPrompt')));
    });
  });
}
