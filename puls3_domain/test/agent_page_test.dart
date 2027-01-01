import 'package:puls3_domain/puls3_domain.dart';
import 'package:test/test.dart';

void main() {
  Matcher refuses(List<AgentPageProblem> problems) => throwsA(
    isA<InvalidAgentPage>().having((e) => e.problems, 'problems', problems),
  );

  test('keeps the text, trimmed and with one kind of line break', () {
    final page = AgentPageText(
      longDescription: '  First.\r\n\r\n- **One**\r- Two  ',
      exampleInput: 'A letter',
      exampleOutput: 'The letter, corrected',
      authorName: ' Ana María ',
    );

    expect(page.longDescription, 'First.\n\n- **One**\n- Two');
    expect(page.exampleInput, 'A letter');
    expect(page.exampleOutput, 'The letter, corrected');
    expect(page.authorName, 'Ana María');
    expect(page.isEmpty, isFalse);
  });

  test('every field is optional, and blank is nothing', () {
    final page = AgentPageText(longDescription: ' \n ', authorName: '');

    expect(page.isEmpty, isTrue);
    expect(page.longDescription, isNull);
    expect(page.authorName, isNull);
    expect(page, AgentPageText());
  });

  test('the limits count characters, not code units', () {
    const emoji = '\u{1F600}';
    expect(
      AgentPageText(longDescription: emoji * 4000).longDescription,
      hasLength(8000),
    );
    expect(
      () => AgentPageText(longDescription: 'a' * 4001),
      refuses([AgentPageProblem.longDescriptionTooLong]),
    );
    AgentPageText(exampleInput: 'a' * 1000, exampleOutput: 'b' * 1000);
    expect(
      () => AgentPageText(exampleInput: 'a' * 1001, exampleOutput: 'b'),
      refuses([AgentPageProblem.exampleTooLong]),
    );
    AgentPageText(authorName: 'Ana');
    AgentPageText(authorName: 'a' * 40);
    expect(
      () => AgentPageText(authorName: 'Al'),
      refuses([AgentPageProblem.authorNameTooShort]),
    );
    expect(
      () => AgentPageText(authorName: 'a' * 41),
      refuses([AgentPageProblem.authorNameTooLong]),
    );
  });

  test('an example has both parts', () {
    expect(
      () => AgentPageText(exampleInput: 'A letter'),
      refuses([AgentPageProblem.exampleIncomplete]),
    );
    expect(
      () => AgentPageText(exampleOutput: 'A letter'),
      refuses([AgentPageProblem.exampleIncomplete]),
    );
  });

  test('refuses HTML, and keeps a lone sign', () {
    for (final text in [
      '<script>alert(1)</script>',
      'Hi <b>there',
      'bye </p',
      '<!-- note -->',
    ]) {
      expect(
        () => AgentPageText(longDescription: text),
        refuses([AgentPageProblem.html]),
        reason: text,
      );
    }
    expect(AgentPageText(longDescription: 'a < b and 3 <4').isEmpty, isFalse);
  });

  test('refuses links', () {
    for (final text in [
      'see https://example.com',
      'see HTTP://EXAMPLE.COM',
      'see www.example.com',
      'write to mailto:a@example.com',
      '[my page](example.com)',
      'open JavaScript:alert(1)',
    ]) {
      expect(
        () => AgentPageText(longDescription: text),
        refuses([AgentPageProblem.link]),
        reason: text,
      );
    }
  });

  test('refuses reference-style links', () {
    for (final text in [
      'See [my page][1]\n\n[1]: example.com/offer',
      'See [my page][]\n\n[my page]: example.com/offer',
      'See [my page]\n\n   [my page]: example.com/offer',
      'See [a][1]\n\n> [1]: example.com',
      'See [a][1]\n\n- 1. [1]: example.com',
      'See [a][x\ny]\n\n[x\ny]:\nexample.com',
      r'See [a][x\]y]'
          '\n\n'
          r'[x\]y]: example.com',
    ]) {
      expect(
        () => AgentPageText(longDescription: text),
        refuses([AgentPageProblem.link]),
        reason: text,
      );
      expect(
        () => AgentPageText(exampleInput: 'A letter', exampleOutput: text),
        refuses([AgentPageProblem.link]),
        reason: text,
      );
    }
  });

  test('keeps brackets that are not a link', () {
    for (final text in [
      'Send [name] and [date]',
      'grid[0][1] = 2',
      'for x in items[1:]:\n  print(x)',
      '- [ ] one\n- [x] two',
      'Options [a, b]: pick one',
    ]) {
      expect(AgentPageText(longDescription: text).longDescription, text);
    }
  });

  test('a stored text is read back whatever the rules are now', () {
    final page = AgentPageText.stored(
      longDescription: '[1]: example.com <b>',
      exampleInput: 'Only one part',
      authorName: 'Al',
    );

    expect(page.longDescription, '[1]: example.com <b>');
    expect(page.exampleInput, 'Only one part');
    expect(page.exampleOutput, isNull);
    expect(page.authorName, 'Al');
  });

  test('refuses control, invisible and direction characters', () {
    for (final code in [0x00, 0x1B, 0x200B, 0x202E, 0x2066, 0x2028, 0xFEFF]) {
      final text = 'abc${String.fromCharCode(code)}def';
      expect(
        () => AgentPageText(longDescription: text),
        refuses([AgentPageProblem.hiddenCharacter]),
        reason: code.toRadixString(16),
      );
      expect(
        () => AgentPageText(authorName: text),
        refuses([AgentPageProblem.hiddenCharacter]),
        reason: code.toRadixString(16),
      );
    }
  });

  test('refuses characters that show nothing but count as text', () {
    for (final code in [0x3164, 0x115F, 0xFFA0, 0x2800, 0x034F, 0xE0100]) {
      final text = String.fromCharCode(code) * 3;
      expect(
        () => AgentPageText(authorName: text),
        refuses([AgentPageProblem.hiddenCharacter]),
        reason: code.toRadixString(16),
      );
      expect(
        () => AgentPageText(longDescription: 'abc$text'),
        refuses([AgentPageProblem.hiddenCharacter]),
        reason: code.toRadixString(16),
      );
    }
  });

  test('keeps names and text of other scripts, and emoji', () {
    for (final name in ['José Ñandú', '李小龙', 'محمد', 'Łukasz 2']) {
      expect(AgentPageText(authorName: name).authorName, name);
    }
    const text = 'Done \u2714\uFE0F by \u{1F469}\u200D\u{1F4BB}';
    expect(AgentPageText(longDescription: text).longDescription, text);
  });

  test('a body may have line breaks, tabs and joiners; a name may not', () {
    for (final code in [0x0A, 0x09, 0x200D, 0xFE0F]) {
      final text = 'abc${String.fromCharCode(code)}def';
      expect(AgentPageText(longDescription: text).longDescription, text);
      expect(
        () => AgentPageText(authorName: text),
        refuses([AgentPageProblem.hiddenCharacter]),
        reason: code.toRadixString(16),
      );
    }
  });

  test('lists every broken rule once, without the text', () {
    try {
      AgentPageText(
        longDescription: '<b>secret</b> https://example.com',
        exampleInput: '<i>x</i>',
        authorName: 'Al',
      );
      fail('it must be refused');
    } on InvalidAgentPage catch (e) {
      expect(e.problems, [
        AgentPageProblem.exampleIncomplete,
        AgentPageProblem.authorNameTooShort,
        AgentPageProblem.html,
        AgentPageProblem.link,
      ]);
      expect(e.message, isNot(contains('secret')));
    }
  });
}
