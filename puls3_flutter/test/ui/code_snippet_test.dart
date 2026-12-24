import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puls3_flutter/src/theme/puls3_theme.dart';
import 'package:puls3_flutter/src/ui/molecules/code_snippet.dart';

import '../helpers.dart';

const _code = 'line one\nline two\n  indented';

void main() {
  testWidgets('shows every line in the data font and copies on tap', (
    tester,
  ) async {
    var copied = 0;
    await tester.pumpWidget(
      localizedTestApp(
        home: Scaffold(
          body: CodeSnippet(
            code: _code,
            copyLabel: 'Copy code',
            copyKey: const Key('copy'),
            onCopy: () => copied++,
          ),
        ),
      ),
    );

    final text = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(text.data, _code);
    expect(text.style?.fontFamily, Puls3Text.data.fontFamily);
    expect(find.byTooltip('Copy code'), findsOneWidget);

    await tester.tap(find.byKey(const Key('copy')));
    expect(copied, 1);
  });

  testWidgets('scrolls horizontally and keeps a 44 px copy button', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedTestApp(
        home: Scaffold(
          body: SizedBox(
            width: 200,
            child: CodeSnippet(
              code: 'x' * 300,
              copyLabel: 'Copy code',
              onCopy: () {},
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final scroll = tester.widget<SingleChildScrollView>(
      find.byType(SingleChildScrollView),
    );
    expect(scroll.scrollDirection, Axis.horizontal);
    expect(tester.getSize(find.byType(IconButton)), const Size.square(44));
  });
}
