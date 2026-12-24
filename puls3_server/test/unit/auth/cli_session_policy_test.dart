import 'dart:convert';
import 'dart:typed_data';

import 'package:puls3_server/src/auth/cli_session_policy.dart';
import 'package:puls3_server/src/generated/protocol.dart'
    show Puls3ApiException;
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

void main() {
  group('cliSessionLabelOf', () {
    test('trims the name; a missing or blank one is null', () {
      expect(cliSessionLabelOf('  laptop '), 'laptop');
      expect(cliSessionLabelOf('Cursor MCP'), 'Cursor MCP');
      expect(cliSessionLabelOf('portátil ñ'), 'portátil ñ');
      expect(cliSessionLabelOf(null), isNull);
      expect(cliSessionLabelOf(''), isNull);
      expect(cliSessionLabelOf('   '), isNull);
    });

    test('accepts 32 characters, counting one outside the BMP as one', () {
      expect(cliSessionLabelOf('x' * 32), 'x' * 32);
      expect(cliSessionLabelOf('🚀' * 32), '🚀' * 32);
    });

    for (final (what, label) in [
      ('33 characters', 'x' * 33),
      ('a line break', 'lap\ntop'),
      ('a null character', 'lap\u0000top'),
      ('an escape', 'lap\u001b[31mtop'),
      ('a C1 control', 'lap\u0085top'),
      ('a line separator', 'lap\u2028top'),
      ('a zero-width space', 'lap\u200btop'),
      ('a direction override', 'lap\u202etop'),
      ('a pasted token', 'sajrt:${'A' * 40}'),
    ]) {
      test('refuses $what without repeating it', () {
        expect(
          () => cliSessionLabelOf(label),
          throwsA(
            isA<Puls3ApiException>()
                .having((e) => e.code, 'code', 'InvalidCliSessionLabel')
                .having((e) => '$e', 'text', isNot(contains(label))),
          ),
        );
      });
    }
  });

  group('isCliSessionExpired', () {
    final created = DateTime.utc(2026, 11, 11, 12);

    test('refreshes until 72 hours after creation', () {
      expect(isCliSessionExpired(created, created), isFalse);
      expect(
        isCliSessionExpired(
          created,
          created.add(const Duration(hours: 71, minutes: 59, seconds: 59)),
        ),
        isFalse,
      );
    });

    test('the 72-hour mark itself is expired, and everything after', () {
      expect(
        isCliSessionExpired(created, created.add(cliSessionLifetime)),
        isTrue,
      );
      expect(
        isCliSessionExpired(created, created.add(const Duration(days: 30))),
        isTrue,
      );
    });

    test('compares instants, whatever the time zone', () {
      final local = created.toLocal();
      expect(
        isCliSessionExpired(local, created.add(cliSessionLifetime)),
        isTrue,
      );
      expect(cliSessionExpiresAt(local), created.add(cliSessionLifetime));
    });
  });

  group('refreshTokenIdOf', () {
    final id = UuidValue.withValidation('0f5b3a1e-6c2d-4f7a-9b8e-1d2c3b4a5f60');
    final idPart = base64Encode(id.toBytes());
    final secret = base64Encode(Uint8List(8));

    test('reads the id of a core refresh token', () {
      expect(refreshTokenIdOf('sajrt:$idPart:$secret:$secret'), id);
    });

    test('anything else is null, never a throw', () {
      for (final token in [
        '',
        'sajrt',
        'sajrt:$idPart:$secret',
        'other:$idPart:$secret:$secret',
        'sajrt:not base64!:$secret:$secret',
        'sajrt:${base64Encode([1, 2, 3])}:$secret:$secret',
      ]) {
        expect(refreshTokenIdOf(token), isNull, reason: token);
      }
    });
  });
}
