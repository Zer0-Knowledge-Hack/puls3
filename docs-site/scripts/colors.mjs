const STELLAR_YELLOW = '#FDDA24';

// The common CSS color keywords; `transparent` and `currentColor` carry no color of their own.
const NAMED_COLOR =
  /(?<![-\w.#])(?:aqua|beige|black|blue|brown|coral|crimson|cyan|fuchsia|gold|gr[ae]y|green|indigo|ivory|lime|magenta|maroon|navy|olive|orange|orchid|pink|plum|purple|red|salmon|silver|tan|teal|tomato|violet|white|yellow)(?![-\w(])/gi;

/** The color problems of a stylesheet against docs/brand/tokens.json. */
export function findColorProblems(css, tokens) {
  const allowed = new Set(
    Object.values(tokens.color).flatMap((group) => Object.values(group).map((token) => token.value.toUpperCase())),
  );
  const problems = [];
  for (const [value] of css.matchAll(/#[0-9a-f]{3,8}\b|\b(?:rgba?|hsla?)\(/gi)) {
    const color = value.startsWith('#') ? value.toUpperCase() : value;
    if (color === STELLAR_YELLOW) problems.push(`${color} is the Stellar yellow`);
    else if (!allowed.has(color)) problems.push(`${color} is not a token of tokens.json`);
  }
  const declarations = css.replace(/\/\*[\s\S]*?\*\//g, '').matchAll(/(?<=[{;]\s*)[-\w]+\s*:([^;{}]*)(?=[;}])/g);
  for (const [, value] of declarations) {
    for (const [name] of value.matchAll(NAMED_COLOR))
      problems.push(`${name} is a named color, not a token of tokens.json`);
  }
  return problems;
}
