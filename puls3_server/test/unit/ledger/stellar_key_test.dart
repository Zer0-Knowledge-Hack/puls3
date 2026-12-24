import 'dart:typed_data';

import 'package:puls3_server/src/ledger/stellar_key.dart';
import 'package:puls3_server/src/ledger/strkey.dart';
import 'package:test/test.dart';

void main() {
  final key = StellarSigningKey.fromSeed(Uint8List(32)..[0] = 7);

  test('the secret restores the same account', () {
    expect(StellarSigningKey.fromSecret(key.secret).address, key.address);
  });

  test('toString shows the account and never the secret', () {
    expect('$key', contains(key.address.value));
    expect('$key', isNot(contains(key.secret)));
  });

  test('accountOfPublicKey is the inverse of rawKey', () {
    expect(accountOfPublicKey(rawKey(key.address)), key.address);
  });

  test('a value that is not a secret is refused', () {
    expect(
      () => StellarSigningKey.fromSecret('not-a-secret'),
      throwsA(anything),
    );
  });
}
