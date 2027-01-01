import 'package:puls3_domain/puls3_domain.dart' show HireStatus, StellarAddress;
import 'package:puls3_server/src/generated/protocol.dart';
import 'package:puls3_server/src/hire/hire_relay_config.dart';
import 'package:puls3_server/src/ledger/ledger_errors.dart';
import 'package:test/test.dart';

import '../support/relay_rig.dart';

const _key = 'PULS3_ESCROW_MIN_APPROVAL_WINDOW_SECONDS';
const _day = 86400;
final _wallet = StellarAddress.parse(alice);

void main() {
  group('prepareFund and the approval window (#669)', () {
    late RelayRig rig;
    setUp(() => rig = RelayRig());

    void expectNothingToSign() {
      expect(rig.preparations.all, isEmpty);
      expect(rig.accounts.simulated, isEmpty);
      expect(rig.codec.built, isEmpty);
    }

    test('a window below the minimum gives a specific error and nothing to '
        'sign', () async {
      final hire = await rig.hire(status: HireStatus.open);
      rig.approvalWindow = () async => _day - 1;

      await expectLater(
        rig.service.prepareFund(_wallet, hire.id),
        throwsA(
          api(
            'ApprovalWindowTooShort',
            details: {
              'windowSeconds': '${_day - 1}',
              'minimumSeconds': '$_day',
            },
          ),
        ),
      );
      expectNothingToSign();
    });

    for (final window in [_day, _day * 3]) {
      test('a window of $window s funds as before', () async {
        final hire = await rig.hire(status: HireStatus.open);
        rig.approvalWindow = () async => window;

        final prepared = await rig.service.prepareFund(_wallet, hire.id);

        expect(prepared.unsignedTransactionXdr, isNotEmpty);
      });
    }

    test('a fund with a reserve is checked too', () async {
      final hire = await rig.hire(
        status: HireStatus.open,
        subcontractReserve: 1000000,
      );
      rig.approvalWindow = () async => 1;

      await expectLater(
        rig.service.prepareFund(_wallet, hire.id),
        throwsA(api('ApprovalWindowTooShort')),
      );
      expectNothingToSign();
    });

    for (final failure in <Exception>[
      const LedgerUnavailable('no answer'),
      const FormatException('not a u64'),
    ]) {
      test('a window that cannot be read (${failure.runtimeType}) can be '
          'retried', () async {
        final hire = await rig.hire(status: HireStatus.open);
        rig.approvalWindow = () async => throw failure;

        await expectLater(
          rig.service.prepareFund(_wallet, hire.id),
          throwsA(api('ChainDataUnavailable')),
        );
        expectNothingToSign();

        rig.approvalWindow = () async => _day;
        final prepared = await rig.service.prepareFund(_wallet, hire.id);
        expect(prepared.unsignedTransactionXdr, isNotEmpty);
      });
    }

    test('the window is read for each payment, never remembered', () async {
      final hire = await rig.hire(status: HireStatus.open);
      await rig.service.prepareFund(_wallet, hire.id);
      expect(rig.approvalWindowReads, 1);

      rig.approvalWindow = () async => 60;
      await expectLater(
        rig.service.prepareFund(_wallet, hire.id),
        throwsA(api('ApprovalWindowTooShort')),
      );
      expect(rig.approvalWindowReads, 2);
    });

    test('the calls after the payment do not depend on it', () async {
      final hire = await rig.hire(status: HireStatus.submitted);
      rig.approvalWindow = () async => 1;

      await rig.service.prepareComplete(_wallet, hire.id);

      expect(rig.approvalWindowReads, 0);
    });

    test('the configured minimum applies', () async {
      final short = RelayRig(environment: {...relayEnvironment(), _key: '15'})
        ..approvalWindow = () async => 15;
      final hire = await short.hire(status: HireStatus.open);

      final prepared = await short.service.prepareFund(_wallet, hire.id);

      expect(prepared.unsignedTransactionXdr, isNotEmpty);
    });
  });

  group('minApprovalWindowSeconds', () {
    test('is 1 day when unset or blank', () {
      for (final env in <Map<String, String>>[
        {},
        {_key: ''},
        {_key: '  '},
      ]) {
        expect(HireRelayConfig(env).minApprovalWindowSeconds, _day);
      }
    });

    test('an invalid value is refused, never replaced by the default', () {
      for (final value in ['0', '-1', '1.5', 'one day']) {
        expect(
          () => HireRelayConfig({_key: value}).minApprovalWindowSeconds,
          throwsA(
            isA<HireConfigurationMissing>().having(
              (e) => e.setting,
              'setting',
              _key,
            ),
          ),
          reason: value,
        );
      }
    });
  });
}
