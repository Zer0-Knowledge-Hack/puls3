import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';

import { checkTranslations, codeBlocks } from '../scripts/translations.mjs';

const translated = 'docs-site/i18n/es/docusaurus-plugin-content-docs-cli/current/run.md';
const english = '# Run\n\n```bash\npuls3 catalog list\n```\n';

function repo(t, files) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'puls3-translations-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  for (const [name, content] of Object.entries(files)) {
    fs.mkdirSync(path.dirname(path.join(root, name)), { recursive: true });
    fs.writeFileSync(path.join(root, name), content);
  }
  return root;
}

test('reads fenced blocks inside lists and quotes', () => {
  assert.deepEqual(codeBlocks('1. Step\n\n   ```bash\n   ls\n   ```\n'), ['bash\nls']);
});

test('fails when a translated page is missing and not listed as pending', (t) => {
  const root = repo(t, { 'docs/cli/run.md': english });
  assert.deepEqual(checkTranslations(root).errors, ['es: cli/run.md has no translation']);
});

test('does not ask for a translation of a generated reference', (t) => {
  const root = repo(t, { 'docs/cli/commands.md': english });
  assert.deepEqual(checkTranslations(root), { errors: [], reports: [] });
});

test('only reports a page listed as pending', (t) => {
  const root = repo(t, { 'docs/cli/run.md': english, 'docs-site/i18n/pending.json': '{"es":["cli/run.md"]}' });
  assert.deepEqual(checkTranslations(root), { errors: [], reports: ['es: cli/run.md is waiting for its translation'] });
});

test('fails when a code block differs', (t) => {
  const root = repo(t, { 'docs/cli/run.md': english, [translated]: '# Ejecutar\n\n```bash\npuls3 catalogo\n```\n' });
  assert.deepEqual(checkTranslations(root).errors, [
    'es: cli/run.md has code blocks that differ from the English page',
  ]);
});

test('reports, without failing, an English page changed after its translation', (t) => {
  const root = repo(t, { 'docs/cli/run.md': english, [translated]: english.replace('# Run', '# Ejecutar') });
  checkTranslations(root, { record: true });
  assert.deepEqual(checkTranslations(root), { errors: [], reports: [] });
  fs.appendFileSync(path.join(root, 'docs/cli/run.md'), '\nMore text.\n');
  assert.deepEqual(checkTranslations(root), {
    errors: [],
    reports: ['es: cli/run.md: the English page changed after the translation'],
  });
});
