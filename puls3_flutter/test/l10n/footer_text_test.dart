import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:puls3_flutter/l10n/generated/app_localizations.dart';

import '../helpers.dart';

void main() {
  testWidgets('the footer says that the app is a testnet build', (
    tester,
  ) async {
    await pumpApp(tester, location: '/market');

    expect(
      find.text('Runs on Stellar Testnet. Test USDC only.'),
      findsOneWidget,
    );
    expect(find.text('Testnet build. No real funds.'), findsOneWidget);
    expect(find.textContaining('Mock data'), findsNothing);
  });

  final expected = {
    const Locale('en'): 'Testnet build. No real funds.',
    const Locale('es'): 'Versión de testnet. Sin fondos reales.',
    const Locale('pt'): 'Versão de testnet. Sem fundos reais.',
    const Locale('pt', 'BR'): 'Versão de testnet. Sem fundos reais.',
    const Locale('pt', 'PT'): 'Versão de testnet. Sem fundos reais.',
  };
  for (final MapEntry(key: locale, value: text) in expected.entries) {
    test('the footer text in $locale does not mention mock data', () {
      expect(lookupAppLocalizations(locale).footerDemo, text);
    });
  }
}
