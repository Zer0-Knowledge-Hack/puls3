import 'package:puls3_server/src/agent/catalog_allowlist.dart';
import 'package:test/test.dart';

const _enabledKey = 'PULS3_CATALOG_ALLOWLIST_ENABLED';
const _reviewedKey = 'PULS3_REVIEWED_AGENT_IDS';

void main() {
  group('CatalogAllowlist.fromEnvironment', () {
    test('is off by default and when false or blank', () {
      for (final env in [
        const <String, String>{},
        const {_enabledKey: 'false'},
        const {_enabledKey: ''},
        const {_enabledKey: '   '},
      ]) {
        final allowlist = CatalogAllowlist.fromEnvironment(env);
        expect(allowlist.enabled, isFalse, reason: '$env');
        expect(allowlist.reviewedIds, isEmpty);
      }
    });

    test('reads the reviewed ids when enabled', () {
      final allowlist = CatalogAllowlist.fromEnvironment(const {
        _enabledKey: 'true',
        _reviewedKey: ' 12, ,34,',
      });

      expect(allowlist.enabled, isTrue);
      expect(allowlist.reviewedIds, {12, 34});
    });

    test('rejects any other switch value instead of silently disabling it', () {
      for (final bad in [
        'TRUE',
        'False',
        '1',
        '0',
        'yes',
        'on',
        ' true',
        'true ',
        ' false',
        'false ',
      ]) {
        expect(
          () => CatalogAllowlist.fromEnvironment({_enabledKey: bad}),
          throwsA(
            isA<ArgumentError>()
                .having((e) => e.name, 'name', _enabledKey)
                .having((e) => e.invalidValue, 'invalidValue', bad),
          ),
          reason: bad,
        );
      }
    });

    test('a malformed id is an ArgumentError naming only that id', () {
      try {
        CatalogAllowlist.fromEnvironment(const {
          _enabledKey: 'true',
          _reviewedKey: '12,secret-ish,34',
        });
        fail('expected an ArgumentError');
      } on ArgumentError catch (e) {
        expect(e.name, _reviewedKey);
        expect(e.invalidValue, 'secret-ish');
        final text = e.toString();
        expect(text, isNot(contains('12,secret-ish,34')));
      }
    });

    test('off allows everything without asking Studio', () async {
      var asked = 0;

      expect(
        await CatalogAllowlist.off.allows(42, (ids) async {
          asked++;
          return ids;
        }),
        isTrue,
      );
      expect(asked, 0);
      expect(
        await CatalogAllowlist.off.allowedAmong([42, 43], (ids) async {
          asked++;
          return ids;
        }),
        {42, 43},
      );
      expect(asked, 0);
    });

    test(
      'on allows reviewed ids without asking Studio and asks once',
      () async {
        final allowlist = CatalogAllowlist.fromEnvironment(const {
          _enabledKey: 'true',
          _reviewedKey: '12',
        });
        final asked = <Set<int>>[];

        expect(
          await allowlist.allows(12, (ids) async {
            asked.add(ids);
            return const {};
          }),
          isTrue,
        );
        expect(asked, isEmpty);

        expect(
          await allowlist.allows(13, (ids) async {
            asked.add(ids);
            return {13};
          }),
          isTrue,
        );
        expect(asked, [
          {13},
        ]);

        expect(
          await allowlist.allowedAmong([12, 13, 14], (ids) async {
            asked.add(ids);
            return {14};
          }),
          {12, 14},
        );
        expect(asked.last, {13, 14});
      },
    );
  });
}
