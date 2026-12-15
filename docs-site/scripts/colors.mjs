const STELLAR_YELLOW = '#FDDA24';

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
  return problems;
}
