import assert from 'node:assert/strict';
import path from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';

import packageChangelog, { changelogSection } from '../plugins/package-changelog.mjs';

const repoDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const heading = (depth, value) => ({ type: 'heading', depth, children: [{ type: 'text', value }] });

function run(page) {
  let parsed = '';
  const processor = {
    parse(text) {
      parsed = text;
      return { type: 'root', children: [heading(1, 'Changelog'), heading(2, '1.0.0')] };
    },
  };
  const tree = { type: 'root', children: [heading(1, 'Title')] };
  packageChangelog.call(processor)(tree, { path: path.join(repoDir, page) });
  return { parsed, titles: tree.children.map((node) => node.children[0].value) };
}

test('finds the package of an English or translated changelog page', () => {
  assert.equal(changelogSection('docs/cli/changelog.md'), 'cli');
  assert.equal(changelogSection('docs-site/i18n/es/docusaurus-plugin-content-docs-mcp/current/changelog.md'), 'mcp');
  assert.equal(changelogSection('docs/cli/reference.md'), null);
  assert.equal(changelogSection('docs/studio/changelog.md'), null);
});

test('appends the changelog of the package without its title', () => {
  const { parsed, titles } = run('docs/sdk/changelog.md');
  assert.match(parsed, /^# Changelog/);
  assert.deepEqual(titles, ['Title', '1.0.0']);
});

test('leaves every other page as it is', () => {
  assert.deepEqual(run('docs/sdk/quickstart.md'), { parsed: '', titles: ['Title'] });
});
