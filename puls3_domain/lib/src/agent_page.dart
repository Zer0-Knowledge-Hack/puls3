import 'errors.dart';

/// The limits of the marketplace page of an agent, in characters (ADR-0022
/// D1).
const maxLongDescriptionChars = 4000;
const maxPageExampleChars = 1000;
const minAuthorNameChars = 3;
const maxAuthorNameChars = 40;

/// The text of an agent's marketplace page (ADR-0022): what its builder adds
/// next to the manifest. It is not part of the manifest or its hash, and it is
/// not on chain.
///
/// Every field is optional and is `null` when it is blank. The builder wrote
/// it all: nothing here is verified, and [authorName] is a label, not an
/// identity (D3).
final class AgentPageText {
  const AgentPageText._({
    this.longDescription,
    this.exampleInput,
    this.exampleOutput,
    this.authorName,
  });

  /// Trims the fields, writes line breaks as `\n`, and checks D1 and D4.
  ///
  /// Throws one [InvalidAgentPage] that lists every broken rule once.
  factory AgentPageText({
    String? longDescription,
    String? exampleInput,
    String? exampleOutput,
    String? authorName,
  }) {
    final problems = <AgentPageProblem>{};
    final long = _body(longDescription);
    final input = _body(exampleInput);
    final output = _body(exampleOutput);
    final author = _clean(authorName);

    void check(String? text, int max, AgentPageProblem tooLong) {
      if (text == null) return;
      // The length goes first: the other rules only read bounded text.
      if (text.runes.length > max) {
        problems.add(tooLong);
        return;
      }
      if (_html.hasMatch(text)) problems.add(AgentPageProblem.html);
      if (_link.hasMatch(text) || _linkDefinition.hasMatch(text)) {
        problems.add(AgentPageProblem.link);
      }
    }

    void checkHidden(String? text, int max, RegExp hidden) {
      if (text == null || text.runes.length > max) return;
      if (hidden.hasMatch(text)) {
        problems.add(AgentPageProblem.hiddenCharacter);
      }
    }

    check(
      long,
      maxLongDescriptionChars,
      AgentPageProblem.longDescriptionTooLong,
    );
    if ((input == null) != (output == null)) {
      problems.add(AgentPageProblem.exampleIncomplete);
    }
    check(input, maxPageExampleChars, AgentPageProblem.exampleTooLong);
    check(output, maxPageExampleChars, AgentPageProblem.exampleTooLong);
    if (author != null && author.runes.length < minAuthorNameChars) {
      problems.add(AgentPageProblem.authorNameTooShort);
    }
    check(author, maxAuthorNameChars, AgentPageProblem.authorNameTooLong);
    checkHidden(long, maxLongDescriptionChars, _hiddenInBody);
    checkHidden(input, maxPageExampleChars, _hiddenInBody);
    checkHidden(output, maxPageExampleChars, _hiddenInBody);
    checkHidden(author, maxAuthorNameChars, _hiddenInName);

    if (problems.isNotEmpty) {
      throw InvalidAgentPage([
        for (final problem in AgentPageProblem.values)
          if (problems.contains(problem)) problem,
      ]);
    }
    return AgentPageText._(
      longDescription: long,
      exampleInput: input,
      exampleOutput: output,
      authorName: author,
    );
  }

  /// A text that is already saved, exactly as it was. It checks nothing: the
  /// rules can get stricter after a text is saved, and its owner must still be
  /// able to read and correct it.
  ///
  /// Never use it for new text, and check the text with [AgentPageText.new]
  /// before making it public.
  const AgentPageText.stored({
    this.longDescription,
    this.exampleInput,
    this.exampleOutput,
    this.authorName,
  });

  /// Plain text: paragraphs, bold and lists only (D4).
  final String? longDescription;

  /// What the client sends, in the author's example. Set with [exampleOutput]
  /// or not at all.
  final String? exampleInput;

  /// What the client receives, in the author's example.
  final String? exampleOutput;

  /// The name the builder chose to show. Always show the owner's wallet next
  /// to it.
  final String? authorName;

  /// Whether the builder added nothing.
  bool get isEmpty =>
      longDescription == null && exampleInput == null && authorName == null;

  @override
  bool operator ==(Object other) =>
      other is AgentPageText &&
      other.longDescription == longDescription &&
      other.exampleInput == exampleInput &&
      other.exampleOutput == exampleOutput &&
      other.authorName == authorName;

  @override
  int get hashCode =>
      Object.hash(longDescription, exampleInput, exampleOutput, authorName);
}

/// A tag, a comment or a declaration. A lone `<`, as in `a < b`, is text.
final _html = RegExp('<[a-zA-Z/!?]');

/// An address with a scheme, `www.`, a mail or script link, or a Markdown link.
final _link = RegExp(
  r'://|\bwww\.|\bmailto:|\bjavascript:\S|\]\(',
  caseSensitive: false,
);

/// The line that gives a Markdown reference link its address, as in
/// `[1]: example.com`, also inside a quote or a list. Without it, `[text][1]`
/// is plain text.
final _linkDefinition = RegExp(
  r'^[ \t]*(?:(?:>|[-*+]|\d{1,9}[.)])[ \t]*)*\[(?:[^\[\]\\]|\\[^])+\]:',
  multiLine: true,
);

/// Controls, direction marks, and every character that shows nothing: they make
/// one text look like another, or a name look empty. Some are letters to
/// Unicode, such as the Hangul filler. A body may have line breaks, tabs, and
/// the joiners and variation selectors that some scripts and emoji need.
final _hiddenInBody = RegExp(
  r'(?![\n\t\u200C\u200D\uFE0E\uFE0F])'
  r'[\p{Cc}\p{Cf}\p{Cs}\p{Default_Ignorable_Code_Point}\u2028\u2029\u2800]',
  unicode: true,
);

/// A name has one line, and no joiners or variation selectors.
final _hiddenInName = RegExp(
  r'[\p{Cc}\p{Cf}\p{Cs}\p{Default_Ignorable_Code_Point}\u2028\u2029\u2800]',
  unicode: true,
);

String? _body(String? text) =>
    _clean(text?.replaceAll('\r\n', '\n').replaceAll('\r', '\n'));

String? _clean(String? text) {
  final trimmed = text?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}
