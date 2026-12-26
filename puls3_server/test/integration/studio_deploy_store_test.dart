@Tags(['integration'])
library;

import 'package:puls3_server/src/studio/serverpod_studio_deploy_store.dart';
import 'package:puls3_server/src/studio/studio_deploy_store.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given ServerpodStudioDeployStore', (sessionBuilder, _) {
    late ServerpodStudioDeployStore store;
    final hashA = 'a' * 64;
    final hashB = 'b' * 64;

    StudioDeployRow row(int draftId, String hash) => StudioDeployRow(
      draftId: draftId,
      owner: 'owner-$draftId',
      state: 'active',
      agentWallet: 'wallet-$draftId',
      registrationUri: 'https://puls3.test/registry/$hash',
      updatedAt: DateTime.utc(2026),
    );

    setUp(() async {
      store = ServerpodStudioDeployStore(sessionBuilder.build());
      await store.save(row(1, hashA));
      await store.save(row(2, hashB));
    });

    test('finds the deploy whose registration file has the hash', () async {
      expect((await store.findByManifestHash(hashA))?.draftId, 1);
      expect((await store.findByManifestHash(hashB))?.draftId, 2);
      expect(await store.findByManifestHash('c' * 64), isNull);
    });

    test('a value that is not a hash never matches as a pattern', () async {
      for (final value in ['%', '', '_' * 64, 'A' * 64, '%${'a' * 63}']) {
        expect(await store.findByManifestHash(value), isNull, reason: value);
      }
    });
  });
}
