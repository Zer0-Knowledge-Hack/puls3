// One Prism theme for both color modes: every color is a variable of
// src/css/theme.css, which switches with the mode.
const color = (name, types) => ({ types, style: { color: `var(${name})` } });

export const prismTheme = {
  plain: { color: 'var(--p3-text)', backgroundColor: 'var(--p3-surface)' },
  styles: [
    color('--p3-code-keyword', ['keyword', 'builtin', 'tag', 'selector', 'atrule', 'important']),
    color('--p3-code-string', ['string', 'char', 'attr-value', 'regex', 'inserted']),
    color('--p3-code-number', ['number', 'boolean', 'constant', 'symbol', 'deleted']),
    color('--p3-muted', ['comment', 'prolog', 'doctype', 'cdata']),
  ],
};
