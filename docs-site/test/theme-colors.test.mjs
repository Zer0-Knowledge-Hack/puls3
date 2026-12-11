import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';

import { findColorProblems } from '../scripts/colors.mjs';

const siteDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const tokens = JSON.parse(fs.readFileSync(path.join(siteDir, '../docs/brand/tokens.json'), 'utf8'));
const theme = path.join(siteDir, 'src/css/theme.css');

function sources(dir) {
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap((entry) => {
    const full = path.join(dir, entry.name);
    return entry.isDirectory() ? sources(full) : [full];
  });
}

test('every color of the theme stylesheet is a brand token', () => {
  assert.deepEqual(findColorProblems(fs.readFileSync(theme, 'utf8'), tokens), []);
});

test('no other source file of the site has a color value', () => {
  const files = [
    ...sources(path.join(siteDir, 'src')),
    ...['docusaurus.config.mjs', 'fonts.mjs', 'prism.mjs', 'sections.mjs'].map((name) => path.join(siteDir, name)),
  ].filter((file) => file !== theme);
  for (const file of files) {
    assert.doesNotMatch(
      fs.readFileSync(file, 'utf8'),
      /#(?:[0-9a-f]{8}|[0-9a-f]{6}|[0-9a-f]{3})\b|\b(?:rgba?|hsla?)\(/i,
      path.relative(siteDir, file),
    );
  }
});

test('reports a color outside the tokens and the Stellar yellow', () => {
  assert.deepEqual(findColorProblems('a { color: #123456; }', tokens), ['#123456 is not a token of tokens.json']);
  assert.deepEqual(findColorProblems('a { color: #FDDA24; }', tokens), ['#FDDA24 is the Stellar yellow']);
  assert.deepEqual(findColorProblems('a { color: rgb(1, 2, 3); }', tokens), ['rgb( is not a token of tokens.json']);
  assert.deepEqual(findColorProblems('a { color: white; }', tokens), [
    'white is a named color, not a token of tokens.json',
  ]);
  assert.deepEqual(findColorProblems('/* red */ a:hover { white-space: nowrap; color: var(--p3-white); }', tokens), []);
});
