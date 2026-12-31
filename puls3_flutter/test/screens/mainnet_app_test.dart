import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puls3_flutter/src/hire/hire_flow_controller.dart';
import 'package:puls3_flutter/src/ui/molecules/mainnet_strip.dart';
import 'package:puls3_flutter/src/ui/molecules/wallet_chip.dart';
import 'package:puls3_flutter/src/ui/organisms/agent_hire_panel.dart';
import 'package:puls3_flutter/src/wallet/mock_wallet.dart';
import 'package:puls3_flutter/src/wallet/wallet_port.dart';

import '../helpers.dart';

void main() {
  const routes = [
    '/',
    '/market',
    '/agent/agt-001',
    '/studio',
    '/studio/agents',
    '/hires',
    '/developers',
    '/brand',
  ];

  testWidgets('every screen of a mainnet app says that payments are real', (
    tester,
  ) async {
    useNetwork(testMainnet);
    for (final location in routes) {
      for (final size in const [Size(1440, 1000), Size(360, 740)]) {
        await pumpApp(tester, location: location, size: size);
        expect(
          find.text('Mainnet: payments use real USDC').hitTestable(),
          findsOneWidget,
          reason: '$location at $size',
        );
      }
    }
  });

  testWidgets('the strip is whole in every language', (tester) async {
    useNetwork(testMainnet);
    for (final locale in const [
      Locale('en'),
      Locale('es'),
      Locale('pt'),
      Locale('pt', 'PT'),
    ]) {
      await pumpApp(
        tester,
        location: '/market',
        size: const Size(320, 640),
        locale: locale,
      );
      final strip = tester.getRect(find.byType(MainnetStrip));
      expect(strip.height, MainnetStrip.height);
      // The text is scaled down to fit, never below a readable size.
      final text = find.descendant(
        of: find.byType(MainnetStrip),
        matching: find.byType(Text),
      );
      expect(tester.getRect(text).width, lessThanOrEqualTo(strip.width));
      expect(tester.getRect(text).height, greaterThan(9), reason: '$locale');
    }
  });

  testWidgets('a sheet does not cover the strip', (tester) async {
    useNetwork(testMainnet);
    await pumpApp(tester, location: '/market', size: const Size(360, 740));
    await tester.tap(find.byType(WalletChip));
    await advance(tester, const Duration(milliseconds: 400));
    expect(find.text('Connect Demo wallet'), findsOneWidget);
    expect(find.byType(MainnetStrip).hitTestable(), findsOneWidget);
  });

  testWidgets('testnet shows no mainnet strip', (tester) async {
    for (final location in routes) {
      await pumpApp(tester, location: location);
      expect(find.byType(MainnetStrip), findsNothing, reason: location);
    }
  });

  testWidgets('a mainnet footer never says that funds are not real', (
    tester,
  ) async {
    useNetwork(testMainnet);
    await pumpApp(tester, location: '/market');
    expect(find.text('Runs on Stellar Mainnet.'), findsOneWidget);
    expect(
      find.text('Mainnet build. Payments use real USDC.'),
      findsOneWidget,
    );
    expect(find.textContaining('No real funds'), findsNothing);
    expect(find.textContaining('Test USDC'), findsNothing);
  });

  testWidgets('the wallet sheet names mainnet before and after connecting', (
    tester,
  ) async {
    useNetwork(testMainnet);
    final wallet = MockWallet();
    await pumpApp(tester, location: '/market', wallet: wallet);
    await tester.tap(find.text('Connect wallet'));
    await advance(tester, const Duration(milliseconds: 400));
    expect(
      find.text('Stellar Mainnet only. Payments use real USDC.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Connect Demo wallet'));
    await advance(tester, const Duration(milliseconds: 900));
    expect(find.text('Mainnet'), findsOneWidget);
    expect(find.text('Testnet'), findsNothing);
  });

  testWidgets('a testnet wallet is asked to switch to mainnet', (tester) async {
    useNetwork(testMainnet);
    final wallet = MockWallet()..walletNetwork = stellarTestnetPassphrase;
    await pumpApp(tester, location: '/market', wallet: wallet);
    await tester.tap(find.text('Connect wallet'));
    await advance(tester, const Duration(milliseconds: 400));
    await tester.tap(find.text('Connect Demo wallet'));
    await advance(tester, const Duration(milliseconds: 900));
    expect(
      find.textContaining('to Stellar Mainnet to continue'),
      findsOneWidget,
    );
    expect(wallet.address, isNull);
    expect(
      walletErrorMessage(const WalletWrongNetwork()),
      contains('Stellar Mainnet'),
    );
  });

  testWidgets('an agent wallet offers the faucet on testnet only', (
    tester,
  ) async {
    Future<void> pump() => tester.pumpWidget(
      localizedTestApp(
        home: Scaffold(
          body: AgentWalletCard(
            key: UniqueKey(),
            wallet: 'GA',
            onCopyWallet: () {},
            onOpenFaucet: () {},
          ),
        ),
      ),
    );
    await pump();
    expect(find.byKey(const Key('collab-faucet')), findsOneWidget);
    useNetwork(testMainnet);
    await pump();
    expect(find.byKey(const Key('collab-faucet')), findsNothing);
    expect(find.textContaining('testnet'), findsNothing);
  });
}
