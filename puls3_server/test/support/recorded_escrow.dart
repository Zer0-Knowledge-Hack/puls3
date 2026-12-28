import 'package:puls3_domain/puls3_domain.dart';

/// The testnet escrow 0.1.0 of the recorded answers in `test/`. It does not
/// follow `StellarConfig.testnet`, which moves when the escrow rotates (#421).
final recordedEscrow = StellarAddress.parse(
  'CBRD7A7MXINM7LREKCL3RMKRQ5UMLGKNHAEYY4JT7MVBBB7R5QV4TPE2',
);
